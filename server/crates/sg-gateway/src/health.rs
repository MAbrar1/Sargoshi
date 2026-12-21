//! @summary Gateway health endpoint that checks PostgreSQL, Redis and object storage without leaking secrets (SG:ENG-17).
use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use serde::{Deserialize, Serialize};

use crate::GatewayState;

/// Overall health response body.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HealthResponse {
    /// `ok` when every dependency is ready, otherwise `degraded`.
    pub status: String,
    /// Per-dependency check results.
    pub services: HealthServices,
}

/// Per-dependency status strings; each is `ok` or `unavailable`.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct HealthServices {
    /// PostgreSQL readiness.
    pub postgres: String,
    /// Redis readiness.
    pub redis: String,
    /// S3/MinIO readiness.
    pub object_store: String,
}

/// Returns 200 when all stores are reachable and 503 otherwise.
pub async fn health(State(state): State<GatewayState>) -> (StatusCode, Json<HealthResponse>) {
    let postgres_ok = state.postgres().ping().await.is_ok();
    let redis_ok = state.redis().ping().await.is_ok();
    let object_store_ok = state.blobs().health().await.is_ok();
    let healthy = postgres_ok && redis_ok && object_store_ok;
    let response = HealthResponse {
        status: if healthy {
            "ok".to_owned()
        } else {
            "degraded".to_owned()
        },
        services: HealthServices {
            postgres: status_label(postgres_ok).to_owned(),
            redis: status_label(redis_ok).to_owned(),
            object_store: status_label(object_store_ok).to_owned(),
        },
    };
    if healthy {
        (StatusCode::OK, Json(response))
    } else {
        (StatusCode::SERVICE_UNAVAILABLE, Json(response))
    }
}

fn status_label(ready: bool) -> &'static str {
    if ready { "ok" } else { "unavailable" }
}
