//! @summary Integration tests for verified key bundle upload, prekey fetch/consumption and authenticated lookup-handle rotation (SG:ENG-19).
use std::net::Ipv4Addr;
use std::time::{SystemTime, UNIX_EPOCH};

use axum::http::{Method, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde_json::{Value, json};
use sg_crypto::identity::IdentityKeys;
use sg_crypto::prekeys::PreKeyRotation;
use sg_proto::bundle::{bundle_decode, bundle_encode};

mod common;

use common::{
    make_bundle, register_account, request, send_otp_and_read_code, test_env, unique_username,
};

#[tokio::test]
async fn upload_rejects_malformed_signature_before_storing() {
    let Some(env) = test_env().await else {
        eprintln!("keys integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = upload_signature_case(&env).await;
    assert!(result.is_ok(), "upload signature case failed: {result:?}");
}

async fn upload_signature_case(env: &common::TestEnv) -> Result<(), String> {
    let account = register_account(env, "keysig").await?;
    let original_raw = STANDARD
        .decode(&account.upload_bundle)
        .map_err(|_| "bundle must decode".to_owned())?;
    let original = bundle_decode(&original_raw).map_err(|_| "bundle must parse".to_owned())?;

    let identity = IdentityKeys::generate()
        .map_err(|error| format!("identity generation failed: {error:?}"))?;
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_secs())
        .unwrap_or(0);
    let rotation = PreKeyRotation::initialize_with_count(&identity, 6, 20, 3, now)
        .map_err(|error| format!("prekey generation failed: {error:?}"))?;
    let (fresh_text, _) =
        make_bundle(&identity, &rotation).ok_or_else(|| "fresh bundle build failed".to_owned())?;
    let fresh_raw = STANDARD
        .decode(fresh_text)
        .map_err(|_| "fresh bundle base64 failed".to_owned())?;
    let mut bad_dh =
        bundle_decode(&fresh_raw).map_err(|_| "fresh bundle parse failed".to_owned())?;
    let signature_byte = bad_dh
        .dh_signature
        .first_mut()
        .ok_or_else(|| "missing DH signature".to_owned())?;
    *signature_byte ^= 0x01;
    let bad_dh_text = STANDARD.encode(bundle_encode(&bad_dh));

    let (status, body) = request(
        env,
        Method::PUT,
        &format!("/v1/keys/{}", account.device_id),
        Some(&account.access_token),
        Ipv4Addr::new(198, 51, 100, 5),
        Some(json!({ "upload_bundle": bad_dh_text })),
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "bad DH signature body: {body}"
    );
    assert_eq!(
        body.get("error").and_then(Value::as_str),
        Some("invalid_signature")
    );

    let mut bad_spk =
        bundle_decode(&fresh_raw).map_err(|_| "fresh bundle parse failed".to_owned())?;
    let spk_byte = bad_spk
        .signed_prekey
        .signature
        .first_mut()
        .ok_or_else(|| "missing SPK signature".to_owned())?;
    *spk_byte ^= 0x01;
    let bad_spk_text = STANDARD.encode(bundle_encode(&bad_spk));
    let (spk_status, spk_body) = request(
        env,
        Method::PUT,
        &format!("/v1/keys/{}", account.device_id),
        Some(&account.access_token),
        Ipv4Addr::new(198, 51, 100, 5),
        Some(json!({ "upload_bundle": bad_spk_text })),
        None,
    )
    .await;
    assert_eq!(
        spk_status,
        StatusCode::BAD_REQUEST,
        "bad SPK body: {spk_body}"
    );
    assert_eq!(
        spk_body.get("error").and_then(Value::as_str),
        Some("invalid_signature")
    );

    // The stored bundle is still the original valid one, not the rejected upload.
    let (fetch_status, fetch_body) = request(
        env,
        Method::GET,
        &format!("/v1/keys/{}", account.username),
        Some(&account.access_token),
        Ipv4Addr::new(198, 51, 100, 5),
        None,
        None,
    )
    .await;
    assert_eq!(fetch_status, StatusCode::OK, "fetch body: {fetch_body}");
    let stored_text = fetch_body
        .pointer("/bundles/0/upload_bundle")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing stored bundle".to_owned())?;
    let stored_raw = STANDARD
        .decode(stored_text)
        .map_err(|_| "stored bundle base64 failed".to_owned())?;
    let stored = bundle_decode(&stored_raw).map_err(|_| "stored bundle parse failed".to_owned())?;
    assert_eq!(stored.dh_signature, original.dh_signature);
    assert_eq!(stored.signing_key, original.signing_key);
    assert!(sg_crypto::identity::verify_bundle(&stored).is_ok());
    Ok(())
}

#[tokio::test]
async fn fetch_keys_consumes_one_time_prekeys_and_limits_lookup_rate() {
    let Some(env) = test_env().await else {
        eprintln!("keys integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = fetch_keys_case(&env).await;
    assert!(result.is_ok(), "fetch keys case failed: {result:?}");
}

async fn fetch_keys_case(env: &common::TestEnv) -> Result<(), String> {
    let target = register_account(env, "target").await?;
    let requester = register_account(env, "asker").await?;
    assert_eq!(target.one_time_prekeys.len(), 10);

    let (count_status, count_body) = request(
        env,
        Method::GET,
        "/v1/keys/count",
        Some(&target.access_token),
        Ipv4Addr::new(203, 0, 113, 10),
        None,
        None,
    )
    .await;
    assert_eq!(count_status, StatusCode::OK, "count body: {count_body}");
    assert_eq!(
        count_body.get("one_time_prekeys").and_then(Value::as_u64),
        Some(10)
    );

    let (first_status, first_body) = request(
        env,
        Method::GET,
        &format!("/v1/keys/{}", target.username),
        Some(&requester.access_token),
        Ipv4Addr::new(203, 0, 113, 10),
        None,
        None,
    )
    .await;
    assert_eq!(first_status, StatusCode::OK, "fetch body: {first_body}");
    let first_bundle_text = first_body
        .pointer("/bundles/0/upload_bundle")
        .and_then(Value::as_str)
        .ok_or_else(|| "first bundle missing".to_owned())?;
    let first_bundle = STANDARD
        .decode(first_bundle_text)
        .ok()
        .and_then(|raw| bundle_decode(&raw).ok())
        .ok_or_else(|| "first bundle must parse".to_owned())?;
    assert!(sg_crypto::identity::verify_bundle(&first_bundle).is_ok());
    let first_opk_id = first_bundle.one_time_prekey.map(|opk| opk.id);
    assert!(first_opk_id.is_some(), "fetch must include one OPK");

    let (count_status, count_body) = request(
        env,
        Method::GET,
        "/v1/keys/count",
        Some(&target.access_token),
        Ipv4Addr::new(203, 0, 113, 10),
        None,
        None,
    )
    .await;
    assert_eq!(count_status, StatusCode::OK);
    assert_eq!(
        count_body.get("one_time_prekeys").and_then(Value::as_u64),
        Some(9)
    );

    let (second_status, second_body) = request(
        env,
        Method::GET,
        &format!("/v1/keys/{}", target.username),
        Some(&requester.access_token),
        Ipv4Addr::new(203, 0, 113, 10),
        None,
        None,
    )
    .await;
    assert_eq!(second_status, StatusCode::OK, "second body: {second_body}");
    let second_bundle_text = second_body
        .pointer("/bundles/0/upload_bundle")
        .and_then(Value::as_str)
        .ok_or_else(|| "second bundle missing".to_owned())?;
    let second_bundle = STANDARD
        .decode(second_bundle_text)
        .ok()
        .and_then(|raw| bundle_decode(&raw).ok())
        .ok_or_else(|| "second bundle must parse".to_owned())?;
    assert_ne!(
        second_bundle.one_time_prekey.map(|opk| opk.id),
        first_opk_id,
        "the next fetch must consume a different OPK"
    );

    // Two lookups used above; 28 more reach 30 per minute, then 429.
    for _ in 0..28 {
        let (status, _) = request(
            env,
            Method::GET,
            &format!("/v1/keys/{}", target.username),
            Some(&requester.access_token),
            Ipv4Addr::new(203, 0, 113, 10),
            None,
            None,
        )
        .await;
        assert_eq!(status, StatusCode::OK);
    }
    let (limited, _) = request(
        env,
        Method::GET,
        &format!("/v1/keys/{}", target.username),
        Some(&requester.access_token),
        Ipv4Addr::new(203, 0, 113, 10),
        None,
        None,
    )
    .await;
    assert_eq!(limited, StatusCode::TOO_MANY_REQUESTS);
    Ok(())
}

#[tokio::test]
async fn rotate_lookup_handle_old_handle_stops_resolving() {
    let Some(env) = test_env().await else {
        eprintln!("handle integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = rotate_handle_case(&env).await;
    assert!(result.is_ok(), "rotate handle case failed: {result:?}");
}

async fn rotate_handle_case(env: &common::TestEnv) -> Result<(), String> {
    let account = register_account(env, "handle").await?;
    let other = register_account(env, "other").await?;
    let old_handle = account.username.clone();
    let new_handle = unique_username("newhandle");

    let (unauth, _) = request(
        env,
        Method::POST,
        "/v1/accounts/lookup-handle",
        None,
        Ipv4Addr::new(198, 51, 100, 20),
        Some(json!({ "lookup_handle": new_handle })),
        None,
    )
    .await;
    assert_eq!(unauth, StatusCode::UNAUTHORIZED);

    let (reserved, _) = request(
        env,
        Method::POST,
        "/v1/accounts/lookup-handle",
        Some(&account.access_token),
        Ipv4Addr::new(198, 51, 100, 20),
        Some(json!({ "lookup_handle": "admin" })),
        None,
    )
    .await;
    assert_eq!(reserved, StatusCode::BAD_REQUEST);
    let (bad_case, _) = request(
        env,
        Method::POST,
        "/v1/accounts/lookup-handle",
        Some(&account.access_token),
        Ipv4Addr::new(198, 51, 100, 20),
        Some(json!({ "lookup_handle": "MixedCase" })),
        None,
    )
    .await;
    assert_eq!(bad_case, StatusCode::BAD_REQUEST);

    let (rotated, body) = request(
        env,
        Method::POST,
        "/v1/accounts/lookup-handle",
        Some(&account.access_token),
        Ipv4Addr::new(198, 51, 100, 20),
        Some(json!({ "lookup_handle": new_handle })),
        None,
    )
    .await;
    assert_eq!(rotated, StatusCode::OK, "rotate body: {body}");
    assert_eq!(
        body.get("lookup_handle").and_then(Value::as_str),
        Some(new_handle.as_str())
    );

    let (old_status, old_body) = request(
        env,
        Method::GET,
        &format!("/v1/keys/{old_handle}"),
        Some(&other.access_token),
        Ipv4Addr::new(198, 51, 100, 20),
        None,
        None,
    )
    .await;
    assert_eq!(old_status, StatusCode::NOT_FOUND, "old body: {old_body}");
    assert_eq!(
        old_body.get("error").and_then(Value::as_str),
        Some("not_found")
    );

    let (new_status, new_body) = request(
        env,
        Method::GET,
        &format!("/v1/keys/{new_handle}"),
        Some(&other.access_token),
        Ipv4Addr::new(198, 51, 100, 20),
        None,
        None,
    )
    .await;
    assert_eq!(new_status, StatusCode::OK, "new body: {new_body}");
    assert_eq!(
        new_body
            .get("bundles")
            .and_then(Value::as_array)
            .map(Vec::len),
        Some(1)
    );
    Ok(())
}

#[tokio::test]
async fn recovery_key_registers_and_signs_in() {
    let Some(env) = test_env().await else {
        eprintln!("recovery key test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = recovery_key_case(&env).await;
    assert!(result.is_ok(), "recovery key case failed: {result:?}");
}

async fn recovery_key_case(env: &common::TestEnv) -> Result<(), String> {
    // SG:ACC-13 — recovery-key sign-in instead of a code.
    let account = register_account(env, "recovery").await?;
    let ip = Ipv4Addr::new(198, 51, 100, 31);

    let (unauth, _) = request(
        env,
        Method::PUT,
        "/v1/accounts/recovery-key",
        None,
        ip,
        Some(json!({ "verifier": "verifier-1" })),
        None,
    )
    .await;
    assert_eq!(unauth, StatusCode::UNAUTHORIZED);

    let (weak, weak_body) = request(
        env,
        Method::PUT,
        "/v1/accounts/recovery-key",
        Some(&account.access_token),
        ip,
        Some(json!({ "verifier": "x" })),
        None,
    )
    .await;
    assert_eq!(weak, StatusCode::BAD_REQUEST, "weak body: {weak_body}");

    let (set_status, set_body) = request(
        env,
        Method::PUT,
        "/v1/accounts/recovery-key",
        Some(&account.access_token),
        ip,
        Some(json!({ "verifier": "a".repeat(64) })),
        None,
    )
    .await;
    assert_eq!(set_status, StatusCode::NO_CONTENT, "set body: {set_body}");

    let (no_key, no_key_body) = request(
        env,
        Method::POST,
        "/v1/auth/recovery",
        None,
        ip,
        Some(json!({ "identifier": account.identifier, "verifier": "b".repeat(64) })),
        None,
    )
    .await;
    assert_eq!(
        no_key,
        StatusCode::UNAUTHORIZED,
        "no key body: {no_key_body}"
    );

    let (missing, _) = request(
        env,
        Method::POST,
        "/v1/auth/recovery",
        None,
        ip,
        Some(json!({ "identifier": account.identifier })),
        None,
    )
    .await;
    // Axum maps a missing JSON field to 422 Unprocessable Entity.
    assert_eq!(missing, StatusCode::UNPROCESSABLE_ENTITY);

    let (unknown, _) = request(
        env,
        Method::POST,
        "/v1/auth/recovery",
        None,
        ip,
        Some(json!({ "identifier": "missing@example.com", "verifier": "a".repeat(64) })),
        None,
    )
    .await;
    assert_eq!(unknown, StatusCode::UNAUTHORIZED);

    let (ok, ok_body) = request(
        env,
        Method::POST,
        "/v1/auth/recovery",
        None,
        ip,
        Some(json!({ "identifier": account.identifier, "verifier": "a".repeat(64) })),
        None,
    )
    .await;
    assert_eq!(ok, StatusCode::OK, "ok body: {ok_body}");
    assert!(
        ok_body
            .get("registration_token")
            .and_then(Value::as_str)
            .is_some_and(|token| token.starts_with("rt_")),
        "ok body: {ok_body}"
    );
    assert!(ok_body.get("expires_in").and_then(Value::as_i64).is_some());
    Ok(())
}

#[tokio::test]
async fn registration_lock_blocks_verification_without_secret() {
    let Some(env) = test_env().await else {
        eprintln!("registration lock test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = registration_lock_case(&env).await;
    assert!(result.is_ok(), "registration lock case failed: {result:?}");
}

async fn registration_lock_case(env: &common::TestEnv) -> Result<(), String> {
    let account = register_account(env, "reglock").await?;
    let ip = Ipv4Addr::new(198, 51, 100, 30);
    let (initial_status, initial_body) = request(
        env,
        Method::GET,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        initial_status,
        StatusCode::OK,
        "status body: {initial_body}"
    );
    assert_eq!(
        initial_body.get("enabled").and_then(Value::as_bool),
        Some(false)
    );

    let (set_status, _) = request(
        env,
        Method::PUT,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "secret": "12345678" })),
        None,
    )
    .await;
    assert_eq!(set_status, StatusCode::NO_CONTENT);
    let (enabled_status, enabled_body) = request(
        env,
        Method::GET,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        enabled_status,
        StatusCode::OK,
        "enabled body: {enabled_body}"
    );
    assert_eq!(
        enabled_body.get("enabled").and_then(Value::as_bool),
        Some(true)
    );

    // Changing an existing lock requires the current PIN.
    let (change_missing, missing_body) = request(
        env,
        Method::PUT,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "secret": "87654321" })),
        None,
    )
    .await;
    assert_eq!(change_missing, StatusCode::BAD_REQUEST);
    assert_eq!(
        missing_body.get("error").and_then(Value::as_str),
        Some("registration_lock_current_required")
    );
    let (change_wrong, wrong_body) = request(
        env,
        Method::PUT,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "secret": "87654321", "current_secret": "00000000" })),
        None,
    )
    .await;
    assert_eq!(change_wrong, StatusCode::BAD_REQUEST);
    assert_eq!(
        wrong_body.get("error").and_then(Value::as_str),
        Some("invalid_registration_lock_current")
    );
    let (change_ok, _) = request(
        env,
        Method::PUT,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "secret": "87654321", "current_secret": "12345678" })),
        None,
    )
    .await;
    assert_eq!(change_ok, StatusCode::NO_CONTENT);

    // The old PIN no longer verifies; the new PIN does.
    let code = send_otp_and_read_code(env, &account.identifier).await?;
    let (old_secret, _) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        ip,
        Some(json!({
            "identifier": account.identifier,
            "code": code,
            "registration_lock_secret": "12345678",
        })),
        None,
    )
    .await;
    assert_eq!(old_secret, StatusCode::UNAUTHORIZED);
    let (no_secret, _) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        Ipv4Addr::new(198, 51, 100, 30),
        Some(json!({ "identifier": account.identifier, "code": code })),
        None,
    )
    .await;
    assert_eq!(no_secret, StatusCode::UNAUTHORIZED);
    let (right_secret, body) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        ip,
        Some(json!({
            "identifier": account.identifier,
            "code": code,
            "registration_lock_secret": "87654321",
        })),
        None,
    )
    .await;
    assert_eq!(right_secret, StatusCode::OK, "locked verify body: {body}");

    // Removing an existing lock requires the current PIN.
    let (clear_missing, clear_missing_body) = request(
        env,
        Method::DELETE,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({})),
        None,
    )
    .await;
    assert_eq!(clear_missing, StatusCode::BAD_REQUEST);
    assert_eq!(
        clear_missing_body.get("error").and_then(Value::as_str),
        Some("registration_lock_current_required")
    );
    let (clear_wrong, clear_wrong_body) = request(
        env,
        Method::DELETE,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "current_secret": "12345678" })),
        None,
    )
    .await;
    assert_eq!(clear_wrong, StatusCode::BAD_REQUEST);
    assert_eq!(
        clear_wrong_body.get("error").and_then(Value::as_str),
        Some("invalid_registration_lock_current")
    );
    let (clear_status, _) = request(
        env,
        Method::DELETE,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "current_secret": "87654321" })),
        None,
    )
    .await;
    assert_eq!(clear_status, StatusCode::NO_CONTENT);
    let (after_status, after_body) = request(
        env,
        Method::GET,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(after_status, StatusCode::OK, "after body: {after_body}");
    assert_eq!(
        after_body.get("enabled").and_then(Value::as_bool),
        Some(false)
    );
    Ok(())
}
