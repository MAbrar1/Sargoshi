//! @summary Device lifecycle integration tests: signed approvals with a controllable clock, 24-hour fallback alerts, contact links, burner usernames with one-time extend, remote wipe flags and read latency (SG:ENG-24, SG:PER-02).
mod common;

use std::net::Ipv4Addr;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::{Instant, SystemTime, UNIX_EPOCH};

use axum::Router;
use axum::http::{Method, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde_json::{Value, json};

use sg_crypto::asymmetric::{Ed25519SigningKey, X25519SecretKey};
use sg_crypto::identity::IdentityKeys;
use sg_crypto::prekeys::PreKeyRotation;
use sg_gateway::lifecycle::{FALLBACK_EMAIL_BODY, FALLBACK_EMAIL_SUBJECT};
use sg_gateway::{
    GatewayClock, build_router, run_approval_fallback_job, verify_wipe_command,
    wipe_command_message,
};
use sg_proto::bundle::bundle_decode;

use common::{
    Registered, TestEnv, make_bundle, register_account, request_on, send_otp_and_read_code,
    unique_ip, unique_username,
};

struct ManualClock {
    now: AtomicU64,
}

impl ManualClock {
    fn new(now: u64) -> Self {
        Self {
            now: AtomicU64::new(now),
        }
    }

    fn advance(&self, seconds: u64) {
        self.now.fetch_add(seconds, Ordering::SeqCst);
    }
}

impl GatewayClock for ManualClock {
    fn now_unix(&self) -> u64 {
        self.now.load(Ordering::SeqCst)
    }
}

struct LinkedDevice {
    device_id: String,
    access_token: String,
}

fn real_now() -> u64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|duration| duration.as_secs())
        .unwrap_or(0)
}

fn text_field(value: &Value, field: &str) -> Result<String, String> {
    value
        .get(field)
        .and_then(Value::as_str)
        .map(str::to_owned)
        .ok_or_else(|| format!("missing {field} in {value}"))
}

fn int_field(value: &Value, field: &str) -> Result<i64, String> {
    value
        .get(field)
        .and_then(Value::as_i64)
        .ok_or_else(|| format!("missing {field} in {value}"))
}

fn new_device() -> Result<(Value, [u8; 32]), String> {
    let mut signing_seed = [0_u8; 32];
    let mut dh_seed = [0_u8; 32];
    getrandom::fill(&mut signing_seed).map_err(|error| error.to_string())?;
    getrandom::fill(&mut dh_seed).map_err(|error| error.to_string())?;
    let identity = IdentityKeys::from_keys(
        Ed25519SigningKey::from_bytes(signing_seed),
        X25519SecretKey::from_bytes(dh_seed),
    )
    .map_err(|error| format!("{error:?}"))?;
    let rotation = PreKeyRotation::initialize_with_count(&identity, 5, 1, 10, real_now())
        .map_err(|error| format!("{error:?}"))?;
    let (upload_bundle, one_time_prekeys) =
        make_bundle(&identity, &rotation).ok_or_else(|| "bundle build failed".to_owned())?;
    Ok((
        json!({
            "name": "Linked Phone",
            "upload_bundle": upload_bundle,
            "one_time_prekeys": one_time_prekeys,
        }),
        signing_seed,
    ))
}

async fn verify_registration(
    env: &TestEnv,
    router: &Router,
    identifier: &str,
    ip: Ipv4Addr,
) -> Result<String, String> {
    let code = send_otp_and_read_code(env, identifier).await?;
    let (status, body) = request_on(
        router,
        Method::POST,
        "/v1/auth/verify",
        None,
        ip,
        Some(json!({
            "identifier": identifier,
            "code": code,
            "device_name": "Linked Phone",
        })),
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("verify returned {status}: {body}"));
    }
    text_field(&body, "registration_token")
}

fn new_uuid() -> Result<String, String> {
    let mut bytes = [0_u8; 16];
    getrandom::fill(&mut bytes).map_err(|error| error.to_string())?;
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    let hex: String = bytes.iter().map(|byte| format!("{byte:02x}")).collect();
    Ok(format!(
        "{}-{}-{}-{}-{}",
        &hex[0..8],
        &hex[8..12],
        &hex[12..16],
        &hex[16..20],
        &hex[20..32]
    ))
}

fn sign_wipe(
    seed: &[u8; 32],
    wipe_id: &str,
    device_id: &str,
    requested_by: &str,
) -> Result<String, String> {
    let key = Ed25519SigningKey::from_slice(seed).map_err(|error| format!("{error:?}"))?;
    let message = wipe_command_message(wipe_id, device_id, requested_by);
    let signature = key.sign(&message).map_err(|error| format!("{error:?}"))?;
    Ok(STANDARD.encode(signature.as_bytes()))
}

fn sign_decision(seed: &[u8; 32], approval_id: &str, decision: &str) -> Result<String, String> {
    let key = Ed25519SigningKey::from_slice(seed).map_err(|error| format!("{error:?}"))?;
    let mut message = Vec::new();
    message.extend_from_slice(b"Sargoshi/DeviceApproval/v1");
    message.extend_from_slice(approval_id.as_bytes());
    message.push(b':');
    message.extend_from_slice(decision.as_bytes());
    let signature = key.sign(&message).map_err(|error| format!("{error:?}"))?;
    Ok(STANDARD.encode(signature.as_bytes()))
}

async fn start_link_request(
    env: &TestEnv,
    router: &Router,
    identifier: &str,
    verify_ip: Ipv4Addr,
    link_ip: Ipv4Addr,
    idempotency_key: &str,
) -> Result<(String, String, Value), String> {
    let registration_token = verify_registration(env, router, identifier, verify_ip).await?;
    let (device, _seed) = new_device()?;
    let (status, body) = request_on(
        router,
        Method::POST,
        "/v1/devices/link-requests",
        None,
        link_ip,
        Some(json!({
            "registration_token": registration_token,
            "device": device,
        })),
        Some(idempotency_key),
    )
    .await;
    if status != StatusCode::CREATED {
        return Err(format!("link request returned {status}: {body}"));
    }
    Ok((
        text_field(&body, "approval_id")?,
        text_field(&body, "poll_token")?,
        body,
    ))
}

async fn decide(
    router: &Router,
    account: &Registered,
    approval_id: &str,
    decision: &str,
    ip: Ipv4Addr,
) -> Result<(StatusCode, Value), String> {
    let signature = sign_decision(&account.signing_seed, approval_id, decision)?;
    Ok(request_on(
        router,
        Method::POST,
        &format!("/v1/devices/approvals/{approval_id}/decision"),
        Some(&account.access_token),
        ip,
        Some(json!({ "decision": decision, "signature": signature })),
        None,
    )
    .await)
}

async fn poll(
    router: &Router,
    approval_id: &str,
    poll_token: &str,
    ip: Ipv4Addr,
) -> Result<(StatusCode, Value), String> {
    Ok(request_on(
        router,
        Method::POST,
        &format!("/v1/devices/link-requests/{approval_id}/poll"),
        None,
        ip,
        Some(json!({ "poll_token": poll_token })),
        None,
    )
    .await)
}

async fn link_device(
    env: &TestEnv,
    router: &Router,
    account: &Registered,
    prefix: &str,
) -> Result<LinkedDevice, String> {
    let verify_ip = unique_ip(&format!("{prefix}-verify"));
    let link_ip = Ipv4Addr::new(
        verify_ip.octets()[0],
        verify_ip.octets()[1],
        verify_ip.octets()[2],
        verify_ip.octets()[3].saturating_add(1),
    );
    let key = format!("{prefix}-link-0001");
    let (approval_id, poll_token, _) =
        start_link_request(env, router, &account.identifier, verify_ip, link_ip, &key).await?;
    let (status, body) = decide(
        router,
        account,
        &approval_id,
        "approve",
        unique_ip(&format!("{prefix}-approve")),
    )
    .await?;
    if status != StatusCode::OK {
        return Err(format!("approve returned {status}: {body}"));
    }
    let (status, body) = poll(router, &approval_id, &poll_token, link_ip).await?;
    if status != StatusCode::OK {
        return Err(format!("poll returned {status}: {body}"));
    }
    Ok(LinkedDevice {
        device_id: text_field(&body, "device_id")?,
        access_token: text_field(&body, "access_token")?,
    })
}

#[tokio::test]
async fn approval_clock_controls_signed_decisions_and_fallback() {
    let Some(env) = common::test_env().await else {
        eprintln!("lifecycle approval test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = approval_clock_case(&env).await;
    assert!(result.is_ok(), "approval clock case failed: {result:?}");
}

async fn approval_clock_case(env: &TestEnv) -> Result<(), String> {
    let base = real_now();
    let clock = Arc::new(ManualClock::new(base));
    let state = env.state.clone().with_clock(clock.clone());
    let router = build_router(state.clone());
    let account = register_account(env, "linkown").await?;

    // Request 1: signed approve with signals that never block the decision.
    let verify_ip = Ipv4Addr::new(10, 20, 30, 1);
    let req1_ip = Ipv4Addr::new(10, 20, 30, 2);
    let reg_one = verify_registration(env, &router, &account.identifier, verify_ip).await?;
    let (device_one, _) = new_device()?;
    let request_one_body = json!({
        "registration_token": reg_one,
        "device": device_one,
    });
    let (status, body_one) = request_on(
        &router,
        Method::POST,
        "/v1/devices/link-requests",
        None,
        req1_ip,
        Some(request_one_body.clone()),
        Some("link-req-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "link request one: {body_one}");
    let approval_one = text_field(&body_one, "approval_id")?;
    let poll_one = text_field(&body_one, "poll_token")?;
    assert_eq!(text_field(&body_one, "status")?, "pending");
    assert_eq!(int_field(&body_one, "expires_at")?, (base + 86_400) as i64);
    let signals = body_one
        .get("signals")
        .and_then(Value::as_array)
        .cloned()
        .unwrap_or_default();
    let signal_text: Vec<String> = signals
        .iter()
        .filter_map(Value::as_str)
        .map(str::to_owned)
        .collect();
    assert!(
        signal_text.contains(&"recent_code_request".to_owned()),
        "a code request right before linking must be flagged: {body_one}"
    );
    assert!(
        !signal_text.contains(&"unfamiliar_context".to_owned()),
        "same /24 network must not flag unfamiliar context: {body_one}"
    );
    let match_code = text_field(&body_one, "match_code")?;
    assert_eq!(match_code.chars().count(), 4, "match code is four emoji");

    // Idempotent replay returns the same approval and poll token.
    let (status, replay) = request_on(
        &router,
        Method::POST,
        "/v1/devices/link-requests",
        None,
        req1_ip,
        Some(request_one_body.clone()),
        Some("link-req-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "replay failed: {replay}");
    assert_eq!(text_field(&replay, "approval_id")?, approval_one);
    assert_eq!(text_field(&replay, "poll_token")?, poll_one);
    let mut changed_body = request_one_body;
    if let Some(device) = changed_body
        .get_mut("device")
        .and_then(Value::as_object_mut)
    {
        device.insert("name".to_owned(), json!("Different Phone"));
    }
    let (status, reused) = request_on(
        &router,
        Method::POST,
        "/v1/devices/link-requests",
        None,
        req1_ip,
        Some(changed_body),
        Some("link-req-0001"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "changed body must conflict: {reused}"
    );
    assert_eq!(text_field(&reused, "error")?, "idempotency_key_reused");
    let (status, pending) = poll(&router, &approval_one, &poll_one, req1_ip).await?;
    assert_eq!(status, StatusCode::OK, "pending poll failed: {pending}");
    assert_eq!(text_field(&pending, "status")?, "pending");
    assert_eq!(pending.get("fallback_available"), Some(&json!(false)));

    let (status, listed) = request_on(
        &router,
        Method::GET,
        "/v1/devices/approvals",
        Some(&account.access_token),
        unique_ip("link-list"),
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pending list failed: {listed}");
    assert!(
        listed
            .get("approvals")
            .and_then(Value::as_array)
            .is_some_and(|items| items.iter().any(|item| {
                item.get("approval_id").and_then(Value::as_str) == Some(approval_one.as_str())
                    && item
                        .get("signals")
                        .and_then(Value::as_array)
                        .is_some_and(|signals| !signals.is_empty())
            })),
        "pending list must show approval and signals: {listed}"
    );

    // Invalid signature is rejected; valid approve then same decision is idempotent.
    let bad_signature = sign_decision(&[9_u8; 32], &approval_one, "approve")?;
    let (status, bad) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/approvals/{approval_one}/decision"),
        Some(&account.access_token),
        unique_ip("link-badsig"),
        Some(json!({ "decision": "approve", "signature": bad_signature })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST, "bad signature: {bad}");
    assert_eq!(text_field(&bad, "error")?, "invalid_signature");

    let (status, approved) = decide(
        &router,
        &account,
        &approval_one,
        "approve",
        unique_ip("link-approve"),
    )
    .await?;
    assert_eq!(status, StatusCode::OK, "approve failed: {approved}");
    assert_eq!(text_field(&approved, "status")?, "approved");
    let (status, again) = decide(
        &router,
        &account,
        &approval_one,
        "approve",
        unique_ip("link-approve-again"),
    )
    .await?;
    assert_eq!(status, StatusCode::OK, "idempotent approve failed: {again}");
    let (status, conflict) = decide(
        &router,
        &account,
        &approval_one,
        "deny",
        unique_ip("link-conflict"),
    )
    .await?;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "opposite decision: {conflict}"
    );
    let (status, tokens) = poll(&router, &approval_one, &poll_one, req1_ip).await?;
    assert_eq!(status, StatusCode::OK, "approved poll failed: {tokens}");
    assert_eq!(text_field(&tokens, "status")?, "approved");
    let first_access = text_field(&tokens, "access_token")?;
    let (status, tokens_again) = poll(&router, &approval_one, &poll_one, req1_ip).await?;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(
        text_field(&tokens_again, "access_token")?,
        first_access,
        "poll must return the same deterministic tokens"
    );
    let (status, count) = request_on(
        &router,
        Method::GET,
        "/v1/keys/count",
        Some(&first_access),
        req1_ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "new device token must work: {count}"
    );

    // Request 2: signed deny, denied poll, and idempotent deny.
    let (approval_two, poll_two, _) = start_link_request(
        env,
        &router,
        &account.identifier,
        Ipv4Addr::new(10, 20, 31, 1),
        Ipv4Addr::new(10, 20, 31, 2),
        "link-req-0002",
    )
    .await?;
    let (status, denied) = decide(
        &router,
        &account,
        &approval_two,
        "deny",
        unique_ip("link-deny"),
    )
    .await?;
    assert_eq!(status, StatusCode::OK, "deny failed: {denied}");
    assert_eq!(text_field(&denied, "status")?, "denied");
    let (status, denied_again) = decide(
        &router,
        &account,
        &approval_two,
        "deny",
        unique_ip("link-deny-again"),
    )
    .await?;
    assert_eq!(status, StatusCode::OK, "idempotent deny: {denied_again}");
    let (status, denied_poll) = poll(
        &router,
        &approval_two,
        &poll_two,
        Ipv4Addr::new(10, 20, 31, 2),
    )
    .await?;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(text_field(&denied_poll, "status")?, "denied");

    // Request 3 is created at base+23h and crosses the 24-hour mark at base+47h.
    clock.advance(23 * 3_600);
    let verify_ip = Ipv4Addr::new(10, 20, 32, 1);
    let link_ip = Ipv4Addr::new(10, 20, 32, 2);
    let (approval_three, poll_three, body_three) = start_link_request(
        env,
        &router,
        &account.identifier,
        verify_ip,
        link_ip,
        "link-req-0003",
    )
    .await?;
    let expires_three = int_field(&body_three, "expires_at")?;
    assert_eq!(expires_three, (base + 23 * 3_600 + 86_400) as i64);
    let early_fallback = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/link-requests/{approval_three}/fallback"),
        None,
        link_ip,
        Some(json!({ "registration_token": "not-used-before-expiry" })),
        None,
    )
    .await;
    assert_eq!(
        early_fallback.0,
        StatusCode::CONFLICT,
        "fallback before 24h must fail: {}",
        early_fallback.1
    );
    assert_eq!(
        text_field(&early_fallback.1, "error")?,
        "approval_not_expired"
    );
    let (status, listed_three) = request_on(
        &router,
        Method::GET,
        "/v1/devices/approvals",
        Some(&account.access_token),
        unique_ip("link-list-three"),
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert!(
        listed_three
            .get("approvals")
            .and_then(Value::as_array)
            .is_some_and(|items| items
                .iter()
                .any(|item| item.get("approval_id").and_then(Value::as_str)
                    == Some(approval_three.as_str()))),
        "pending list at +23h must include request 3: {listed_three}"
    );

    clock.advance(24 * 3_600 + 1);
    let (status, expired_decision) = decide(
        &router,
        &account,
        &approval_three,
        "approve",
        unique_ip("link-expired"),
    )
    .await?;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "signed approval after 24h must be rejected: {expired_decision}"
    );
    assert_eq!(text_field(&expired_decision, "error")?, "approval_expired");
    let report = run_approval_fallback_job(&state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(
        report.requests_alerted >= 1,
        "expired request must alert: {report:?}"
    );
    assert!(
        report.devices_alerted >= 2,
        "all existing approved devices must get alerts: {report:?}"
    );
    assert!(
        report.emails_sent >= 1,
        "the verified email must get the 24-hour alert: {report:?}"
    );
    let email_text =
        common::wait_for_email(env, &account.identifier, FALLBACK_EMAIL_SUBJECT).await?;
    assert_eq!(email_text.trim(), FALLBACK_EMAIL_BODY.trim());
    assert!(
        !email_text.contains(&account.username) && !email_text.contains("Test User"),
        "fallback email must stay content-free: {email_text}"
    );
    let alert_email: Option<String> =
        sqlx::query_scalar("SELECT alert_email FROM accounts WHERE id = $1::uuid")
            .bind(&account.account_id)
            .fetch_one(state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(
        alert_email.as_deref(),
        Some(account.identifier.as_str()),
        "only the verified email address is stored for the fallback alert"
    );
    let token_email: Option<String> = sqlx::query_scalar(
        "SELECT alert_email FROM registration_tokens WHERE identifier_hmac = \
         (SELECT identifier_hmac FROM account_identifiers WHERE account_id = $1::uuid)",
    )
    .bind(&account.account_id)
    .fetch_one(state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    assert!(
        token_email.is_none(),
        "registration token must not keep the email after account creation"
    );
    let alerted_at: Option<i64> = sqlx::query_scalar(
        "SELECT EXTRACT(EPOCH FROM fallback_alerted_at)::bigint \
         FROM device_link_requests WHERE id = $1::uuid",
    )
    .bind(&approval_three)
    .fetch_one(state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    assert!(alerted_at.is_some(), "job must record the alert time");
    let second_report = run_approval_fallback_job(&state)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert_eq!(
        second_report.requests_alerted, 0,
        "fallback alerts must not repeat"
    );
    assert_eq!(
        second_report.emails_sent, 0,
        "fallback email alerts must not repeat"
    );

    // Second verification after the 24-hour expiry completes the request.
    let second_token = verify_registration(
        env,
        &router,
        &account.identifier,
        Ipv4Addr::new(10, 20, 32, 3),
    )
    .await?;
    let (status, fallback) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/link-requests/{approval_three}/fallback"),
        None,
        link_ip,
        Some(json!({ "registration_token": second_token })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "fallback failed: {fallback}");
    assert_eq!(text_field(&fallback, "status")?, "approved");
    let (status, fallback_tokens) = poll(&router, &approval_three, &poll_three, link_ip).await?;
    assert_eq!(
        status,
        StatusCode::OK,
        "fallback poll failed: {fallback_tokens}"
    );
    assert_eq!(text_field(&fallback_tokens, "status")?, "approved");
    Ok(())
}

#[tokio::test]
async fn contact_links_burners_and_remote_wipe_work_end_to_end() {
    let Some(env) = common::test_env().await else {
        eprintln!("lifecycle feature test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = lifecycle_features_case(&env).await;
    assert!(result.is_ok(), "lifecycle features case failed: {result:?}");
}

async fn lifecycle_features_case(env: &TestEnv) -> Result<(), String> {
    let base = real_now();
    let clock = Arc::new(ManualClock::new(base));
    let state = env.state.clone().with_clock(clock.clone());
    let router = build_router(state.clone());
    let account = register_account(env, "lifeacct").await?;
    let ip = unique_ip("life");
    let other_ip = unique_ip("life-other");

    // Contact links rotate, revoke old tokens and resolve active ones.
    let rotate_body = json!({ "schedule": "weekly" });
    let (status, link_one) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        Some(rotate_body.clone()),
        Some("contact-link-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "contact rotate: {link_one}");
    let token_one = text_field(&link_one, "token")?;
    assert!(token_one.starts_with("cl_"));
    assert_eq!(int_field(&link_one, "generation")?, 1);
    assert_eq!(text_field(&link_one, "schedule")?, "weekly");
    assert_eq!(
        int_field(&link_one, "expires_at")?,
        (base + 7 * 86_400) as i64
    );
    let (status, replay) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        Some(rotate_body),
        Some("contact-link-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    assert_eq!(text_field(&replay, "token")?, token_one);
    let (status, current) = request_on(
        &router,
        Method::GET,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "contact get: {current}");
    assert_eq!(current.get("active"), Some(&json!(true)));
    assert_eq!(text_field(&current, "token")?, token_one);
    let (status, resolved) = request_on(
        &router,
        Method::GET,
        &format!("/v1/contacts/{token_one}"),
        None,
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "contact resolve: {resolved}");
    assert_eq!(text_field(&resolved, "username")?, account.username);

    let (status, link_two) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        Some(json!({ "schedule": "monthly" })),
        Some("contact-link-0002"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "second rotate: {link_two}");
    let token_two = text_field(&link_two, "token")?;
    assert_ne!(token_two, token_one, "rotation must change the token");
    assert_eq!(int_field(&link_two, "generation")?, 2);
    let (status, old_lookup) = request_on(
        &router,
        Method::GET,
        &format!("/v1/contacts/{token_one}"),
        None,
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::NOT_FOUND,
        "old token must stop resolving: {old_lookup}"
    );
    let (status, _) = request_on(
        &router,
        Method::GET,
        &format!("/v1/contacts/{token_two}"),
        None,
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "new token must resolve");
    let (status, _) = request_on(
        &router,
        Method::DELETE,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _) = request_on(
        &router,
        Method::DELETE,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT, "revoke must be idempotent");
    let (status, revoked_lookup) = request_on(
        &router,
        Method::GET,
        &format!("/v1/contacts/{token_two}"),
        None,
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::NOT_FOUND,
        "revoked token: {revoked_lookup}"
    );
    let (status, current) = request_on(
        &router,
        Method::GET,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(current.get("active"), Some(&json!(false)));
    let (status, bad_schedule) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/contact-link",
        Some(&account.access_token),
        ip,
        Some(json!({ "schedule": "daily" })),
        Some("contact-link-0003"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "bad schedule: {bad_schedule}"
    );

    // Burner usernames create, replay, resolve, revoke and reject conflicts.
    let burner = unique_username("burn");
    let burner_body = json!({ "username": burner, "ttl_seconds": 3_600 });
    let (status, created) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/burners",
        Some(&account.access_token),
        ip,
        Some(burner_body.clone()),
        Some("burner-create-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED, "burner create: {created}");
    assert_eq!(text_field(&created, "username")?, burner);
    assert_eq!(int_field(&created, "expires_at")?, (base + 3_600) as i64);
    let (status, replay) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/burners",
        Some(&account.access_token),
        ip,
        Some(burner_body.clone()),
        Some("burner-create-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::CREATED);
    assert_eq!(text_field(&replay, "id")?, text_field(&created, "id")?);
    let (status, duplicate) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/burners",
        Some(&account.access_token),
        ip,
        Some(burner_body),
        Some("burner-create-0002"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "duplicate burner: {duplicate}"
    );
    assert_eq!(text_field(&duplicate, "error")?, "username_taken");
    let (status, list) = request_on(
        &router,
        Method::GET,
        "/v1/accounts/burners",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "burner list: {list}");
    assert!(
        list.get("burners")
            .and_then(Value::as_array)
            .is_some_and(|items| items.iter().any(|item| {
                item.get("username").and_then(Value::as_str) == Some(burner.as_str())
                    && item.get("active") == Some(&json!(true))
            })),
        "burner list must show active username: {list}"
    );
    let (status, extended) = request_on(
        &router,
        Method::POST,
        &format!("/v1/accounts/burners/{burner}/extend"),
        Some(&account.access_token),
        ip,
        Some(json!({})),
        Some("burner-extend-0001"),
    )
    .await;
    assert_eq!(status, StatusCode::OK, "burner extend: {extended}");
    assert_eq!(
        int_field(&extended, "expires_at")?,
        (base + 7_200) as i64,
        "extend must add the original lifetime once"
    );
    assert_eq!(extended.get("extended"), Some(&json!(true)));
    let (status, again) = request_on(
        &router,
        Method::POST,
        &format!("/v1/accounts/burners/{burner}/extend"),
        Some(&account.access_token),
        ip,
        Some(json!({})),
        Some("burner-extend-0002"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "second extend must fail: {again}"
    );
    assert_eq!(text_field(&again, "error")?, "already_extended");
    let (status, keys) = request_on(
        &router,
        Method::GET,
        &format!("/v1/keys/{burner}"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::OK,
        "active burner must resolve for keys: {keys}"
    );
    let (status, _) = request_on(
        &router,
        Method::DELETE,
        &format!("/v1/accounts/burners/{burner}"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NO_CONTENT);
    let (status, _) = request_on(
        &router,
        Method::DELETE,
        &format!("/v1/accounts/burners/{burner}"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::NO_CONTENT,
        "burner revoke must be idempotent"
    );
    let (status, revoked_extend) = request_on(
        &router,
        Method::POST,
        &format!("/v1/accounts/burners/{burner}/extend"),
        Some(&account.access_token),
        ip,
        Some(json!({})),
        Some("burner-extend-0003"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "revoked burner cannot extend: {revoked_extend}"
    );
    assert_eq!(text_field(&revoked_extend, "error")?, "burner_revoked");
    let (status, gone) = request_on(
        &router,
        Method::GET,
        &format!("/v1/keys/{burner}"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::NOT_FOUND,
        "revoked burner must not resolve: {gone}"
    );
    let (status, _) = request_on(
        &router,
        Method::DELETE,
        "/v1/accounts/burners/unknown_burner",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    let (status, conflict) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/burners",
        Some(&account.access_token),
        ip,
        Some(json!({ "username": account.username, "ttl_seconds": 3_600 })),
        Some("burner-create-0003"),
    )
    .await;
    assert_eq!(
        status,
        StatusCode::CONFLICT,
        "burner/account collision: {conflict}"
    );

    // Remote wipe: owner device queues a signed flag, undo cancels it, expiry blocks undo, ack revokes.
    let target = link_device(env, &router, &account, "life-target").await?;
    let (status, personal) = request_on(
        &router,
        Method::GET,
        "/v1/devices/me/wipe",
        Some(&target.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "initial wipe flag: {personal}");
    assert_eq!(personal.get("pending"), Some(&json!(false)));
    let wipe_id = new_uuid()?;
    let expected_signature = sign_wipe(
        &account.signing_seed,
        &wipe_id,
        &target.device_id,
        &account.device_id,
    )?;
    let valid_wipe_body = json!({
        "confirm": true,
        "wipe_id": wipe_id,
        "signature": expected_signature,
    });
    let (status, unconfirmed) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/{}/wipe", target.device_id),
        Some(&account.access_token),
        ip,
        Some(json!({
            "confirm": false,
            "wipe_id": wipe_id,
            "signature": expected_signature,
        })),
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "unconfirmed wipe: {unconfirmed}"
    );
    assert_eq!(text_field(&unconfirmed, "error")?, "confirmation_required");
    let forged_wipe_id = new_uuid()?;
    let wrong_signature = sign_wipe(
        &[9_u8; 32],
        &forged_wipe_id,
        &target.device_id,
        &account.device_id,
    )?;
    let (status, forged) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/{}/wipe", target.device_id),
        Some(&account.access_token),
        ip,
        Some(json!({
            "confirm": true,
            "wipe_id": forged_wipe_id,
            "signature": wrong_signature,
        })),
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::BAD_REQUEST,
        "mismatched wipe signature must fail: {forged}"
    );
    assert_eq!(text_field(&forged, "error")?, "invalid_signature");
    let (status, wipe_one) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/{}/wipe", target.device_id),
        Some(&account.access_token),
        ip,
        Some(valid_wipe_body.clone()),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED, "wipe request: {wipe_one}");
    assert_eq!(text_field(&wipe_one, "wipe_id")?, wipe_id);
    let undo_until = int_field(&wipe_one, "undo_until")?;
    assert_eq!(undo_until, (base + 600) as i64);
    assert_eq!(text_field(&wipe_one, "requested_by")?, account.device_id);
    assert_eq!(text_field(&wipe_one, "signature")?, expected_signature);
    let (status, wipe_again) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/{}/wipe", target.device_id),
        Some(&account.access_token),
        ip,
        Some(valid_wipe_body),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED);
    assert_eq!(text_field(&wipe_again, "wipe_id")?, wipe_id);
    assert_eq!(wipe_again.get("already_pending"), Some(&json!(true)));
    let (status, flag) = request_on(
        &router,
        Method::GET,
        "/v1/devices/me/wipe",
        Some(&target.access_token),
        unique_ip("life-target"),
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "pending wipe flag: {flag}");
    assert_eq!(flag.get("pending"), Some(&json!(true)));
    assert_eq!(
        flag.get("wipe")
            .and_then(|wipe| wipe.get("requested_by"))
            .and_then(Value::as_str),
        Some(account.device_id.as_str())
    );
    assert_eq!(
        flag.get("wipe")
            .and_then(|wipe| wipe.get("signature"))
            .and_then(Value::as_str),
        Some(expected_signature.as_str())
    );
    // Target-side verification: fetch the requesting device bundle with the
    // target's own token and verify the command with the Ed25519 key it holds.
    let (status, keys) = request_on(
        &router,
        Method::GET,
        &format!("/v1/keys/{}", account.username),
        Some(&target.access_token),
        unique_ip("life-target-keys"),
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "target key fetch: {keys}");
    let bundle_text = keys
        .get("bundles")
        .and_then(Value::as_array)
        .and_then(|bundles| {
            bundles.iter().find(|entry| {
                entry.get("device_id").and_then(Value::as_str) == Some(account.device_id.as_str())
            })
        })
        .and_then(|entry| entry.get("upload_bundle"))
        .and_then(Value::as_str)
        .ok_or_else(|| format!("missing requesting device bundle: {keys}"))?;
    let bundle_bytes = STANDARD
        .decode(bundle_text)
        .map_err(|error| error.to_string())?;
    let bundle = bundle_decode(&bundle_bytes).map_err(|error| format!("{error:?}"))?;
    let flag_wipe = flag.get("wipe").cloned().unwrap_or(Value::Null);
    let flag_signature = text_field(&flag_wipe, "signature")?;
    let flag_requested_by = text_field(&flag_wipe, "requested_by")?;
    verify_wipe_command(
        &bundle.signing_key,
        &wipe_id,
        &target.device_id,
        &flag_requested_by,
        &flag_signature,
    )
    .map_err(|error| format!("target could not verify wipe command: {error:?}"))?;
    assert!(
        verify_wipe_command(
            &bundle.signing_key,
            &new_uuid()?,
            &target.device_id,
            &flag_requested_by,
            &flag_signature,
        )
        .is_err(),
        "tampered wipe id must fail target verification"
    );
    assert!(
        verify_wipe_command(
            &bundle.signing_key,
            &wipe_id,
            &new_uuid()?,
            &flag_requested_by,
            &flag_signature,
        )
        .is_err(),
        "tampered target device must fail target verification"
    );
    assert!(
        verify_wipe_command(
            &bundle.signing_key,
            &wipe_id,
            &target.device_id,
            &flag_requested_by,
            &STANDARD.encode([0_u8; 64]),
        )
        .is_err(),
        "forged signature must fail target verification"
    );
    let (status, undone) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/wipe/{wipe_id}/undo"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "wipe undo: {undone}");
    assert_eq!(undone.get("cancelled"), Some(&json!(true)));
    let (status, flag) = request_on(
        &router,
        Method::GET,
        "/v1/devices/me/wipe",
        Some(&target.access_token),
        unique_ip("life-target"),
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(flag.get("pending"), Some(&json!(false)));

    let wipe_two_id = new_uuid()?;
    let wipe_two_signature = sign_wipe(
        &account.signing_seed,
        &wipe_two_id,
        &target.device_id,
        &account.device_id,
    )?;
    let (status, wipe_two) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/{}/wipe", target.device_id),
        Some(&account.access_token),
        other_ip,
        Some(json!({
            "confirm": true,
            "wipe_id": wipe_two_id,
            "signature": wipe_two_signature,
        })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::ACCEPTED, "second wipe: {wipe_two}");
    assert_eq!(text_field(&wipe_two, "wipe_id")?, wipe_two_id);
    clock.advance(601);
    let (status, expired_undo) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/wipe/{wipe_two_id}/undo"),
        Some(&account.access_token),
        other_ip,
        None,
        None,
    )
    .await;
    assert_eq!(status, StatusCode::CONFLICT, "late undo: {expired_undo}");
    assert_eq!(text_field(&expired_undo, "error")?, "undo_expired");
    let (status, acked) = request_on(
        &router,
        Method::POST,
        &format!("/v1/devices/wipe/{wipe_two_id}/ack"),
        Some(&target.access_token),
        unique_ip("life-target"),
        Some(json!({ "receipt": "target-signed-receipt" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::OK, "wipe ack: {acked}");
    assert_eq!(acked.get("acknowledged"), Some(&json!(true)));
    let (status, revoked) = request_on(
        &router,
        Method::GET,
        "/v1/devices/me/wipe",
        Some(&target.access_token),
        unique_ip("life-target"),
        None,
        None,
    )
    .await;
    assert_eq!(
        status,
        StatusCode::UNAUTHORIZED,
        "target tokens must be revoked after wipe ack: {revoked}"
    );
    let target_revoked: bool =
        sqlx::query_scalar("SELECT revoked_at IS NOT NULL FROM devices WHERE id = $1::uuid")
            .bind(&target.device_id)
            .fetch_one(state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert!(target_revoked, "target device row must be revoked");
    let push_tokens: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM push_tokens WHERE device_id = $1::uuid")
            .bind(&target.device_id)
            .fetch_one(state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    assert_eq!(push_tokens, 0, "wipe ack must remove push tokens");
    Ok(())
}

#[tokio::test]
async fn lifecycle_read_endpoint_stays_inside_the_read_budget() {
    let Some(env) = common::test_env().await else {
        eprintln!("lifecycle latency test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = latency_case(&env).await;
    assert!(result.is_ok(), "lifecycle latency case failed: {result:?}");
}

async fn latency_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "lifelat").await?;
    let ip = unique_ip("life-lat");
    let mut timings = Vec::with_capacity(80);
    for _ in 0..80 {
        let started = Instant::now();
        let (status, body) = request_on(
            &env.router,
            Method::GET,
            "/v1/devices/approvals",
            Some(&account.access_token),
            ip,
            None,
            None,
        )
        .await;
        timings.push(u64::try_from(started.elapsed().as_micros()).unwrap_or(u64::MAX));
        if status != StatusCode::OK {
            return Err(format!("approvals list failed: {status} {body}"));
        }
    }
    timings.sort_unstable();
    let p95 = timings.get(timings.len() * 95 / 100).copied().unwrap_or(0);
    println!(
        "lifecycle_read_approvals requests={} concurrency=1 p95_us={} budget_us=80000",
        timings.len(),
        p95
    );
    if p95 > 80_000 {
        return Err(format!(
            "approvals read p95 {p95} us exceeds 80000 us budget"
        ));
    }
    Ok(())
}
