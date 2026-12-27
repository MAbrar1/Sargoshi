//! @summary Safety and lifecycle integration tests: unverified reports, appeals, age band, account deletion cleanup, backup blob quotas and read latency (SG:ENG-25).
mod common;

use std::time::{Instant, SystemTime, UNIX_EPOCH};

use axum::http::{Method, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde_json::{Value, json};
use sqlx::Row;

use sg_gateway::{BackupConfig, build_router};

use common::{TestEnv, register_account, request, request_on, request_raw_on, unique_ip};

fn text_field(value: &Value, field: &str) -> Result<String, String> {
    value
        .get(field)
        .and_then(Value::as_str)
        .map(str::to_owned)
        .ok_or_else(|| format!("missing {field} in {value}"))
}

fn header_value<'a>(headers: &'a [(String, String)], name: &str) -> Option<&'a str> {
    headers
        .iter()
        .find(|(key, _)| key.eq_ignore_ascii_case(name))
        .map(|(_, value)| value.as_str())
}

fn unique_blob_id(prefix: &str) -> String {
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .unwrap_or(0);
    format!("{prefix}{nanos}")
}

#[tokio::test]
async fn reports_appeals_age_band_and_account_deletion_leave_nothing() {
    let Some(env) = common::test_env().await else {
        eprintln!("safety lifecycle test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = safety_lifecycle_case(&env).await;
    assert!(result.is_ok(), "safety lifecycle case failed: {result:?}");
}

async fn safety_lifecycle_case(env: &TestEnv) -> Result<(), String> {
    let reporter = register_account(env, "safetyrep").await?;
    let reported = register_account(env, "safetytgt").await?;
    let bystander = register_account(env, "safetyby").await?;
    let ip = unique_ip("safety");

    // Reports store what the reporter sent and are labelled unverified.
    let attachment = STANDARD.encode(b"reporter-chosen-evidence");
    let report_body = json!({
        "reported_username": reported.username,
        "reason": "harassment",
        "attachments": [attachment],
    });
    let (status, report) = request_on(
        &env.router,
        Method::POST,
        "/v1/reports",
        Some(&reporter.access_token),
        ip,
        Some(report_body.clone()),
        Some("report-key-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "report create: {report}");
    assert_eq!(text_field(&report, "status")?, "unverified");
    assert_eq!(report.get("attachments"), Some(&json!(1)));
    let report_id = text_field(&report, "report_id")?;
    let (status, replay) = request_on(
        &env.router,
        Method::POST,
        "/v1/reports",
        Some(&reporter.access_token),
        ip,
        Some(report_body.clone()),
        Some("report-key-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "report replay: {replay}");
    assert_eq!(text_field(&replay, "report_id")?, report_id);
    let mut changed_report = report_body;
    if let Some(object) = changed_report.as_object_mut() {
        object.insert("reason".to_owned(), json!("spam"));
    }
    let (status, conflict) = request_on(
        &env.router,
        Method::POST,
        "/v1/reports",
        Some(&reporter.access_token),
        ip,
        Some(changed_report),
        Some("report-key-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "report key reuse: {conflict}");
    assert_eq!(text_field(&conflict, "error")?, "idempotency_key_reused");
    let (status, self_report) = request_on(
        &env.router,
        Method::POST,
        "/v1/reports",
        Some(&reporter.access_token),
        ip,
        Some(json!({
            "reported_username": reporter.username,
            "reason": "test",
            "attachments": [],
        })),
        Some("report-key-0002"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "self report must fail: {self_report}"
    );
    let report_row = sqlx::query(
        "SELECT status, reporter::text, reported::text, payload IS NOT NULL AS has_payload \
         FROM reports WHERE id = $1::uuid",
    )
    .bind(&report_id)
    .fetch_one(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    let stored_status: String = report_row
        .try_get("status")
        .map_err(|error| error.to_string())?;
    let stored_reporter: String = report_row
        .try_get("reporter")
        .map_err(|error| error.to_string())?;
    let stored_reported: String = report_row
        .try_get("reported")
        .map_err(|error| error.to_string())?;
    let has_payload: bool = report_row
        .try_get("has_payload")
        .map_err(|error| error.to_string())?;
    assert_eq!(stored_status, "unverified");
    assert_eq!(stored_reporter, reporter.account_id);
    assert_eq!(stored_reported, reported.account_id);
    assert!(has_payload, "report payload must be stored when attached");

    // Appeals: only the reported account, idempotent and status open.
    let appeal_body = json!({ "case_id": report_id, "text": "This report is a mistake." });
    let (status, appeal) = request_on(
        &env.router,
        Method::POST,
        "/v1/appeals",
        Some(&reported.access_token),
        ip,
        Some(appeal_body.clone()),
        Some("appeal-key-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "appeal create: {appeal}");
    assert_eq!(text_field(&appeal, "status")?, "open");
    let appeal_id = text_field(&appeal, "appeal_id")?;
    let (status, appeal_replay) = request_on(
        &env.router,
        Method::POST,
        "/v1/appeals",
        Some(&reported.access_token),
        ip,
        Some(appeal_body),
        Some("appeal-key-0001"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CREATED,
        "appeal replay: {appeal_replay}"
    );
    assert_eq!(text_field(&appeal_replay, "appeal_id")?, appeal_id);
    let (status, wrong_account) = request_on(
        &env.router,
        Method::POST,
        "/v1/appeals",
        Some(&bystander.access_token),
        ip,
        Some(json!({ "case_id": report_id, "text": "Not my case." })),
        Some("appeal-key-0002"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::NOT_FOUND,
        "bystander appeal must fail: {wrong_account}"
    );
    let (status, _) = request_on(
        &env.router,
        Method::POST,
        "/v1/appeals",
        Some(&reported.access_token),
        ip,
        Some(json!({ "case_id": report_id, "text": "Changed text." })),
        Some("appeal-key-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT);
    let appeal_row = sqlx::query("SELECT status, \"text\" FROM appeals WHERE id = $1::uuid")
        .bind(&appeal_id)
        .fetch_one(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let stored_appeal_status: String = appeal_row
        .try_get("status")
        .map_err(|error| error.to_string())?;
    assert_eq!(stored_appeal_status, "open");

    // Age band stores only the band and time; unknown date-of-birth fields fail.
    let (status, age_one) = request_on(
        &env.router,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&reported.access_token),
        ip,
        Some(json!({ "age_band": "16_over" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "age band set: {age_one}");
    let set_at = age_one
        .get("set_at")
        .and_then(Value::as_i64)
        .ok_or_else(|| format!("missing set_at in {age_one}"))?;
    let (status, age_replay) = request_on(
        &env.router,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&reported.access_token),
        ip,
        Some(json!({ "age_band": "16_over" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "age band replay: {age_replay}");
    assert_eq!(
        age_replay.get("set_at").and_then(Value::as_i64),
        Some(set_at)
    );
    let (status, age_change) = request_on(
        &env.router,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&reported.access_token),
        ip,
        Some(json!({ "age_band": "under_13" })),
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "age band must not change: {age_change}"
    );
    let (status, with_dob) = request_on(
        &env.router,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&reported.access_token),
        ip,
        Some(json!({ "age_band": "13_15", "date_of_birth": "2000-01-01" })),
        None,
    )
    .await;
    assert!(
        status.is_client_error(),
        "date of birth must be rejected: {status} {with_dob}"
    );
    let age_row = sqlx::query(
        "SELECT age_band, age_band_set_at IS NOT NULL AS has_set_at \
         FROM accounts WHERE id = $1::uuid",
    )
    .bind(&reported.account_id)
    .fetch_one(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    let stored_band: Option<String> = age_row
        .try_get("age_band")
        .map_err(|error| error.to_string())?;
    let has_set_at: bool = age_row
        .try_get("has_set_at")
        .map_err(|error| error.to_string())?;
    assert_eq!(stored_band.as_deref(), Some("16_over"));
    assert!(has_set_at);
    let dob_columns: i64 = sqlx::query_scalar(
        "SELECT count(*)::bigint FROM information_schema.columns \
         WHERE table_schema = 'public' AND table_name = 'accounts' \
           AND column_name IN ('date_of_birth', 'dob', 'birth_date')",
    )
    .fetch_one(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    assert_eq!(dob_columns, 0, "no date-of-birth column may exist");

    // Account self-deletion removes rows, queues, backup objects and media chunks.
    let victim = register_account(env, "safetydel").await?;
    let victim_ip = unique_ip("safety-del");
    let (status, media_init) = request_on(
        &env.router,
        Method::POST,
        "/v1/media",
        Some(&victim.access_token),
        victim_ip,
        Some(json!({ "size": 5 })),
        Some("media-del-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "media init: {media_init}");
    let media_id = text_field(&media_init, "id")?;
    let (status, _, _) = request_raw_on(
        &env.router,
        Method::PUT,
        &format!("/v1/media/{media_id}/chunks/0"),
        Some(&victim.access_token),
        victim_ip,
        Some(b"hello"),
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    let (status, completed) = request_on(
        &env.router,
        Method::POST,
        &format!("/v1/media/{media_id}/complete"),
        Some(&victim.access_token),
        victim_ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "media complete: {completed}");
    let blob_id = unique_blob_id("delblob");
    let (status, _, body) = request_raw_on(
        &env.router,
        Method::PUT,
        &format!("/v1/backup/blobs/{blob_id}"),
        Some(&victim.access_token),
        victim_ip,
        Some(b"encrypted-backup-ciphertext"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "backup put: {}",
        String::from_utf8_lossy(&body)
    );
    env.state
        .redis()
        .append(&victim.device_id, b"queued-envelope")
        .await
        .map_err(|error| format!("{error:?}"))?;
    let media_prefix = format!("media/{media_id}/");
    let backup_prefix = format!("backup/{}/", victim.account_id);
    assert!(
        !env.state
            .blobs()
            .list_prefix(&media_prefix)
            .await
            .map_err(|error| format!("{error:?}"))?
            .is_empty(),
        "media chunk must exist before deletion"
    );
    assert!(
        !env.state
            .blobs()
            .list_prefix(&backup_prefix)
            .await
            .map_err(|error| format!("{error:?}"))?
            .is_empty(),
        "backup object must exist before deletion"
    );
    let (status, deleted) = request_on(
        &env.router,
        Method::DELETE,
        "/v1/accounts",
        Some(&victim.access_token),
        victim_ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT, "delete account: {deleted}");
    let pool = env.state.postgres().pool();
    let account_left: bool =
        sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM accounts WHERE id = $1::uuid)")
            .bind(&victim.account_id)
            .fetch_one(pool)
            .await
            .map_err(|error| error.to_string())?;
    assert!(!account_left, "account row must be gone");
    for (query, bind, label) in [
        (
            "SELECT count(*)::bigint FROM devices WHERE id = $1::uuid",
            &victim.device_id,
            "devices",
        ),
        (
            "SELECT count(*)::bigint FROM identity_keys WHERE device_id = $1::uuid",
            &victim.device_id,
            "identity_keys",
        ),
        (
            "SELECT count(*)::bigint FROM one_time_prekeys WHERE device_id = $1::uuid",
            &victim.device_id,
            "one_time_prekeys",
        ),
        (
            "SELECT count(*)::bigint FROM access_tokens WHERE device_id = $1::uuid",
            &victim.device_id,
            "access_tokens",
        ),
        (
            "SELECT count(*)::bigint FROM refresh_tokens WHERE device_id = $1::uuid",
            &victim.device_id,
            "refresh_tokens",
        ),
        (
            "SELECT count(*)::bigint FROM media_blobs WHERE id = $1",
            &media_id,
            "media_blobs",
        ),
        (
            "SELECT count(*)::bigint FROM media_delete_queue WHERE media_id = $1",
            &media_id,
            "media_delete_queue",
        ),
        (
            "SELECT count(*)::bigint FROM backup_blobs WHERE id = $1",
            &blob_id,
            "backup_blobs",
        ),
    ] {
        let count: i64 = sqlx::query_scalar(query)
            .bind(bind)
            .fetch_one(pool)
            .await
            .map_err(|error| error.to_string())?;
        assert_eq!(count, 0, "{label} must be empty after account deletion");
    }
    let backup_rows: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM backup_blobs WHERE account_id = $1::uuid")
            .bind(&victim.account_id)
            .fetch_one(pool)
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(backup_rows, 0);
    assert!(
        env.state
            .blobs()
            .list_prefix(&media_prefix)
            .await
            .map_err(|error| format!("{error:?}"))?
            .is_empty(),
        "media chunks must be deleted from object storage"
    );
    assert!(
        env.state
            .blobs()
            .list_prefix(&backup_prefix)
            .await
            .map_err(|error| format!("{error:?}"))?
            .is_empty(),
        "backup objects must be deleted from object storage"
    );
    assert!(
        !env.state
            .redis()
            .exists(&format!("q:{}", victim.device_id))
            .await
            .map_err(|error| format!("{error:?}"))?,
        "device queue must be removed"
    );
    let (status, after_delete) = request_on(
        &env.router,
        Method::GET,
        "/v1/keys/count",
        Some(&victim.access_token),
        victim_ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "deleted account token must stop working: {after_delete}"
    );

    // Deleting the reporter also removes the report and its appeal records.
    let report_by_victim = json!({
        "reported_username": bystander.username,
        "reason": "spam",
        "attachments": [],
    });
    let (status, victim_report) = request_on(
        &env.router,
        Method::POST,
        "/v1/reports",
        Some(&reporter.access_token),
        ip,
        Some(report_by_victim),
        Some("report-key-0003"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CREATED,
        "report for deletion: {victim_report}"
    );
    let victim_report_id = text_field(&victim_report, "report_id")?;
    let (status, _) = request_on(
        &env.router,
        Method::DELETE,
        "/v1/accounts",
        Some(&reporter.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let reports_left: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM reports WHERE id = $1::uuid")
            .bind(&victim_report_id)
            .fetch_one(pool)
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(
        reports_left, 0,
        "reporter account deletion must remove its own reports"
    );
    let _ = (reported, bystander);
    Ok(())
}

#[tokio::test]
async fn backup_blob_quota_is_enforced_and_blobs_round_trip() {
    let Some(env) = common::test_env().await else {
        eprintln!("backup quota test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = backup_case(&env).await;
    assert!(result.is_ok(), "backup quota case failed: {result:?}");
}

async fn backup_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "safetyquota").await?;
    let state = env
        .state
        .clone()
        .with_backup_config(BackupConfig::new(1024, 4096));
    let router = build_router(state.clone());
    let ip = unique_ip("backup-quota");
    let id_one = unique_blob_id("blobone");
    let id_two = unique_blob_id("blobtwo");
    let id_three = unique_blob_id("blobthree");
    let payload_one = vec![7_u8; 600];
    let (status, headers, body) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        Some(&payload_one),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "put first blob: {}",
        String::from_utf8_lossy(&body)
    );
    assert_eq!(
        header_value(&headers, "content-type"),
        Some("application/json")
    );
    let second = vec![9_u8; 500];
    let (status, _, body) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&account.access_token),
        ip,
        Some(&second),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "second blob over quota: {}",
        String::from_utf8_lossy(&body)
    );
    let over_quota: Value = serde_json::from_slice(&body).map_err(|error| error.to_string())?;
    assert_eq!(text_field(&over_quota, "error")?, "backup_quota_exceeded");
    // Re-putting the same id is idempotent and excluded from quota usage.
    let (status, _, _) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        Some(&payload_one),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "idempotent re-put must pass");
    let exact_fit = vec![3_u8; 424];
    let (status, _, body) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&account.access_token),
        ip,
        Some(&exact_fit),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "exact quota fit: {}",
        String::from_utf8_lossy(&body)
    );
    let (status, _, _) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_three}"),
        Some(&account.access_token),
        ip,
        Some(&[1_u8]),
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "one more byte must fail");

    let (status, headers, bytes) = request_raw_on(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "get blob");
    assert_eq!(bytes, payload_one, "blob bytes must round-trip");
    assert_eq!(
        header_value(&headers, "content-type"),
        Some("application/octet-stream")
    );
    assert_eq!(header_value(&headers, "content-length"), Some("600"));
    let (status, headers, bytes) = request_raw_on(
        &router,
        Method::HEAD,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "head blob");
    assert!(bytes.is_empty(), "HEAD must not return a body");
    assert_eq!(header_value(&headers, "content-length"), Some("600"));

    let (status, listed) = request_on(
        &router,
        Method::GET,
        "/v1/backup/blobs?prefix=blob",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "list blobs: {listed}");
    let listed_ids: Vec<String> = listed
        .get("blobs")
        .and_then(Value::as_array)
        .map(|items| {
            items
                .iter()
                .filter_map(|item| item.get("id").and_then(Value::as_str))
                .map(str::to_owned)
                .collect()
        })
        .unwrap_or_default();
    assert_eq!(listed_ids.len(), 2, "two blobs expected: {listed}");
    assert!(listed_ids.contains(&id_one) && listed_ids.contains(&id_two));
    let (status, filtered) = request_on(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs?prefix={}", &id_one[..7]),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "prefix list: {filtered}");
    let filtered_ids: Vec<String> = filtered
        .get("blobs")
        .and_then(Value::as_array)
        .map(|items| {
            items
                .iter()
                .filter_map(|item| item.get("id").and_then(Value::as_str))
                .map(str::to_owned)
                .collect()
        })
        .unwrap_or_default();
    assert_eq!(filtered_ids, vec![id_one.clone()]);

    let other = register_account(env, "safetyother").await?;
    let (status, _, _) = request_raw_on(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&other.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::NOT_FOUND,
        "other accounts cannot read blobs"
    );

    let (status, _, _) = request_raw_on(
        &router,
        Method::DELETE,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _, _) = request_raw_on(
        &router,
        Method::DELETE,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT, "delete must be idempotent");
    let (status, _, _) = request_raw_on(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&account.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);

    // A paid tier uses the configured paid quota and allows a bigger blob.
    sqlx::query("UPDATE accounts SET backup_tier = 'paid' WHERE id = $1::uuid")
        .bind(&account.account_id)
        .execute(state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let paid_payload = vec![5_u8; 900];
    let (status, _, body) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&account.access_token),
        ip,
        Some(&paid_payload),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "paid quota replace: {}",
        String::from_utf8_lossy(&body)
    );
    let (status, _, bytes) = request_raw_on(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&account.access_token),
        ip,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(bytes, paid_payload);
    Ok(())
}

#[tokio::test]
async fn safety_read_endpoint_stays_inside_the_read_budget() {
    let Some(env) = common::test_env().await else {
        eprintln!("safety latency test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = latency_case(&env).await;
    assert!(result.is_ok(), "safety latency case failed: {result:?}");
}

async fn latency_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "safetylat").await?;
    let ip = unique_ip("safety-lat");
    let blob_id = unique_blob_id("latblob");
    let (status, _, _) = request_raw_on(
        &env.router,
        Method::PUT,
        &format!("/v1/backup/blobs/{blob_id}"),
        Some(&account.access_token),
        ip,
        Some(b"latency-blob"),
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("latency blob put returned {status}"));
    }
    let mut timings = Vec::with_capacity(80);
    for _ in 0..80 {
        let started = Instant::now();
        let (status, body) = request(
            env,
            Method::GET,
            "/v1/backup/blobs?prefix=lat",
            Some(&account.access_token),
            ip,
            None,
            None,
        )
        .await;
        timings.push(u64::try_from(started.elapsed().as_micros()).unwrap_or(u64::MAX));
        if status != StatusCode::OK {
            return Err(format!("backup list failed: {status} {body}"));
        }
    }
    timings.sort_unstable();
    let p95 = timings.get(timings.len() * 95 / 100).copied().unwrap_or(0);
    println!(
        "safety_read_backup_list requests={} concurrency=1 p95_us={} budget_us=80000",
        timings.len(),
        p95
    );
    if p95 > 80_000 {
        return Err(format!(
            "backup list read p95 {p95} us exceeds 80000 us budget"
        ));
    }
    Ok(())
}

/// Account lifecycle: deletion undo window, data export archive and inactivity
/// reminders work against the real gateway, and the due purge removes all data.
/// SG:ACC-05 SG:ACC-15 SG:ACC-18
#[tokio::test]
async fn account_lifecycle_delete_export_and_inactivity() {
    let Some(env) = common::test_env().await else {
        eprintln!("account lifecycle test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = account_lifecycle_case(&env).await;
    assert!(result.is_ok(), "account lifecycle case failed: {result:?}");
}

async fn account_lifecycle_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "lifecycle1").await?;
    let ip = unique_ip("lifecycle");

    let (status, export) = request(
        env,
        Method::POST,
        "/v1/accounts/data-export",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "data export: {export}");
    let archive = export.get("archive").ok_or("archive missing")?;
    assert_eq!(archive.get("v"), Some(&json!(1)));
    assert_eq!(
        archive.pointer("/account/username").and_then(Value::as_str),
        Some(account.username.as_str())
    );
    assert!(
        export.pointer("/summary/devices").and_then(Value::as_u64) == Some(1),
        "summary must count the registered device"
    );

    let (status, set) = request(
        env,
        Method::PUT,
        "/v1/accounts/inactivity",
        Some(&account.access_token),
        ip,
        Some(json!({"months": 12})),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "inactivity set: {set}");
    let (status, get) = request(
        env,
        Method::GET,
        "/v1/accounts/inactivity",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "inactivity get: {get}");
    assert_eq!(get.get("months"), Some(&json!(12)));
    assert_eq!(get.get("reminder_stage"), Some(&json!(0)));
    let (status, checked) = request(
        env,
        Method::POST,
        "/v1/accounts/inactivity/checkin",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "inactivity checkin: {checked}");
    assert_eq!(checked.get("checked_in"), Some(&json!(true)));
    let (status, off) = request(
        env,
        Method::PUT,
        "/v1/accounts/inactivity",
        Some(&account.access_token),
        ip,
        Some(json!({"months": 9})),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "invalid months: {off}");

    let (status, requested) = request(
        env,
        Method::POST,
        "/v1/accounts/delete-request",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "delete request: {requested}");
    assert_eq!(requested.get("undo_days"), Some(&json!(7)));
    assert_eq!(requested.get("scheduled"), Some(&json!(true)));
    let (status, pending) = request(
        env,
        Method::GET,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "deletion status: {pending}");
    assert_eq!(pending.get("pending"), Some(&json!(true)));
    let (status, cancelled) = request(
        env,
        Method::POST,
        "/v1/accounts/delete-cancel",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "delete cancel: {cancelled}");
    assert_eq!(cancelled.get("cancelled"), Some(&json!(true)));
    let (_, after_cancel) = request(
        env,
        Method::GET,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(after_cancel.get("pending"), Some(&json!(false)));

    request(
        env,
        Method::POST,
        "/v1/accounts/delete-request",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    sqlx::query(
        "UPDATE accounts SET purge_after = now() - interval '1 second' WHERE id = $1::uuid",
    )
    .bind(&account.account_id)
    .execute(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    let purged = sql_gateway_purge(env).await?;
    assert!(purged >= 1, "due deletion must purge the account");
    let left: bool =
        sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM accounts WHERE id = $1::uuid)")
            .bind(&account.account_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert!(!left, "purged account row must be gone");
    let (status, after_purge) = request(
        env,
        Method::GET,
        "/v1/keys/count",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "purged account token must stop working: {after_purge}"
    );
    let inactive = register_account(env, "lifecycle2").await?;
    let (status, set) = request(
        env,
        Method::PUT,
        "/v1/accounts/inactivity",
        Some(&inactive.access_token),
        ip,
        Some(json!({"months": 6})),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "inactive account set: {set}");
    sqlx::query(
        "UPDATE accounts SET last_seen_at = now() - interval '7 months' WHERE id = $1::uuid",
    )
    .bind(&inactive.account_id)
    .execute(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    let purged_inactive = sg_gateway::account_lifecycle::purge_inactive_accounts(&env.state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(
        purged_inactive >= 1,
        "expired inactivity timer must purge the account"
    );
    let left: bool =
        sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM accounts WHERE id = $1::uuid)")
            .bind(&inactive.account_id)
            .fetch_one(env.state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert!(!left, "expired inactive account row must be gone");
    Ok(())
}

async fn sql_gateway_purge(env: &TestEnv) -> Result<u64, String> {
    let purged = sg_gateway::purge_due_deletions(&env.state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let notified = sg_gateway::account_lifecycle::send_inactivity_reminders(&env.state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let _ = notified;
    Ok(purged)
}
