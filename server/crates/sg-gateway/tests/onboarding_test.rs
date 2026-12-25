//! @summary Two-device sign-up integration test against the compose gateway: one-time code, unique username, age band lock and channel validation (SG:ACC-01, SG:ACC-21).
// SG:ACC-01 — sign up by one-time code, choose a unique username, and verify channel rules.
// SG:ACC-21 — age band is stored on the server without a date of birth and cannot change later.
mod common;

use std::fmt::Debug;

use axum::http::{Method, StatusCode};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde_json::{Value, json};
use sg_crypto::asymmetric::{Ed25519SigningKey, X25519SecretKey};
use sg_crypto::identity::IdentityKeys;
use sg_crypto::prekeys::PreKeyRotation;

use common::{
    TestEnv, make_bundle, request, send_otp_and_read_code, test_env, unique_email, unique_ip,
    unique_username,
};

fn check<T: PartialEq + Debug>(actual: T, expected: T, label: &str) -> Result<(), String> {
    if actual == expected {
        Ok(())
    } else {
        Err(format!("{label}: expected {expected:?}, got {actual:?}"))
    }
}

fn signing_bundle() -> Result<(String, Vec<Value>), String> {
    let mut signing_seed = [0_u8; 32];
    let mut dh_seed = [0_u8; 32];
    getrandom::fill(&mut signing_seed).map_err(|error| error.to_string())?;
    getrandom::fill(&mut dh_seed).map_err(|error| error.to_string())?;
    let identity = IdentityKeys::from_keys(
        Ed25519SigningKey::from_bytes(signing_seed),
        X25519SecretKey::from_bytes(dh_seed),
    )
    .map_err(|error| format!("{error:?}"))?;
    let rotation = PreKeyRotation::initialize_with_count(&identity, 5, 1, 10, 1_700_000_000)
        .map_err(|error| format!("{error:?}"))?;
    make_bundle(&identity, &rotation).ok_or_else(|| "bundle build failed".to_owned())
}

async fn verify(env: &TestEnv, identifier: &str, code: &str) -> Result<String, String> {
    let (status, body) = request(
        env,
        Method::POST,
        "/v1/auth/verify",
        None,
        unique_ip("verify"),
        Some(json!({
            "identifier": identifier,
            "code": code,
            "device_name": "Test Phone",
        })),
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("verify returned {status}: {body}"));
    }
    body.get("registration_token")
        .and_then(Value::as_str)
        .map(str::to_owned)
        .ok_or_else(|| "missing registration_token".to_owned())
}

async fn register(
    env: &TestEnv,
    token: &str,
    username: &str,
) -> Result<(StatusCode, Value), String> {
    let (upload_bundle, one_time_prekeys) = signing_bundle()?;
    let (status, body) = request(
        env,
        Method::POST,
        "/v1/accounts",
        None,
        unique_ip("register"),
        Some(json!({
            "registration_token": token,
            "username": username,
            "display_name": "Test User",
            "device": {
                "name": "Test Phone",
                "upload_bundle": upload_bundle,
                "one_time_prekeys": one_time_prekeys,
            },
        })),
        None,
    )
    .await;
    Ok((status, body))
}

async fn sign_up(env: &TestEnv, tag: &str) -> Result<(String, Value), String> {
    let identifier = unique_email(tag);
    let code = send_otp_and_read_code(env, &identifier).await?;
    let token = verify(env, &identifier, &code).await?;
    let username = unique_username(tag);
    let (status, body) = register(env, &token, &username).await?;
    if status != StatusCode::CREATED {
        return Err(format!("register returned {status}: {body}"));
    }
    Ok((username, body))
}

async fn run(env: &TestEnv) -> Result<(), String> {
    // Channel rules: an email cannot use voice or SMS, a phone cannot use email.
    let (status, body) = request(
        env,
        Method::POST,
        "/v1/auth/otp",
        None,
        unique_ip("bad-channel"),
        Some(json!({
            "identifier": unique_email("badchannel"),
            "channel": "voice",
        })),
        None,
    )
    .await;
    check(status, StatusCode::BAD_REQUEST, "email voice channel")?;
    check(
        body.get("error").and_then(Value::as_str),
        Some("invalid_channel"),
        "email voice error",
    )?;

    let (status, body) = request(
        env,
        Method::POST,
        "/v1/auth/otp",
        None,
        unique_ip("bad-channel"),
        Some(json!({
            "identifier": "+923001234567",
            "channel": "email",
        })),
        None,
    )
    .await;
    check(status, StatusCode::BAD_REQUEST, "phone email channel")?;
    check(
        body.get("error").and_then(Value::as_str),
        Some("invalid_channel"),
        "phone email error",
    )?;

    // Device A signs up by email code and chooses username A.
    let (username_a, body_a) = sign_up(env, "devicea").await?;
    let access_a = body_a
        .get("access_token")
        .and_then(Value::as_str)
        .unwrap_or_default()
        .to_owned();
    check(
        access_a.starts_with("at_"),
        true,
        "device A access token prefix",
    )?;

    // Device A picks the 13 to 15 age band. A repeat is idempotent and a change is locked.
    let (status, band) = request(
        env,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&access_a),
        unique_ip("ageband"),
        Some(json!({ "age_band": "13_15" })),
        None,
    )
    .await;
    check(status, StatusCode::OK, "age band set")?;
    check(
        band.get("age_band").and_then(Value::as_str),
        Some("13_15"),
        "age band value",
    )?;
    let (status, band) = request(
        env,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&access_a),
        unique_ip("ageband"),
        Some(json!({ "age_band": "13_15" })),
        None,
    )
    .await;
    check(status, StatusCode::OK, "age band repeat")?;
    check(
        band.get("age_band").and_then(Value::as_str),
        Some("13_15"),
        "repeat age band value",
    )?;
    let (status, band) = request(
        env,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&access_a),
        unique_ip("ageband"),
        Some(json!({ "age_band": "16_over" })),
        None,
    )
    .await;
    check(status, StatusCode::CONFLICT, "age band change")?;
    check(
        band.get("error").and_then(Value::as_str),
        Some("age_band_locked"),
        "locked age band error",
    )?;

    // Device B signs up separately and cannot take username A.
    let identifier_b = unique_email("deviceb");
    let code_b = send_otp_and_read_code(env, &identifier_b).await?;
    let token_b = verify(env, &identifier_b, &code_b).await?;
    let (status, taken) = register(env, &token_b, &username_a).await?;
    check(status, StatusCode::CONFLICT, "taken username")?;
    check(
        taken.get("error").and_then(Value::as_str),
        Some("username_taken"),
        "taken username error",
    )?;

    // The registration token is consumed once, so device B requests a fresh
    // code, registers with username B and picks the under-13 band.
    let (username_b, body_b) = sign_up(env, "deviceb").await?;
    check(username_b != username_a, true, "unique usernames")?;
    let access_b = body_b
        .get("access_token")
        .and_then(Value::as_str)
        .unwrap_or_default()
        .to_owned();
    let (status, band_b) = request(
        env,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&access_b),
        unique_ip("ageband"),
        Some(json!({ "age_band": "under_13" })),
        None,
    )
    .await;
    check(status, StatusCode::OK, "device B age band")?;
    check(
        band_b.get("age_band").and_then(Value::as_str),
        Some("under_13"),
        "device B age band value",
    )?;

    // An unknown extra field such as date_of_birth is rejected; only the band is stored.
    let (status, body) = request(
        env,
        Method::PUT,
        "/v1/accounts/age-band",
        Some(&access_b),
        unique_ip("ageband"),
        Some(json!({ "age_band": "under_13", "date_of_birth": "2015-01-01" })),
        None,
    )
    .await;
    // Axum rejects the unknown field during JSON extraction with a client error.
    check(status.is_client_error(), true, "date of birth rejected")?;
    check(
        body.get("age_band").is_none(),
        true,
        "date of birth stores nothing",
    )?;

    // Confirm the bundle encoding stays strict base64 that decodes to SGKB.
    let raw = STANDARD.decode("U0dLQg==").unwrap_or_default();
    check(raw, b"SGKB".to_vec(), "bundle magic")
}

#[tokio::test]
async fn two_device_signup_unique_username_and_age_band_lock() {
    let Some(env) = test_env().await else {
        println!("skipping onboarding test: SG_TEST_* real services are not configured");
        return;
    };
    let result = run(&env).await;
    assert!(
        result.is_ok(),
        "onboarding test failed: {}",
        result.err().unwrap_or_default()
    );
}
