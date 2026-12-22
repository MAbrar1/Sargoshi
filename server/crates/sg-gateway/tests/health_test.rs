//! @summary Gateway health endpoint tests: response contract and real-store readiness over the router (SG:ENG-17).
use std::error::Error;

use axum::body::Body;
use axum::http::{Request, StatusCode};
use http_body_util::BodyExt;
use sg_gateway::{
    AuthConfig, ConfiguredOtpSender, GatewayState, HealthResponse, HealthServices, OtpConfig,
    build_router,
};
use sg_store::{S3Config, StoreConfig};
use std::sync::Arc;
use tower::ServiceExt;

#[test]
fn health_response_contract_serialises_without_secrets() {
    let response = HealthResponse {
        status: "ok".to_owned(),
        services: HealthServices {
            postgres: "ok".to_owned(),
            redis: "ok".to_owned(),
            object_store: "ok".to_owned(),
        },
    };
    let json = serde_json::to_string(&response);
    assert!(json.is_ok());
    if let Ok(json) = json {
        assert!(json.contains("\"status\":\"ok\""));
        assert!(json.contains("\"postgres\":\"ok\""));
        assert!(json.contains("\"redis\":\"ok\""));
        assert!(json.contains("\"object_store\":\"ok\""));
    }
}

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

async fn health_case(config: &StoreConfig) -> Result<(), Box<dyn Error>> {
    let auth = AuthConfig::new([7_u8; 32], [9_u8; 32]);
    let otp_config = OtpConfig::new("smtp://127.0.0.1:1025", "noreply@sargoshi.test", None, None);
    let sender = ConfiguredOtpSender::new(&otp_config).map_err(|_| "otp sender config failed")?;
    let state = GatewayState::connect(config, auth, Arc::new(sender)).await?;
    let router = build_router(state);
    let response = router
        .clone()
        .oneshot(Request::builder().uri("/health").body(Body::empty())?)
        .await?;
    assert_eq!(response.status(), StatusCode::OK);
    let body = response.into_body().collect().await?.to_bytes();
    let text = String::from_utf8(body.to_vec())?;
    let parsed: HealthResponse = serde_json::from_str(&text)?;
    assert_eq!(parsed.status, "ok");
    assert_eq!(parsed.services.postgres, "ok");
    assert_eq!(parsed.services.redis, "ok");
    assert_eq!(parsed.services.object_store, "ok");
    assert!(!text.contains(config.s3().secret_key()));
    assert!(!text.contains(config.s3().access_key()));
    let missing = router
        .oneshot(Request::builder().uri("/missing").body(Body::empty())?)
        .await?;
    assert_eq!(missing.status(), StatusCode::NOT_FOUND);
    Ok(())
}

#[tokio::test]
async fn health_ok_against_real_postgres_redis_and_s3() {
    let Some(config) = test_config() else {
        eprintln!("gateway health integration test skipped: SG_TEST_* is not set");
        return;
    };
    let result = health_case(&config).await;
    assert!(result.is_ok(), "gateway health case failed: {result:?}");
}
