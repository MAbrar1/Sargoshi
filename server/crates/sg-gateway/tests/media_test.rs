//! @summary Integration tests for resumable encrypted media upload, range download, rate limits and retention deletion against real PostgreSQL, Redis and MinIO (SG:ENG-22).
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use axum::http::{Method, StatusCode};
use serde_json::{Value, json};
use sg_gateway::{MAX_MEDIA_BYTES, MEDIA_CHUNK_BYTES, purge_expired_media};
use sha2::{Digest, Sha256};

mod common;

use common::{GatewayProcess, register_account, request, test_env, unique_ip, wait_health};

const RANGE_BUDGET_US: u128 = 80_000;
const RANGE_LOAD_REQUESTS: usize = 80;
const RANGE_SEQUENTIAL_CONCURRENCY: usize = 1;

struct RawResponse {
    status: u16,
    content_range: Option<String>,
    accept_ranges: Option<String>,
    content_length: Option<u64>,
    body: Vec<u8>,
}

#[tokio::test]
async fn resumable_chunked_upload_range_download_and_retention() {
    let Some(env) = test_env().await else {
        eprintln!("media integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = media_flow_case(&env).await;
    assert!(result.is_ok(), "media flow failed: {result:?}");
}

#[tokio::test]
async fn media_init_validation_idempotency_and_rate_limit() {
    let Some(env) = test_env().await else {
        eprintln!("media rate limit test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = media_rate_limit_case(&env).await;
    assert!(result.is_ok(), "media rate limit case failed: {result:?}");
}

async fn media_flow_case(env: &common::TestEnv) -> Result<(), String> {
    let owner = register_account(env, "mediaown").await?;
    let recipient = register_account(env, "mediarecv").await?;
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(30))
        .build()
        .map_err(|error| error.to_string())?;
    let mut gateway = GatewayProcess::start(env)?;
    let mut base = gateway.base_url();
    wait_health(&base).await?;

    // Declared size above 2 GiB is rejected before any object is created.
    let (status, body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&owner.access_token),
        Some(json!({ "size": MAX_MEDIA_BYTES + 1 })),
        Some("media-oversize-0001"),
    )
    .await?;
    assert_eq!(status, 400, "oversize init body: {body}");
    assert_eq!(
        body.get("error").and_then(Value::as_str),
        Some("media_too_large")
    );

    // The exact 2 GiB cap is accepted at init with 2,048 expected chunks.
    let (status, max_body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&owner.access_token),
        Some(json!({ "size": MAX_MEDIA_BYTES })),
        Some("media-max-size-0001"),
    )
    .await?;
    assert_eq!(status, 201, "max size init body: {max_body}");
    assert_eq!(
        max_body.get("chunk_count").and_then(Value::as_u64),
        Some(2048)
    );
    let max_id = max_body
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing max init id".to_owned())?
        .to_owned();
    sqlx::query("DELETE FROM media_blobs WHERE id = $1")
        .bind(&max_id)
        .execute(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;

    let total = 3 * (MEDIA_CHUNK_BYTES as u64) + 12_345;
    let total_usize = usize::try_from(total).map_err(|error| error.to_string())?;
    let chunks = usize::try_from(total.div_ceil(MEDIA_CHUNK_BYTES as u64))
        .map_err(|error| error.to_string())?;
    assert_eq!(chunks, 4);
    let ciphertext = ciphertext_bytes(total_usize);
    let expected_digest = hex_bytes(&Sha256::digest(&ciphertext));

    let init_key = "media-init-00000001";
    let (status, init_body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&owner.access_token),
        Some(json!({ "size": total })),
        Some(init_key),
    )
    .await?;
    assert_eq!(status, 201, "init body: {init_body}");
    let id = init_body
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing media id".to_owned())?
        .to_owned();
    assert_eq!(
        init_body.get("chunk_size").and_then(Value::as_u64),
        Some(MEDIA_CHUNK_BYTES as u64)
    );
    assert_eq!(init_body.get("size").and_then(Value::as_u64), Some(total));
    assert_eq!(
        init_body.get("chunk_count").and_then(Value::as_u64),
        Some(chunks as u64)
    );

    // Same idempotency key and size returns the same media id.
    let (retry_status, retry_body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&owner.access_token),
        Some(json!({ "size": total })),
        Some(init_key),
    )
    .await?;
    assert_eq!(retry_status, 201);
    assert_eq!(retry_body, init_body);
    // Same key with a different size conflicts.
    let (conflict_status, conflict_body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&owner.access_token),
        Some(json!({ "size": total + 1 })),
        Some(init_key),
    )
    .await?;
    assert_eq!(conflict_status, 409, "conflict body: {conflict_body}");
    assert_eq!(
        conflict_body.get("error").and_then(Value::as_str),
        Some("idempotency_key_reused")
    );

    // Oversized raw chunk is rejected by the route body limit.
    let oversized = vec![0x5a_u8; MEDIA_CHUNK_BYTES + 1];
    let (status, _) = put_chunk(&client, &base, &owner.access_token, &id, 0, &oversized).await?;
    assert_eq!(status, 413);

    // Interrupt at a random chunk boundary, then resume after a gateway restart.
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|error| error.to_string())?
        .as_nanos();
    let interrupt_after =
        1 + usize::try_from(nanos % (chunks as u128 - 1)).map_err(|error| error.to_string())?;
    assert!(interrupt_after >= 1 && interrupt_after < chunks);
    for index in 0..interrupt_after {
        let (start, end) = chunk_bounds(total_usize, index);
        let (status, body) = put_chunk(
            &client,
            &base,
            &owner.access_token,
            &id,
            index,
            &ciphertext[start..end],
        )
        .await?;
        assert_eq!(status, 200, "chunk {index} body: {body}");
    }
    let (start, end) = chunk_bounds(total_usize, 0);
    // Repeating the same chunk is idempotent; different bytes conflict.
    let (status, _) = put_chunk(
        &client,
        &base,
        &owner.access_token,
        &id,
        0,
        &ciphertext[start..end],
    )
    .await?;
    assert_eq!(status, 200);
    let mut changed = ciphertext[start..end].to_vec();
    changed[0] ^= 0xff;
    let (status, body) = put_chunk(&client, &base, &owner.access_token, &id, 0, &changed).await?;
    assert_eq!(status, 409, "changed chunk body: {body}");
    assert_eq!(
        body.get("error").and_then(Value::as_str),
        Some("chunk_conflict")
    );

    // Another account cannot write chunks for this upload.
    let (status, _) = put_chunk(
        &client,
        &base,
        &recipient.access_token,
        &id,
        interrupt_after,
        &[1_u8; 16],
    )
    .await?;
    assert_eq!(status, 404);

    let status_body = get_status(&client, &base, &owner.access_token, &id).await?;
    assert_eq!(status_body.status, 200);
    let expected_uploaded: Vec<u64> = (0..interrupt_after as u64).collect();
    assert_eq!(
        status_body
            .body
            .get("uploaded_chunks")
            .and_then(Value::as_array)
            .map(|items| items.iter().filter_map(Value::as_u64).collect::<Vec<_>>()),
        Some(expected_uploaded.clone())
    );
    assert_eq!(
        status_body.body.get("completed").and_then(Value::as_bool),
        Some(false)
    );
    let (status, incomplete) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{id}/complete"),
        Some(&owner.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 409, "incomplete body: {incomplete}");
    assert_eq!(
        incomplete.get("error").and_then(Value::as_str),
        Some("upload_incomplete")
    );

    // Kill the gateway, start a fresh process and resume from the stored status.
    gateway.kill();
    let second_gateway = GatewayProcess::start(env)?;
    base = second_gateway.base_url();
    wait_health(&base).await?;
    let resumed_status = get_status(&client, &base, &owner.access_token, &id).await?;
    assert_eq!(resumed_status.status, 200);
    assert_eq!(resumed_status.body, status_body.body);
    for index in interrupt_after..chunks {
        let (start, end) = chunk_bounds(total_usize, index);
        let (status, body) = put_chunk(
            &client,
            &base,
            &owner.access_token,
            &id,
            index,
            &ciphertext[start..end],
        )
        .await?;
        assert_eq!(status, 200, "resumed chunk {index} body: {body}");
    }
    let (status, bad_index) =
        put_chunk(&client, &base, &owner.access_token, &id, chunks, &[0_u8; 4]).await?;
    assert_eq!(status, 400, "bad index body: {bad_index}");

    let (status, complete) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{id}/complete"),
        Some(&owner.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 200, "complete body: {complete}");
    assert_eq!(complete.get("size").and_then(Value::as_u64), Some(total));
    assert_eq!(
        complete.get("chunk_count").and_then(Value::as_u64),
        Some(chunks as u64)
    );
    assert_eq!(
        complete.get("sha256").and_then(Value::as_str),
        Some(expected_digest.as_str())
    );
    let (status, complete_again) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{id}/complete"),
        Some(&owner.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 200);
    assert_eq!(complete_again, complete);
    let (status, after_complete) = put_chunk(
        &client,
        &base,
        &owner.access_token,
        &id,
        0,
        &ciphertext[0..MEDIA_CHUNK_BYTES],
    )
    .await?;
    assert_eq!(status, 409, "after complete body: {after_complete}");
    assert_eq!(
        after_complete.get("error").and_then(Value::as_str),
        Some("media_complete")
    );

    // Full download and range downloads.
    let full = get_bytes(&client, &base, Some(&owner.access_token), &id, None).await?;
    assert_eq!(full.status, 200);
    assert_eq!(full.body, ciphertext);
    assert_eq!(full.accept_ranges.as_deref(), Some("bytes"));
    assert_eq!(full.content_length, Some(total));
    assert!(full.content_range.is_none());

    let first = get_bytes(
        &client,
        &base,
        Some(&owner.access_token),
        &id,
        Some("bytes=0-15"),
    )
    .await?;
    assert_eq!(first.status, 206);
    assert_eq!(first.body, ciphertext[0..16]);
    assert_eq!(
        first.content_range.as_deref(),
        Some(format!("bytes 0-15/{total}").as_str())
    );
    let boundary_start = MEDIA_CHUNK_BYTES - 10;
    let boundary_end = MEDIA_CHUNK_BYTES + 10;
    let boundary = get_bytes(
        &client,
        &base,
        Some(&recipient.access_token),
        &id,
        Some(&format!("bytes={boundary_start}-{boundary_end}")),
    )
    .await?;
    assert_eq!(boundary.status, 206);
    assert_eq!(boundary.body, ciphertext[boundary_start..=boundary_end]);
    assert_eq!(
        boundary.content_range.as_deref(),
        Some(format!("bytes {boundary_start}-{boundary_end}/{total}").as_str())
    );
    let suffix_from = get_bytes(
        &client,
        &base,
        Some(&owner.access_token),
        &id,
        Some(&format!("bytes={}-", total - 100)),
    )
    .await?;
    assert_eq!(suffix_from.status, 206);
    assert_eq!(suffix_from.body, ciphertext[total_usize - 100..]);
    let suffix_last = get_bytes(
        &client,
        &base,
        Some(&owner.access_token),
        &id,
        Some("bytes=-32"),
    )
    .await?;
    assert_eq!(suffix_last.status, 206);
    assert_eq!(suffix_last.body, ciphertext[total_usize - 32..]);
    let unsatisfiable = get_bytes(
        &client,
        &base,
        Some(&owner.access_token),
        &id,
        Some(&format!("bytes={total}-")),
    )
    .await?;
    assert_eq!(unsatisfiable.status, 416);
    assert_eq!(
        unsatisfiable.content_range.as_deref(),
        Some(format!("bytes */{total}").as_str())
    );
    let invalid_range = get_bytes(
        &client,
        &base,
        Some(&owner.access_token),
        &id,
        Some("bytes=broken"),
    )
    .await?;
    assert_eq!(invalid_range.status, 416);
    let unauthenticated = get_bytes(&client, &base, None, &id, None).await?;
    assert_eq!(unauthenticated.status, 401);
    let unknown_id = format!("m_{}", "A".repeat(43));
    let unknown = get_bytes(&client, &base, Some(&owner.access_token), &unknown_id, None).await?;
    assert_eq!(unknown.status, 404);
    let unknown_status = get_status(&client, &base, &owner.access_token, &unknown_id).await?;
    assert_eq!(unknown_status.status, 404);

    // Sequential range download result is kept as a note; the concurrent
    // concurrency-8 budget assertion lives in gateway_load_test.
    let range_p95 = run_range_load(&client, &base, &recipient.access_token, &id, total).await?;
    println!(
        "media_range_sequential_note requests={RANGE_LOAD_REQUESTS} concurrency={RANGE_SEQUENTIAL_CONCURRENCY} p95_us={range_p95} budget_us={RANGE_BUDGET_US}"
    );

    // Referencing refreshes last_ref_at; it is natural-idempotent.
    let (status, _) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{id}/reference"),
        Some(&recipient.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 204);
    let (status, _) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{unknown_id}/reference"),
        Some(&recipient.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 404);

    // Retention deletes 30 days after the last reference.
    sqlx::query("UPDATE media_blobs SET last_ref_at = now() - interval '31 days' WHERE id = $1")
        .bind(&id)
        .execute(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let removed = purge_expired_media(&env.state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(removed >= 1, "expired media must be purged");
    let remaining: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_blobs WHERE id = $1")
            .bind(&id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(remaining, 0);
    let remaining_chunks: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_chunks WHERE media_id = $1")
            .bind(&id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(remaining_chunks, 0);
    let objects = env
        .state
        .blobs()
        .list_prefix(&format!("media/{id}/"))
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(objects.is_empty(), "retention must delete stored chunks");

    // Account deletion also removes media immediately during the sweep.
    let (status, small_init) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&owner.access_token),
        Some(json!({ "size": 100 })),
        Some("media-init-00000002"),
    )
    .await?;
    assert_eq!(status, 201, "small init body: {small_init}");
    let small_id = small_init
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing small media id".to_owned())?
        .to_owned();
    let (status, body) = put_chunk(
        &client,
        &base,
        &owner.access_token,
        &small_id,
        0,
        &[7_u8; 100],
    )
    .await?;
    assert_eq!(status, 200, "small chunk body: {body}");
    let (status, body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{small_id}/complete"),
        Some(&owner.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 200, "small complete body: {body}");
    sqlx::query("UPDATE accounts SET deleted_at = now() WHERE id = $1::uuid")
        .bind(&owner.account_id)
        .execute(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let removed = purge_expired_media(&env.state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(removed >= 1, "deleted account media must be purged");
    let remaining: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_blobs WHERE id = $1")
            .bind(&small_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(remaining, 0);
    let objects = env
        .state
        .blobs()
        .list_prefix(&format!("media/{small_id}/"))
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(
        objects.is_empty(),
        "account deletion must delete stored chunks"
    );

    // Owner-only DELETE removes the blob and stored chunks immediately and is
    // idempotent; other accounts and unauthenticated callers cannot delete it.
    let deleter = register_account(env, "mediadel").await?;
    let (status, del_init) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&deleter.access_token),
        Some(json!({ "size": 128 })),
        Some("media-del-00000001"),
    )
    .await?;
    assert_eq!(status, 201, "delete init body: {del_init}");
    let del_id = del_init
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing delete media id".to_owned())?
        .to_owned();
    let (status, body) = put_chunk(
        &client,
        &base,
        &deleter.access_token,
        &del_id,
        0,
        &[3_u8; 128],
    )
    .await?;
    assert_eq!(status, 200, "delete chunk body: {body}");
    let (status, body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{del_id}/complete"),
        Some(&deleter.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 200, "delete complete body: {body}");
    let (status, _) = http_json(
        &client,
        Method::DELETE,
        &format!("{base}/v1/media/{del_id}"),
        None,
        None,
        None,
    )
    .await?;
    assert_eq!(status, 401, "unauthenticated delete must fail");
    let (status, body) = http_json(
        &client,
        Method::DELETE,
        &format!("{base}/v1/media/{del_id}"),
        Some(&recipient.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 404, "non-owner delete body: {body}");
    let remaining: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_blobs WHERE id = $1")
            .bind(&del_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(remaining, 1, "non-owner delete must keep the blob");
    let (status, body) = http_json(
        &client,
        Method::DELETE,
        &format!("{base}/v1/media/{del_id}"),
        Some(&deleter.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 204, "owner delete body: {body}");
    let remaining: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_blobs WHERE id = $1")
            .bind(&del_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(remaining, 0, "owner delete must remove media metadata");
    let objects = env
        .state
        .blobs()
        .list_prefix(&format!("media/{del_id}/"))
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(objects.is_empty(), "owner delete must remove stored chunks");
    let (status, _) = http_json(
        &client,
        Method::DELETE,
        &format!("{base}/v1/media/{del_id}"),
        Some(&deleter.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 204, "repeating owner delete must succeed");

    // A hard account-row delete cascades media_blobs away, so the delete
    // trigger must leave a cleanup queue row that still removes S3 chunks.
    let hard = register_account(env, "mediahard").await?;
    let (status, hard_init) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media"),
        Some(&hard.access_token),
        Some(json!({ "size": 64 })),
        Some("media-hard-0000001"),
    )
    .await?;
    assert_eq!(status, 201, "hard init body: {hard_init}");
    let hard_id = hard_init
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing hard media id".to_owned())?
        .to_owned();
    let (status, body) =
        put_chunk(&client, &base, &hard.access_token, &hard_id, 0, &[9_u8; 64]).await?;
    assert_eq!(status, 200, "hard chunk body: {body}");
    let (status, body) = http_json(
        &client,
        Method::POST,
        &format!("{base}/v1/media/{hard_id}/complete"),
        Some(&hard.access_token),
        None,
        None,
    )
    .await?;
    assert_eq!(status, 200, "hard complete body: {body}");
    sqlx::query("DELETE FROM accounts WHERE id = $1::uuid")
        .bind(&hard.account_id)
        .execute(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let remaining: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_blobs WHERE id = $1")
            .bind(&hard_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(remaining, 0, "hard account delete must cascade media rows");
    let queued: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_delete_queue WHERE media_id = $1")
            .bind(&hard_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(queued, 1, "hard delete must queue media cleanup");
    purge_expired_media(&env.state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let queued: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_delete_queue WHERE media_id = $1")
            .bind(&hard_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(queued, 0, "purge must clear the cleanup queue row");
    let objects = env
        .state
        .blobs()
        .list_prefix(&format!("media/{hard_id}/"))
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(
        objects.is_empty(),
        "hard account deletion must still delete stored chunks"
    );
    drop(second_gateway);
    Ok(())
}

async fn media_rate_limit_case(env: &common::TestEnv) -> Result<(), String> {
    let validation = register_account(env, "mediavalid").await?;
    let ip = unique_ip("media-limit");
    let (status, missing) = request(
        env,
        Method::POST,
        "/v1/media",
        Some(&validation.access_token),
        ip,
        Some(json!({ "size": 10 })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "missing body: {missing}");
    let (status, zero) = request(
        env,
        Method::POST,
        "/v1/media",
        Some(&validation.access_token),
        ip,
        Some(json!({ "size": 0 })),
        Some("media-zero-00000001"),
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "zero body: {zero}");
    assert_eq!(
        zero.get("error").and_then(Value::as_str),
        Some("invalid_media_size")
    );
    let account = register_account(env, "medialimit").await?;

    for index in 0..30 {
        let key = format!("media-limit-{index:04}");
        let (status, body) = request(
            env,
            Method::POST,
            "/v1/media",
            Some(&account.access_token),
            ip,
            Some(json!({ "size": 10 })),
            Some(&key),
        )
        .await;
        assert_eq!(status, StatusCode::CREATED, "init {index} body: {body}");
    }
    let (status, body) = request(
        env,
        Method::POST,
        "/v1/media",
        Some(&account.access_token),
        ip,
        Some(json!({ "size": 10 })),
        Some("media-limit-9999"),
    )
    .await;
    assert_eq!(status, StatusCode::TOO_MANY_REQUESTS, "limit body: {body}");

    // Owner delete is rate limited too (30 per minute per account).
    let delete_uri = format!("/v1/media/m_{}", "B".repeat(43));
    for index in 0..30 {
        let (status, body) = request(
            env,
            Method::DELETE,
            &delete_uri,
            Some(&account.access_token),
            ip,
            None,
            None,
        )
        .await;
        assert_eq!(
            status,
            StatusCode::NO_CONTENT,
            "delete {index} body: {body}"
        );
    }
    let (status, body) = request(
        env,
        Method::DELETE,
        &delete_uri,
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::TOO_MANY_REQUESTS,
        "delete limit body: {body}"
    );
    Ok(())
}

async fn run_range_load(
    client: &reqwest::Client,
    base: &str,
    token: &str,
    id: &str,
    total: u64,
) -> Result<u128, String> {
    let url = format!("{base}/v1/media/{id}");
    let end = 65_535_u64.min(total - 1);
    let range = format!("bytes=0-{end}");
    let per_worker = RANGE_LOAD_REQUESTS.div_ceil(RANGE_SEQUENTIAL_CONCURRENCY);
    let mut set = tokio::task::JoinSet::new();
    for worker in 0..RANGE_SEQUENTIAL_CONCURRENCY {
        let start_index = worker.saturating_mul(per_worker);
        if start_index >= RANGE_LOAD_REQUESTS {
            break;
        }
        let count = per_worker.min(RANGE_LOAD_REQUESTS - start_index);
        let client = client.clone();
        let url = url.clone();
        let token = token.to_owned();
        let range = range.clone();
        set.spawn(async move {
            let mut timings = Vec::with_capacity(count);
            for _ in 0..count {
                let started = Instant::now();
                let response = client
                    .get(&url)
                    .bearer_auth(&token)
                    .header("range", &range)
                    .send()
                    .await
                    .map_err(|error| error.to_string())?;
                let status = response.status().as_u16();
                let bytes = response.bytes().await.map_err(|error| error.to_string())?;
                if status != 206 {
                    return Err(format!("range GET returned {status}"));
                }
                if bytes.len() as u64 != end + 1 {
                    return Err("range GET returned the wrong length".to_owned());
                }
                timings.push(started.elapsed().as_micros());
            }
            Ok::<Vec<u128>, String>(timings)
        });
    }
    let mut all = Vec::with_capacity(RANGE_LOAD_REQUESTS);
    while let Some(joined) = set.join_next().await {
        let timings = joined.map_err(|error| error.to_string())??;
        all.extend(timings);
    }
    if all.len() != RANGE_LOAD_REQUESTS {
        return Err(format!(
            "expected {RANGE_LOAD_REQUESTS} range timings, got {}",
            all.len()
        ));
    }
    all.sort_unstable();
    let index = (all.len() * 95).div_ceil(100).saturating_sub(1);
    Ok(all.get(index).copied().unwrap_or(0))
}

struct StatusResult {
    status: u16,
    body: Value,
}

async fn get_status(
    client: &reqwest::Client,
    base: &str,
    token: &str,
    id: &str,
) -> Result<StatusResult, String> {
    let response = client
        .get(format!("{base}/v1/media/{id}/status"))
        .bearer_auth(token)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = response.status().as_u16();
    let bytes = response.bytes().await.map_err(|error| error.to_string())?;
    let body = serde_json::from_slice(&bytes).unwrap_or(Value::Null);
    Ok(StatusResult { status, body })
}

async fn http_json(
    client: &reqwest::Client,
    method: Method,
    url: &str,
    token: Option<&str>,
    body: Option<Value>,
    idempotency_key: Option<&str>,
) -> Result<(u16, Value), String> {
    let mut builder = client.request(method, url);
    if let Some(token) = token {
        builder = builder.bearer_auth(token);
    }
    if let Some(key) = idempotency_key {
        builder = builder.header("idempotency-key", key);
    }
    if let Some(body) = body {
        builder = builder.json(&body);
    }
    let response = builder.send().await.map_err(|error| error.to_string())?;
    let status = response.status().as_u16();
    let bytes = response.bytes().await.map_err(|error| error.to_string())?;
    let value = if bytes.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&bytes).unwrap_or(Value::Null)
    };
    Ok((status, value))
}

async fn put_chunk(
    client: &reqwest::Client,
    base: &str,
    token: &str,
    id: &str,
    index: usize,
    bytes: &[u8],
) -> Result<(u16, Value), String> {
    let response = client
        .put(format!("{base}/v1/media/{id}/chunks/{index}"))
        .bearer_auth(token)
        .header("content-type", "application/octet-stream")
        .body(bytes.to_vec())
        .send()
        .await
        .map_err(|error| error.to_string())?;
    let status = response.status().as_u16();
    let body = response.bytes().await.map_err(|error| error.to_string())?;
    let value = if body.is_empty() {
        Value::Null
    } else {
        serde_json::from_slice(&body).unwrap_or(Value::Null)
    };
    Ok((status, value))
}

async fn get_bytes(
    client: &reqwest::Client,
    base: &str,
    token: Option<&str>,
    id: &str,
    range: Option<&str>,
) -> Result<RawResponse, String> {
    let mut builder = client.get(format!("{base}/v1/media/{id}"));
    if let Some(token) = token {
        builder = builder.bearer_auth(token);
    }
    if let Some(range) = range {
        builder = builder.header("range", range);
    }
    let response = builder.send().await.map_err(|error| error.to_string())?;
    let status = response.status().as_u16();
    let content_range = response
        .headers()
        .get("content-range")
        .and_then(|value| value.to_str().ok())
        .map(str::to_owned);
    let accept_ranges = response
        .headers()
        .get("accept-ranges")
        .and_then(|value| value.to_str().ok())
        .map(str::to_owned);
    let content_length = response
        .headers()
        .get("content-length")
        .and_then(|value| value.to_str().ok())
        .and_then(|value| value.parse::<u64>().ok());
    let body = response
        .bytes()
        .await
        .map_err(|error| error.to_string())?
        .to_vec();
    Ok(RawResponse {
        status,
        content_range,
        accept_ranges,
        content_length,
        body,
    })
}

fn chunk_bounds(total: usize, index: usize) -> (usize, usize) {
    let start = index.saturating_mul(MEDIA_CHUNK_BYTES);
    let end = start.saturating_add(MEDIA_CHUNK_BYTES).min(total);
    (start, end)
}

fn ciphertext_bytes(len: usize) -> Vec<u8> {
    let mut out = Vec::with_capacity(len);
    let mut state = 0x9e37_79b9_7f4a_7c15_u64;
    for _ in 0..len {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        out.push((state & 0xff) as u8);
    }
    out
}

fn hex_bytes(bytes: &[u8]) -> String {
    const DIGITS: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len().saturating_mul(2));
    for byte in bytes {
        let high = usize::from(byte >> 4);
        let low = usize::from(byte & 0x0f);
        if let (Some(&high_char), Some(&low_char)) = (DIGITS.get(high), DIGITS.get(low)) {
            out.push(char::from(high_char));
            out.push(char::from(low_char));
        }
    }
    out
}
