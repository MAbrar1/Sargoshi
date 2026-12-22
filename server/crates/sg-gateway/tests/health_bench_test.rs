//! @summary Ignored release-mode benchmark for the gateway /health read endpoint against real stores (SG:ENG-17).
use std::time::Instant;

use axum::body::Body;
use axum::http::{Request, StatusCode};
use http_body_util::BodyExt;
use sg_gateway::{AuthConfig, ConfiguredOtpSender, GatewayState, OtpConfig, build_router};
use sg_store::{S3Config, StoreConfig};
use std::sync::Arc;
use tower::ServiceExt;

fn test_config() -> Option<StoreConfig> {
    let database_url = std::env::var("SG_TEST_DATABASE_URL").ok()?;
    let redis_url = std::env::var("SG_TEST_REDIS_URL").ok()?;
    let endpoint = std::env::var("SG_TEST_S3_ENDPOINT").ok()?;
    let access_key = std::env::var("SG_TEST_S3_ACCESS_KEY").ok()?;
    let secret_key = std::env::var("SG_TEST_S3_SECRET_KEY").ok()?;
    let bucket = std::env::var("SG_TEST_S3_BUCKET").ok()?;
    let region = std::env::var("SG_TEST_S3_REGION").unwrap_or_else(|_| "us-east-1".to_owned());
    let s3 = S3Config::new(endpoint, region, access_key, secret_key, bucket, true);
    Some(StoreConfig::new(database_url, redis_url, s3))
}

#[tokio::test]
#[ignore = "run explicitly with SG_TEST_* set: cargo test --release -p sg-gateway --test health_bench_test -- --ignored --nocapture"]
async fn gateway_health_p95_benchmark() {
    let Some(config) = test_config() else {
        eprintln!("gateway health benchmark skipped: SG_TEST_* is not set");
        return;
    };
    let auth = AuthConfig::new([7_u8; 32], [9_u8; 32]);
    let otp_config = OtpConfig::new("smtp://127.0.0.1:1025", "noreply@sargoshi.test", None, None);
    let Ok(sender) = ConfiguredOtpSender::new(&otp_config) else {
        eprintln!("gateway health benchmark skipped: otp sender config failed");
        return;
    };
    let state = match GatewayState::connect(&config, auth, Arc::new(sender)).await {
        Ok(state) => state,
        Err(error) => {
            eprintln!("gateway health benchmark skipped: {error}");
            return;
        }
    };
    let router = build_router(state);
    let mut timings = Vec::with_capacity(100);
    for _ in 0..100 {
        let started = Instant::now();
        let request = Request::builder().uri("/health").body(Body::empty());
        let Ok(request) = request else {
            eprintln!("gateway health benchmark failed to build request");
            return;
        };
        let response = match router.clone().oneshot(request).await {
            Ok(response) => response,
            Err(never) => match never {},
        };
        let status = response.status();
        let collected = response.into_body().collect().await;
        assert_eq!(status, StatusCode::OK, "health check must pass");
        assert!(collected.is_ok());
        timings.push(started.elapsed().as_micros());
    }
    timings.sort_unstable();
    let p95_index = (timings.len() * 95).div_ceil(100).saturating_sub(1);
    let p95 = timings.get(p95_index).copied().unwrap_or(0);
    println!("gateway_health_p95_us={p95}");
    assert!(
        p95 <= 80_000,
        "gateway health p95 {p95} us exceeds 80 ms budget"
    );
}
