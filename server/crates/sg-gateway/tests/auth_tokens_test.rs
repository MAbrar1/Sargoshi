//! @summary Integration tests for OTP limits, code replay, refresh rotation and device revocation against real services (SG:ENG-18).
use std::net::Ipv4Addr;

use axum::http::{Method, StatusCode};
use serde_json::{Value, json};

mod common;

use common::{
    TestEnv, read_code, register_account, request, send_otp_and_read_code, test_env, unique_email,
    unique_ip,
};

#[tokio::test]
async fn otp_limits_code_replay_and_attempts_are_enforced() {
    let Some(env) = test_env().await else {
        eprintln!("auth integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = otp_case(&env).await;
    assert!(result.is_ok(), "otp case failed: {result:?}");
}

async fn otp_case(env: &TestEnv) -> Result<(), String> {
    // Five sends per identifier per hour, then 429.
    let first_ip = unique_ip("limit1");
    let email = unique_email("limit");
    for expected in 0..5 {
        let (status, _) = request(
            env,
            Method::POST,
            "/v1/auth/otp",
            None,
            first_ip,
            Some(json!({ "identifier": email })),
            None,
        )
        .await;
        assert_eq!(status, StatusCode::ACCEPTED, "send {expected} must pass");
    }
    let (limited, _) = request(
        env,
        Method::POST,
        "/v1/auth/otp",
        None,
        first_ip,
        Some(json!({ "identifier": email })),
        None,
    )
    .await;
    assert_eq!(limited, StatusCode::TOO_MANY_REQUESTS);
    let code = read_code(env, &email)
        .await
        .map_err(|error| format!("mailpit code missing: {error}"))?;
    let confirm = json!({ "identifier": email, "code": code, "device_name": "Phone" });
    let (verified, body) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        first_ip,
        Some(confirm.clone()),
        None,
    )
    .await;
    assert_eq!(verified, StatusCode::OK, "verify body: {body}");
    let (replay, _) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        first_ip,
        Some(confirm),
        None,
    )
    .await;
    assert_eq!(replay, StatusCode::UNAUTHORIZED, "code replay must fail");

    // Five wrong attempts burn the challenge even for the right code.
    let attempts_ip = unique_ip("attempts");
    let attempts_email = unique_email("attempts");
    let code = send_otp_and_read_code(env, &attempts_email)
        .await
        .map_err(|error| format!("otp send failed: {error}"))?;
    for _ in 0..5 {
        let (status, _) = request(
            env,
            Method::POST,
            "/v1/auth/verify",
            None,
            attempts_ip,
            Some(json!({ "identifier": attempts_email, "code": "000000" })),
            None,
        )
        .await;
        assert_eq!(status, StatusCode::UNAUTHORIZED);
    }
    let (burned, _) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        attempts_ip,
        Some(json!({ "identifier": attempts_email, "code": code })),
        None,
    )
    .await;
    assert_eq!(burned, StatusCode::UNAUTHORIZED);

    // Ten sends per IP per hour, then 429 across distinct identifiers.
    let ip = unique_ip("ip-limit");
    for _ in 0..10 {
        let fresh = unique_email("ip");
        let (status, _) = request(
            env,
            Method::POST,
            "/v1/auth/otp",
            None,
            ip,
            Some(json!({ "identifier": fresh })),
            None,
        )
        .await;
        assert_eq!(status, StatusCode::ACCEPTED);
    }
    let (ip_limited, _) = request(
        env,
        Method::POST,
        "/v1/auth/otp",
        None,
        ip,
        Some(json!({ "identifier": unique_email("ipx") })),
        None,
    )
    .await;
    assert_eq!(ip_limited, StatusCode::TOO_MANY_REQUESTS);
    Ok(())
}

#[tokio::test]
async fn refresh_token_reuse_revokes_device_and_all_tokens() {
    let Some(env) = test_env().await else {
        eprintln!("auth integration test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = refresh_case(&env).await;
    assert!(result.is_ok(), "refresh case failed: {result:?}");
}

async fn refresh_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "refresh").await?;
    assert!(account.identifier.contains('@'));

    let (rotated, body) = request(
        env,
        Method::POST,
        "/v1/auth/refresh",
        None,
        Ipv4Addr::new(203, 0, 113, 1),
        Some(json!({ "refresh_token": account.refresh_token })),
        None,
    )
    .await;
    assert_eq!(rotated, StatusCode::OK, "refresh body: {body}");
    let new_access = body
        .get("access_token")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing new access token".to_owned())?
        .to_owned();
    let new_refresh = body
        .get("refresh_token")
        .and_then(Value::as_str)
        .ok_or_else(|| "missing new refresh token".to_owned())?
        .to_owned();
    assert_ne!(new_refresh, account.refresh_token);

    let (before_reuse, _) = request(
        env,
        Method::GET,
        "/v1/keys/count",
        Some(&new_access),
        Ipv4Addr::new(203, 0, 113, 1),
        None,
        None,
    )
    .await;
    assert_eq!(before_reuse, StatusCode::OK);

    let (reuse, _) = request(
        env,
        Method::POST,
        "/v1/auth/refresh",
        None,
        Ipv4Addr::new(203, 0, 113, 1),
        Some(json!({ "refresh_token": account.refresh_token })),
        None,
    )
    .await;
    assert_eq!(reuse, StatusCode::UNAUTHORIZED, "reuse must fail");

    let (revoked_access, _) = request(
        env,
        Method::GET,
        "/v1/keys/count",
        Some(&new_access),
        Ipv4Addr::new(203, 0, 113, 1),
        None,
        None,
    )
    .await;
    assert_eq!(
        revoked_access,
        StatusCode::UNAUTHORIZED,
        "device revocation must invalidate the new access token"
    );
    let (revoked_refresh, _) = request(
        env,
        Method::POST,
        "/v1/auth/refresh",
        None,
        Ipv4Addr::new(203, 0, 113, 1),
        Some(json!({ "refresh_token": new_refresh })),
        None,
    )
    .await;
    assert_eq!(revoked_refresh, StatusCode::UNAUTHORIZED);
    let (old_access, _) = request(
        env,
        Method::GET,
        "/v1/keys/count",
        Some(&account.access_token),
        Ipv4Addr::new(203, 0, 113, 1),
        None,
        None,
    )
    .await;
    assert_eq!(old_access, StatusCode::UNAUTHORIZED);
    Ok(())
}
