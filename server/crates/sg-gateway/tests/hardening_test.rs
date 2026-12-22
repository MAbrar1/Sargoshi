//! @summary Hardening tests: log redaction, sensitive type redaction, per-route body limits and token buckets by IP, account and device (SG:ENG-21).
use std::io::Write;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::http::{Method, StatusCode};
use serde_json::json;
use sg_gateway::{
    AuthConfig, HardeningConfig, OtpConfig, RedactingWriter, SecretString, TokenBucketConfig,
    build_router, scrub_secrets,
};
use sg_store::{QueuedEnvelope, S3Config, StoreConfig};

mod common;

use common::{GatewayProcess, register_account, request_on, test_env, unique_ip, wait_health};

#[test]
fn redaction_layer_redacts_logs_and_sensitive_types_hide_content() {
    let raw = "request authorization: Bearer at_abcdefghijklmnopqrstuvwxyz0123456789 \
        dsn=postgres://sargoshi:db-pass-123@127.0.0.1:5432/sargoshi \
        SG_OTP_PEPPER=pepper-secret-value code=123456 \
        email alice@example.test sms_token=sms-secret-token";
    let scrubbed = scrub_secrets(raw);
    assert!(scrubbed.contains("[redacted]"), "scrubbed: {scrubbed}");
    assert!(scrubbed.contains("postgres://[redacted]@127.0.0.1:5432/sargoshi"));
    assert!(scrubbed.contains("SG_OTP_PEPPER=[redacted]"));
    assert!(!scrubbed.contains("abcdefghijklmnopqrstuvwxyz0123456789"));
    assert!(!scrubbed.contains("db-pass-123"));
    assert!(!scrubbed.contains("pepper-secret-value"));
    assert!(!scrubbed.contains("123456"));
    assert!(!scrubbed.contains("alice@example.test"));
    assert!(!scrubbed.contains("sms-secret-token"));

    let mut writer = RedactingWriter::new(Vec::new());
    assert!(writer.write_all(b"token=abc").is_ok());
    assert!(writer.write_all(b"def token=xyz\n").is_ok());
    assert!(writer.flush().is_ok());
    let output = writer.into_inner();
    let text = String::from_utf8_lossy(&output);
    assert!(!text.contains("abcdef"), "output: {text}");
    assert!(!text.contains("xyz"), "output: {text}");
    assert!(text.contains("[redacted]"));

    let secret = SecretString::new("at_secret-token-value-00000001");
    assert_eq!(format!("{secret:?}"), "<redacted>");
    assert!(!format!("{secret:?}").contains("secret-token"));

    let auth = AuthConfig::new([0xAB; 32], [0xCD; 32]);
    let auth_debug = format!("{auth:?}");
    assert!(auth_debug.contains("redacted"));
    assert!(!auth_debug.contains("171"));
    assert!(!auth_debug.contains("205"));

    let otp = OtpConfig::new(
        "smtp://user:smtp-url-pass@127.0.0.1:1025",
        "noreply@sargoshi.test",
        Some("https://sms.example.test/send?token=sms-url-secret".to_owned()),
        Some("sms-api-token".to_owned()),
    )
    .with_smtp_credentials("smtp-login", "smtp-login-pass");
    let otp_debug = format!("{otp:?}");
    assert!(otp_debug.contains("redacted"));
    for leaked in [
        "smtp-url-pass",
        "smtp-login",
        "sms-url-secret",
        "sms-api-token",
    ] {
        assert!(!otp_debug.contains(leaked), "otp debug leaked {leaked}");
    }

    let s3 = S3Config::new(
        "http://127.0.0.1:9000",
        "us-east-1",
        "s3-access",
        "s3-secret-value",
        "sargoshi-test",
        true,
    );
    let store = StoreConfig::new(
        "postgres://sargoshi:db-pass@127.0.0.1:5432/sargoshi",
        "redis://:redis-pass@127.0.0.1:6379",
        s3,
    );
    let store_debug = format!("{store:?}");
    assert!(store_debug.contains("redacted"));
    for leaked in ["db-pass", "redis-pass", "s3-access", "s3-secret-value"] {
        assert!(!store_debug.contains(leaked), "store debug leaked {leaked}");
    }

    let queued = QueuedEnvelope {
        entry_id: "1-0".to_owned(),
        envelope: b"opaque-ciphertext-bytes".to_vec(),
    };
    let queued_debug = format!("{queued:?}");
    assert!(queued_debug.contains("entry_id"));
    assert!(!queued_debug.contains("opaque-ciphertext-bytes"));
}

#[tokio::test]
async fn request_size_limits_reject_oversized_bodies_per_route() {
    let Some(env) = test_env().await else {
        eprintln!("hardening limit test skipped: SG_TEST_* is not set");
        return;
    };
    let big_auth = json!({ "identifier": "a".repeat(9 * 1024) });
    let (status, _) = request_on(
        &env.router,
        Method::POST,
        "/v1/auth/otp",
        None,
        unique_ip("limit-auth"),
        Some(big_auth),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::PAYLOAD_TOO_LARGE);

    let (status, _) = request_on(
        &env.router,
        Method::POST,
        "/v1/auth/otp",
        None,
        unique_ip("limit-auth-ok"),
        Some(json!({ "identifier": "bad" })),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    let big_handle = json!({ "lookup_handle": "a".repeat(2 * 1024) });
    let (status, _) = request_on(
        &env.router,
        Method::POST,
        "/v1/accounts/lookup-handle",
        None,
        unique_ip("limit-handle"),
        Some(big_handle),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::PAYLOAD_TOO_LARGE);

    let hardened = env
        .state
        .clone()
        .with_hardening(HardeningConfig::default().with_max_body_bytes(512));
    let router = build_router(hardened);
    let big_relay = json!({
        "envelopes": [{
            "device_id": "00000000-0000-4000-8000-000000000000",
            "bytes": "x".repeat(700),
            "ttl_s": 3600,
            "class": "message",
        }],
    });
    let (status, _) = request_on(
        &router,
        Method::POST,
        "/v1/messages/someone",
        None,
        unique_ip("limit-relay"),
        Some(big_relay),
        None,
    )
    .await;
    assert_eq!(status, StatusCode::PAYLOAD_TOO_LARGE);
}

#[tokio::test]
async fn token_buckets_limit_by_ip_account_and_device() {
    let Some(env) = test_env().await else {
        eprintln!("hardening token bucket test skipped: SG_TEST_* is not set");
        return;
    };
    let result = token_bucket_case(&env).await;
    assert!(
        result.is_ok(),
        "hardening token bucket case failed: {result:?}"
    );
}

async fn token_bucket_case(env: &common::TestEnv) -> Result<(), String> {
    let high = TokenBucketConfig::new(1000.0, 1000.0);
    let two_tokens = TokenBucketConfig::new(2.0, 0.001);

    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|error| error.to_string())?
        .as_nanos();
    let bucket_key = format!("tb:test:{nanos}");
    let first = env
        .state
        .redis()
        .check_token_bucket(&bucket_key, 1.0, 20.0)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(first.allowed, "first token must be allowed");
    let denied = env
        .state
        .redis()
        .check_token_bucket(&bucket_key, 1.0, 20.0)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(!denied.allowed, "empty bucket must reject");
    tokio::time::sleep(Duration::from_millis(150)).await;
    let refilled = env
        .state
        .redis()
        .check_token_bucket(&bucket_key, 1.0, 20.0)
        .await
        .map_err(|error| format!("{error:?}"))?;
    assert!(refilled.allowed, "bucket must refill over time");

    let ip_router = build_router(
        env.state
            .clone()
            .with_hardening(HardeningConfig::default().with_buckets(two_tokens, high, high)),
    );
    let ip = unique_ip("tb-ip");
    for attempt in 0..3 {
        let (status, _) = request_on(
            &ip_router,
            Method::POST,
            "/v1/auth/verify",
            None,
            ip,
            Some(json!({ "identifier": "bad", "code": "000000" })),
            None,
        )
        .await;
        if attempt < 2 {
            assert_eq!(status, StatusCode::BAD_REQUEST, "ip attempt {attempt}");
        } else {
            assert_eq!(
                status,
                StatusCode::TOO_MANY_REQUESTS,
                "ip bucket must reject the third request"
            );
        }
    }

    let account = register_account(env, "tbacct").await?;
    let account_router = build_router(
        env.state
            .clone()
            .with_hardening(HardeningConfig::default().with_buckets(high, two_tokens, high)),
    );
    let account_ip = unique_ip("tb-acct");
    for attempt in 0..3 {
        let (status, _) = request_on(
            &account_router,
            Method::GET,
            "/v1/keys/count",
            Some(&account.access_token),
            account_ip,
            None,
            None,
        )
        .await;
        if attempt < 2 {
            assert_eq!(status, StatusCode::OK, "account attempt {attempt}");
        } else {
            assert_eq!(
                status,
                StatusCode::TOO_MANY_REQUESTS,
                "account bucket must reject the third request"
            );
        }
    }

    let device_account = register_account(env, "tbdev").await?;
    let device_router = build_router(
        env.state
            .clone()
            .with_hardening(HardeningConfig::default().with_buckets(high, high, two_tokens)),
    );
    let device_ip = unique_ip("tb-dev");
    for attempt in 0..3 {
        let (status, _) = request_on(
            &device_router,
            Method::GET,
            "/v1/keys/count",
            Some(&device_account.access_token),
            device_ip,
            None,
            None,
        )
        .await;
        if attempt < 2 {
            assert_eq!(status, StatusCode::OK, "device attempt {attempt}");
        } else {
            assert_eq!(
                status,
                StatusCode::TOO_MANY_REQUESTS,
                "device bucket must reject the third request"
            );
        }
    }
    Ok(())
}

#[tokio::test]
async fn spawned_gateway_reads_hardening_limits_from_environment() {
    let Some(env) = test_env().await else {
        eprintln!("hardening env test skipped: SG_TEST_* is not set");
        return;
    };
    let result = env_hardening_case(&env).await;
    assert!(result.is_ok(), "hardening env case failed: {result:?}");
}

async fn env_hardening_case(env: &common::TestEnv) -> Result<(), String> {
    let process = GatewayProcess::start_with_env(
        env,
        &[
            ("SG_MAX_BODY_BYTES", "512"),
            ("SG_RATE_IP_CAPACITY", "1"),
            ("SG_RATE_IP_REFILL_PER_SEC", "0.0001"),
        ],
    )?;
    let base_url = process.base_url();
    wait_health(&base_url).await?;
    let client = reqwest::Client::builder()
        .timeout(Duration::from_secs(10))
        .build()
        .map_err(|error| error.to_string())?;
    let big = json!({ "identifier": "a".repeat(700) });
    let response = client
        .post(format!("{base_url}/v1/auth/otp"))
        .json(&big)
        .send()
        .await
        .map_err(|error| error.to_string())?;
    assert_eq!(
        response.status().as_u16(),
        413,
        "SG_MAX_BODY_BYTES must cap the auth route body"
    );
    let response = client
        .post(format!("{base_url}/v1/auth/otp"))
        .json(&json!({ "identifier": "bad" }))
        .send()
        .await
        .map_err(|error| error.to_string())?;
    assert_eq!(
        response.status().as_u16(),
        429,
        "SG_RATE_IP_CAPACITY must apply to the IP bucket"
    );
    Ok(())
}
