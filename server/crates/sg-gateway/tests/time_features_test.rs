//! @summary Integration tests for scheduled envelopes, check-in timers, signed update manifest rollback, signed bridges and backup blob quotas with a concurrency-8 PUT measurement (SG:ENG-26, SG:ENG-25).
use std::net::{IpAddr, Ipv4Addr, SocketAddr};
use std::path::PathBuf;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use axum::Router;
use axum::body::Body;
use axum::extract::ConnectInfo;
use axum::http::{HeaderMap, Method, Request, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use http_body_util::BodyExt;
use serde_json::{Value, json};
use sg_crypto::asymmetric::Ed25519SigningKey;
use sg_gateway::updates::{
    BridgeEntry, SignedBridgeList, SignedUpdates, UpdateManifest, bridge_signing_bytes, hex_encode,
    manifest_signing_bytes,
};
use sg_gateway::{build_router, release_due_checkins, release_due_scheduled};
use sha2::{Digest, Sha256};
use tower::ServiceExt;

mod common;

use common::{
    GatewayProcess, register_account, request, request_on, test_env, unique_ip, wait_health,
};

const BACKUP_PUT_BUDGET_US: u128 = 400_000;
const BACKUP_PUT_WRITES: usize = 80;
const BACKUP_PUT_CONCURRENCY: usize = 8;
const BACKUP_PUT_BYTES: usize = 4_096;

#[tokio::test]
async fn scheduled_envelopes_release_repeat_cancel_and_checkin_timer() {
    let Some(env) = test_env().await else {
        eprintln!("time feature test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = scheduled_and_checkin_case(&env).await;
    assert!(result.is_ok(), "scheduled/check-in case failed: {result:?}");
}

#[tokio::test]
async fn signed_manifest_rejects_rollback_and_bridges_verify() {
    let Some(env) = test_env().await else {
        eprintln!("signed update test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = signed_updates_case(&env).await;
    assert!(result.is_ok(), "signed updates case failed: {result:?}");
}

#[tokio::test]
async fn backup_blob_quota_idempotency_and_isolation() {
    let Some(env) = test_env().await else {
        eprintln!("backup blob test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = backup_blob_case(&env).await;
    assert!(result.is_ok(), "backup blob case failed: {result:?}");
}

#[tokio::test]
async fn backup_blob_put_concurrency_8_measurement() {
    let Some(env) = test_env().await else {
        eprintln!("backup load test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = backup_put_load_case(&env).await;
    assert!(result.is_ok(), "backup load case failed: {result:?}");
}

async fn scheduled_and_checkin_case(env: &common::TestEnv) -> Result<(), String> {
    let sender = register_account(env, "timesend").await?;
    let recipient = register_account(env, "timerecv").await?;
    let ip = unique_ip("schedule");
    let now = unix_now()?;
    let release_at = now + 600;
    let sealed = vec![7_u8, 8, 9, 10, 11, 12, 13, 14];
    let sealed_b64 = STANDARD.encode(&sealed);
    let envelope = json!({
        "device_id": recipient.device_id,
        "bytes": sealed_b64,
        "ttl_s": 3600,
        "class": "message",
    });
    let schedule_body = json!({
        "envelopes": [envelope.clone()],
        "release_at": release_at,
        "repeat_every_s": 60,
        "repeat_until": release_at + 120,
    });
    let (status, body) = request(
        env,
        Method::POST,
        &format!("/v1/messages/{}/scheduled", recipient.username),
        Some(&sender.access_token),
        ip,
        Some(schedule_body.clone()),
        Some("sched-test-0001"),
    )
    .await;
    if status != StatusCode::CREATED {
        return Err(format!("schedule create returned {status}: {body}"));
    }
    let schedule_id = body
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing schedule id".to_owned())?
        .to_owned();
    let (replay_status, replay_body) = request(
        env,
        Method::POST,
        &format!("/v1/messages/{}/scheduled", recipient.username),
        Some(&sender.access_token),
        ip,
        Some(schedule_body),
        Some("sched-test-0001"),
    )
    .await;
    if replay_status != StatusCode::CREATED || replay_body != body {
        return Err("scheduled idempotent replay did not match".to_owned());
    }
    let before = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if !before.is_empty() {
        return Err("queue must be empty before release".to_owned());
    }
    let due_before = release_due_scheduled(&env.state, release_at - 1)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if due_before != 0 {
        return Err(format!("released {due_before} schedules before due time"));
    }
    release_due_scheduled(&env.state, release_at + 1)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let after_first = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if after_first.len() != 1 || after_first[0].envelope != sealed {
        return Err(format!(
            "expected one queued envelope after release, got {}",
            after_first.len()
        ));
    }
    release_due_scheduled(&env.state, release_at + 61)
        .await
        .map_err(|error| format!("{error:?}"))?;
    release_due_scheduled(&env.state, release_at + 121)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let after_three = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if after_three.len() != 3 {
        return Err(format!(
            "expected three repeating releases, got {}",
            after_three.len()
        ));
    }
    release_due_scheduled(&env.state, release_at + 200)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let completed: bool = sqlx::query_scalar(
        "SELECT completed_at IS NOT NULL FROM scheduled_envelopes WHERE id = $1::uuid",
    )
    .bind(&schedule_id)
    .fetch_one(env.state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    if !completed {
        return Err("repeating schedule did not complete after its end time".to_owned());
    }

    // Cancel an upcoming schedule and confirm it never delivers.
    let (status, cancel_body) = request(
        env,
        Method::POST,
        &format!("/v1/messages/{}/scheduled", recipient.username),
        Some(&sender.access_token),
        ip,
        Some(json!({ "envelopes": [envelope.clone()], "release_at": release_at + 300 })),
        Some("sched-test-0002"),
    )
    .await;
    if status != StatusCode::CREATED {
        return Err(format!("second schedule returned {status}: {cancel_body}"));
    }
    let cancel_id = cancel_body
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing cancel schedule id".to_owned())?;
    let (status, _) = request(
        env,
        Method::DELETE,
        &format!("/v1/scheduled/{cancel_id}"),
        Some(&sender.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::NO_CONTENT {
        return Err(format!("schedule cancel returned {status}"));
    }
    let (status, _) = request(
        env,
        Method::DELETE,
        &format!("/v1/scheduled/{cancel_id}"),
        Some(&sender.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::NO_CONTENT {
        return Err("schedule cancel is not idempotent".to_owned());
    }
    release_due_scheduled(&env.state, release_at + 301)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let pending_after_cancel = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if pending_after_cancel.len() != 3 {
        return Err("cancelled schedule delivered a message".to_owned());
    }

    // Check-in timer: create, replay, heartbeat extends and is idempotent, then release.
    let deadline = now + 600;
    let checkin_body = json!({
        "envelopes_for_trusted_contacts": [envelope.clone()],
        "deadline": deadline,
    });
    let (status, checkin) = request(
        env,
        Method::POST,
        "/v1/checkins",
        Some(&sender.access_token),
        ip,
        Some(checkin_body.clone()),
        Some("checkin-test-0001"),
    )
    .await;
    if status != StatusCode::CREATED {
        return Err(format!("check-in create returned {status}: {checkin}"));
    }
    let (replay_status, replay_body) = request(
        env,
        Method::POST,
        "/v1/checkins",
        Some(&sender.access_token),
        ip,
        Some(checkin_body),
        Some("checkin-test-0001"),
    )
    .await;
    if replay_status != StatusCode::CREATED || replay_body != checkin {
        return Err("check-in idempotent replay did not match".to_owned());
    }
    let checkin_id = checkin
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing check-in id".to_owned())?
        .to_owned();
    let heartbeat_url = format!("/v1/checkins/{checkin_id}/heartbeat");
    let (status, heartbeat) = request(
        env,
        Method::POST,
        &heartbeat_url,
        Some(&sender.access_token),
        ip,
        Some(json!({ "extend_s": 300 })),
        Some("checkin-hb-0001"),
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("heartbeat returned {status}: {heartbeat}"));
    }
    let new_deadline = heartbeat
        .get("deadline")
        .and_then(Value::as_u64)
        .ok_or_else(|| "missing heartbeat deadline".to_owned())?;
    if new_deadline < deadline + 300 {
        return Err(format!(
            "heartbeat deadline {new_deadline} did not extend past {}",
            deadline + 300
        ));
    }
    let (status, heartbeat_replay) = request(
        env,
        Method::POST,
        &heartbeat_url,
        Some(&sender.access_token),
        ip,
        Some(json!({ "extend_s": 300 })),
        Some("checkin-hb-0001"),
    )
    .await;
    if status != StatusCode::OK || heartbeat_replay != heartbeat {
        return Err("heartbeat idempotent replay did not match".to_owned());
    }
    release_due_checkins(&env.state, deadline + 1)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let before_deadline = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if before_deadline.len() != 3 {
        return Err("heartbeat did not postpone check-in release".to_owned());
    }
    release_due_checkins(&env.state, new_deadline + 1)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let after_expiry = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if after_expiry.len() != 4 || after_expiry[3].envelope != sealed {
        return Err(format!(
            "check-in did not release pre-sealed envelopes, got {}",
            after_expiry.len()
        ));
    }
    release_due_checkins(&env.state, new_deadline + 5)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let after_repeat = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if after_repeat.len() != 4 {
        return Err("check-in released more than once".to_owned());
    }

    // Cancel another check-in idempotently.
    let (status, second_checkin) = request(
        env,
        Method::POST,
        "/v1/checkins",
        Some(&sender.access_token),
        ip,
        Some(json!({ "envelopes_for_trusted_contacts": [envelope], "deadline": now + 610 })),
        Some("checkin-test-0002"),
    )
    .await;
    if status != StatusCode::CREATED {
        return Err(format!(
            "second check-in returned {status}: {second_checkin}"
        ));
    }
    let second_id = second_checkin
        .get("id")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing second check-in id".to_owned())?;
    for _ in 0..2 {
        let (status, _) = request(
            env,
            Method::DELETE,
            &format!("/v1/checkins/{second_id}"),
            Some(&sender.access_token),
            ip,
            None,
            None,
        )
        .await;
        if status != StatusCode::NO_CONTENT {
            return Err(format!("check-in cancel returned {status}"));
        }
    }
    release_due_checkins(&env.state, now + 700)
        .await
        .map_err(|error| format!("{error:?}"))?;
    let after_cancel = env
        .state
        .redis()
        .pending(&recipient.device_id)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if after_cancel.len() != 4 {
        return Err("cancelled check-in delivered envelopes".to_owned());
    }

    // Invalid request shapes are rejected before any queue work.
    let (status, invalid) = request(
        env,
        Method::POST,
        &format!("/v1/messages/{}/scheduled", recipient.username),
        Some(&sender.access_token),
        ip,
        Some(json!({ "envelopes": [envelope], "release_at": release_at, "repeat_every_s": 60 })),
        Some("sched-test-0003"),
    )
    .await;
    if status != StatusCode::BAD_REQUEST {
        return Err(format!("invalid repeat rule returned {status}: {invalid}"));
    }
    Ok(())
}

async fn signed_updates_case(env: &common::TestEnv) -> Result<(), String> {
    sqlx::query("DELETE FROM update_manifest_state")
        .execute(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let signing = Ed25519SigningKey::from_bytes([0x33_u8; 32]);
    let verifying = signing.verifying_key();
    let public_hex = hex_encode(verifying.as_bytes());
    let manifest_v5 = sign_manifest(&signing, 5, 2, "release five")?;
    let manifest_v1 = sign_manifest(&signing, 1, 1, "rollback release")?;
    let bridges = sign_bridges(&signing, 3, &[("wss://bridge-one.example/ws", 0x44)])?;
    let nonce = unique_nonce()?;
    let manifest_path = temp_file("manifest", nonce);
    let rollback_path = temp_file("rollback", nonce);
    let bridges_path = temp_file("bridges", nonce);
    let tampered_path = temp_file("tampered", nonce);
    write_json(&manifest_path, &manifest_v5)?;
    write_json(&rollback_path, &manifest_v1)?;
    write_json(&bridges_path, &bridges)?;
    let mut tampered = bridges.clone();
    if let Some(entry) = tampered.bridges.first_mut() {
        entry.address = "wss://evil.example/ws".to_owned();
    }
    write_json(&tampered_path, &tampered)?;

    let result = async {
        let updates = SignedUpdates::load(
            Some((&manifest_path, public_hex.as_str())),
            Some((&bridges_path, public_hex.as_str())),
        )
        .map_err(|error| format!("{error:?}"))?;
        let router = build_router(env.state.clone().with_updates(Some(updates)));
        let ip = unique_ip("updates");
        let (status, served) = request_on(
            &router,
            Method::GET,
            "/v1/updates/manifest",
            None,
            ip,
            None,
            None,
        )
        .await;
        if status != StatusCode::OK {
            return Err(format!("manifest GET returned {status}: {served}"));
        }
        let manifest: UpdateManifest =
            serde_json::from_value(served.clone()).map_err(|error| error.to_string())?;
        if manifest.version != 5 {
            return Err(format!(
                "expected manifest version 5, got {}",
                manifest.version
            ));
        }
        let signature_bytes = sg_gateway::updates::hex_decode(&manifest.signature)
            .ok_or_else(|| "bad signature hex".to_owned())?;
        let signature = sg_crypto::asymmetric::Ed25519Signature::from_slice(&signature_bytes)
            .map_err(|error| format!("{error:?}"))?;
        verifying
            .verify_strict(&manifest_signing_bytes(&manifest), &signature)
            .map_err(|error| format!("returned manifest signature failed: {error:?}"))?;

        let (status, rollback_current) = request_on(
            &router,
            Method::GET,
            "/v1/updates/manifest?current_version=6",
            None,
            unique_ip("updates"),
            None,
            None,
        )
        .await;
        if status != StatusCode::CONFLICT
            || rollback_current.get("error").and_then(Value::as_str) != Some("manifest_rollback")
        {
            return Err(format!(
                "current_version rollback returned {status}: {rollback_current}"
            ));
        }

        // A validly signed older manifest is rejected after version 5 was served.
        let old_updates = SignedUpdates::load(
            Some((&rollback_path, public_hex.as_str())),
            Some((&bridges_path, public_hex.as_str())),
        )
        .map_err(|error| format!("{error:?}"))?;
        let old_router = build_router(env.state.clone().with_updates(Some(old_updates)));
        let (status, persisted_rollback) = request_on(
            &old_router,
            Method::GET,
            "/v1/updates/manifest",
            None,
            unique_ip("updates"),
            None,
            None,
        )
        .await;
        if status != StatusCode::CONFLICT
            || persisted_rollback.get("error").and_then(Value::as_str) != Some("manifest_rollback")
        {
            return Err(format!(
                "persisted manifest rollback returned {status}: {persisted_rollback}"
            ));
        }

        let (status, served_bridges) = request_on(
            &router,
            Method::GET,
            "/v1/bridges",
            None,
            unique_ip("updates"),
            None,
            None,
        )
        .await;
        if status != StatusCode::OK {
            return Err(format!("bridges GET returned {status}: {served_bridges}"));
        }
        let list: SignedBridgeList =
            serde_json::from_value(served_bridges).map_err(|error| error.to_string())?;
        let bridge_signature_bytes = sg_gateway::updates::hex_decode(&list.signature)
            .ok_or_else(|| "bad bridge signature hex".to_owned())?;
        let bridge_signature =
            sg_crypto::asymmetric::Ed25519Signature::from_slice(&bridge_signature_bytes)
                .map_err(|error| format!("{error:?}"))?;
        verifying
            .verify_strict(&bridge_signing_bytes(&list), &bridge_signature)
            .map_err(|error| format!("bridge signature failed: {error:?}"))?;
        if list.bridges.len() != 1 || list.bridges[0].address != "wss://bridge-one.example/ws" {
            return Err("bridge list content mismatch".to_owned());
        }

        let tampered_result = SignedUpdates::load(
            Some((&manifest_path, public_hex.as_str())),
            Some((&tampered_path, public_hex.as_str())),
        );
        if tampered_result.is_ok() {
            return Err("tampered bridge list must fail signature verification".to_owned());
        }
        Ok(())
    }
    .await;
    sqlx::query("DELETE FROM update_manifest_state")
        .execute(env.state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    let _ = std::fs::remove_file(&manifest_path);
    let _ = std::fs::remove_file(&rollback_path);
    let _ = std::fs::remove_file(&bridges_path);
    let _ = std::fs::remove_file(&tampered_path);
    result
}

async fn backup_blob_case(env: &common::TestEnv) -> Result<(), String> {
    let owner = register_account(env, "backupown").await?;
    let other = register_account(env, "backupother").await?;
    let quota = 64 * 1024_u64;
    let router = build_router(env.state.clone().with_backup_quota_bytes(quota));
    let ip = unique_ip("backup");
    let id_one = "backup-blob-0001";
    let id_two = "backup-blob-0002";
    let first = vec![0x41_u8; 40 * 1024];
    let second = vec![0x42_u8; 40 * 1024];

    let (status, headers, body) = raw_request(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&owner.access_token),
        ip,
        Some("application/octet-stream"),
        first.clone(),
    )
    .await?;
    if status != StatusCode::CREATED {
        return Err(format!(
            "first backup PUT returned {status}: {}",
            text(&body)
        ));
    }
    let _ = headers;
    let (status, _, replay) = raw_request(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&owner.access_token),
        ip,
        Some("application/octet-stream"),
        first.clone(),
    )
    .await?;
    if status != StatusCode::OK || replay != body {
        return Err(format!("backup idempotent replay returned {status}"));
    }
    let (status, _, conflict) = raw_request(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&owner.access_token),
        ip,
        Some("application/octet-stream"),
        second.clone(),
    )
    .await?;
    if status != StatusCode::CONFLICT
        || parse_json(&conflict).get("error").and_then(Value::as_str) != Some("backup_blob_exists")
    {
        return Err(format!(
            "backup conflict returned {status}: {}",
            text(&conflict)
        ));
    }
    let (status, _, quota_body) = raw_request(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&owner.access_token),
        ip,
        Some("application/octet-stream"),
        second.clone(),
    )
    .await?;
    if status != StatusCode::PAYLOAD_TOO_LARGE
        || parse_json(&quota_body).get("error").and_then(Value::as_str) != Some("quota_exceeded")
    {
        return Err(format!(
            "backup quota returned {status}: {}",
            text(&quota_body)
        ));
    }
    let keys_after_quota = env
        .state
        .blobs()
        .list_prefix(&format!("backup/{}/", owner.account_id))
        .await
        .map_err(|error| format!("{error:?}"))?;
    if keys_after_quota
        .iter()
        .any(|meta| meta.key.ends_with(id_two))
    {
        return Err("quota-rejected backup object was not removed from storage".to_owned());
    }

    let (status, headers, fetched) = raw_request(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&owner.access_token),
        ip,
        None,
        Vec::new(),
    )
    .await?;
    if status != StatusCode::OK || fetched != first {
        return Err(format!(
            "backup GET returned {status} with {} bytes",
            fetched.len()
        ));
    }
    if headers
        .get("content-length")
        .and_then(|value| value.to_str().ok())
        != Some("40960")
    {
        return Err("backup GET content-length mismatch".to_owned());
    }
    let (status, headers, head_body) = raw_request(
        &router,
        Method::HEAD,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&owner.access_token),
        ip,
        None,
        Vec::new(),
    )
    .await?;
    if status != StatusCode::OK
        || !head_body.is_empty()
        || headers
            .get("content-length")
            .and_then(|value| value.to_str().ok())
            != Some("40960")
    {
        return Err(format!("backup HEAD returned {status}"));
    }
    let (status, list) = request_on(
        &router,
        Method::GET,
        "/v1/backup/blobs?prefix=backup-blob",
        Some(&owner.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("backup LIST returned {status}: {list}"));
    }
    let listed = list
        .get("blobs")
        .and_then(Value::as_array)
        .map_or(0, Vec::len);
    if listed != 1 {
        return Err(format!("expected one listed backup blob, got {listed}"));
    }
    let (status, _, _) = raw_request(
        &router,
        Method::GET,
        &format!("/v1/backup/blobs/{id_one}"),
        Some(&other.access_token),
        unique_ip("backup"),
        None,
        Vec::new(),
    )
    .await?;
    if status != StatusCode::NOT_FOUND {
        return Err(format!("another account read backup blob: {status}"));
    }
    for _ in 0..2 {
        let (status, _, _) = raw_request(
            &router,
            Method::DELETE,
            &format!("/v1/backup/blobs/{id_one}"),
            Some(&owner.access_token),
            ip,
            None,
            Vec::new(),
        )
        .await?;
        if status != StatusCode::NO_CONTENT {
            return Err(format!("backup DELETE returned {status}"));
        }
    }
    let (status, _, _) = raw_request(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&owner.access_token),
        ip,
        Some("application/octet-stream"),
        second.clone(),
    )
    .await?;
    if status != StatusCode::CREATED {
        return Err(format!("backup PUT after delete returned {status}"));
    }
    let (status, _, _) = raw_request(
        &router,
        Method::DELETE,
        &format!("/v1/backup/blobs/{id_two}"),
        Some(&owner.access_token),
        ip,
        None,
        Vec::new(),
    )
    .await?;
    if status != StatusCode::NO_CONTENT {
        return Err(format!("backup DELETE second blob returned {status}"));
    }
    Ok(())
}

async fn backup_put_load_case(env: &common::TestEnv) -> Result<(), String> {
    let owner = register_account(env, "backuploa").await?;
    let gateway = GatewayProcess::start(env)?;
    let base = gateway.base_url();
    wait_health(&base).await?;
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(30))
        .build()
        .map_err(|error| error.to_string())?;
    let payload = vec![0x6b_u8; BACKUP_PUT_BYTES];
    let prefix = format!("loadbackup{}", unique_nonce()?);
    let per_worker = BACKUP_PUT_WRITES.div_ceil(BACKUP_PUT_CONCURRENCY);
    let mut set = tokio::task::JoinSet::new();
    for worker in 0..BACKUP_PUT_CONCURRENCY {
        let start_index = worker.saturating_mul(per_worker);
        if start_index >= BACKUP_PUT_WRITES {
            break;
        }
        let count = per_worker.min(BACKUP_PUT_WRITES - start_index);
        let client = client.clone();
        let url = base.clone();
        let token = owner.access_token.clone();
        let payload = payload.clone();
        let prefix = prefix.clone();
        set.spawn(async move {
            let mut timings = Vec::with_capacity(count);
            for offset in 0..count {
                let index = start_index + offset;
                let id = format!("{prefix}{index:04}");
                let started = Instant::now();
                let response = client
                    .put(format!("{url}/v1/backup/blobs/{id}"))
                    .bearer_auth(&token)
                    .header("content-type", "application/octet-stream")
                    .body(payload.clone())
                    .send()
                    .await
                    .map_err(|error| error.to_string())?;
                let status = response.status().as_u16();
                let _ = response.bytes().await.map_err(|error| error.to_string())?;
                if status != 201 {
                    return Err(format!("backup PUT {id} returned {status}"));
                }
                timings.push(started.elapsed().as_micros());
            }
            Ok::<Vec<u128>, String>(timings)
        });
    }
    let mut all = Vec::with_capacity(BACKUP_PUT_WRITES);
    while let Some(joined) = set.join_next().await {
        let timings = joined.map_err(|error| error.to_string())??;
        all.extend(timings);
    }
    if all.len() != BACKUP_PUT_WRITES {
        return Err(format!(
            "expected {BACKUP_PUT_WRITES} backup timings, got {}",
            all.len()
        ));
    }
    all.sort_unstable();
    let index = (all.len() * 95).div_ceil(100).saturating_sub(1);
    let p95 = all.get(index).copied().unwrap_or(0);
    println!(
        "backup_put_load writes={BACKUP_PUT_WRITES} concurrency={BACKUP_PUT_CONCURRENCY} p95_us={p95} budget_us={BACKUP_PUT_BUDGET_US}"
    );
    for index in 0..BACKUP_PUT_WRITES {
        let id = format!("{prefix}{index:04}");
        let response = client
            .delete(format!("{base}/v1/backup/blobs/{id}"))
            .bearer_auth(&owner.access_token)
            .send()
            .await
            .map_err(|error| error.to_string())?;
        if response.status().as_u16() != 204 {
            return Err(format!(
                "backup cleanup DELETE {id} returned {}",
                response.status()
            ));
        }
    }
    if p95 > BACKUP_PUT_BUDGET_US {
        return Err(format!(
            "backup PUT p95 {p95} us exceeds {BACKUP_PUT_BUDGET_US} us budget"
        ));
    }
    drop(gateway);
    Ok(())
}

fn sign_manifest(
    signing: &Ed25519SigningKey,
    version: u64,
    minimum_version: u64,
    notes: &str,
) -> Result<UpdateManifest, String> {
    let mut manifest = UpdateManifest {
        version,
        apk_url: format!("https://downloads.sargoshi.example/app-{version}.apk"),
        sha256: hex_encode(&Sha256::digest(format!("apk-{version}").as_bytes())),
        signing_cert_fingerprint: hex_encode(&Sha256::digest(b"signing-cert")),
        release_notes: notes.to_owned(),
        minimum_version,
        signature: String::new(),
    };
    let signature = signing
        .sign(&manifest_signing_bytes(&manifest))
        .map_err(|error| format!("{error:?}"))?;
    manifest.signature = hex_encode(signature.as_bytes());
    Ok(manifest)
}

fn sign_bridges(
    signing: &Ed25519SigningKey,
    version: u64,
    entries: &[(&str, u8)],
) -> Result<SignedBridgeList, String> {
    let mut list = SignedBridgeList {
        version,
        updated_at: 1_766_000_000,
        bridges: entries
            .iter()
            .map(|(address, seed)| BridgeEntry {
                address: (*address).to_owned(),
                fingerprint: hex_encode(&Sha256::digest([*seed; 8])),
            })
            .collect(),
        signature: String::new(),
    };
    let signature = signing
        .sign(&bridge_signing_bytes(&list))
        .map_err(|error| format!("{error:?}"))?;
    list.signature = hex_encode(signature.as_bytes());
    Ok(list)
}

async fn raw_request(
    router: &Router,
    method: Method,
    uri: &str,
    token: Option<&str>,
    ip: Ipv4Addr,
    content_type: Option<&str>,
    body: Vec<u8>,
) -> Result<(StatusCode, HeaderMap, Vec<u8>), String> {
    let mut builder = Request::builder().method(method).uri(uri);
    if let Some(token) = token {
        builder = builder.header("authorization", format!("Bearer {token}"));
    }
    if let Some(content_type) = content_type {
        builder = builder.header("content-type", content_type);
    }
    let request = builder
        .body(Body::from(body))
        .map_err(|error| error.to_string())?;
    let mut request = request;
    request
        .extensions_mut()
        .insert(ConnectInfo(SocketAddr::new(IpAddr::V4(ip), 40_001)));
    let response = match router.clone().oneshot(request).await {
        Ok(response) => response,
        Err(never) => match never {},
    };
    let status = response.status();
    let headers = response.headers().clone();
    let bytes = response
        .into_body()
        .collect()
        .await
        .map_err(|error| error.to_string())?
        .to_bytes()
        .to_vec();
    Ok((status, headers, bytes))
}

fn parse_json(bytes: &[u8]) -> Value {
    serde_json::from_slice(bytes).unwrap_or(Value::Null)
}

fn text(bytes: &[u8]) -> String {
    String::from_utf8_lossy(bytes).into_owned()
}

fn write_json<T: serde::Serialize>(path: &PathBuf, value: &T) -> Result<(), String> {
    let text = serde_json::to_string_pretty(value).map_err(|error| error.to_string())?;
    std::fs::write(path, text).map_err(|error| error.to_string())
}

fn temp_file(tag: &str, nonce: u128) -> PathBuf {
    std::env::temp_dir().join(format!(
        "sargoshi-{tag}-{}-{nonce}.json",
        std::process::id()
    ))
}

fn unique_nonce() -> Result<u128, String> {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_nanos())
        .map_err(|error| error.to_string())
}

fn unix_now() -> Result<u64, String> {
    Ok(u64::try_from(unique_nonce()? / 1_000_000_000).unwrap_or(0))
}
