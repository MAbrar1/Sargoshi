//! @summary Axum gateway router, shared state and health endpoint over real stores (SG:ENG-17).
#![forbid(unsafe_code)]

use std::sync::Arc;

use axum::Router;
use axum::routing::get;
use sg_store::{BlobStore, MinioBlobStore, PgStore, RedisQueues, StoreConfig, StoreError};

pub mod health;

pub use health::{HealthResponse, HealthServices, health};

/// Shared gateway state backed by real PostgreSQL, Redis and object storage.
#[derive(Clone)]
pub struct GatewayState {
    postgres: PgStore,
    redis: RedisQueues,
    blobs: Arc<dyn BlobStore>,
}

impl GatewayState {
    /// Connects all stores and applies forward-only migrations.
    pub async fn connect(config: &StoreConfig) -> Result<Self, StoreError> {
        let postgres = PgStore::connect(config.database_url(), 10).await?;
        postgres.migrate().await?;
        let redis = RedisQueues::connect(config.redis_url()).await?;
        let blobs = Arc::new(MinioBlobStore::new(config.s3())?);
        Ok(Self {
            postgres,
            redis,
            blobs,
        })
    }

    /// Builds gateway state from already connected stores, used by tests and services.
    #[must_use]
    pub fn from_parts(postgres: PgStore, redis: RedisQueues, blobs: Arc<dyn BlobStore>) -> Self {
        Self {
            postgres,
            redis,
            blobs,
        }
    }

    /// Returns the PostgreSQL store.
    #[must_use]
    pub fn postgres(&self) -> &PgStore {
        &self.postgres
    }

    /// Returns the Redis queue client.
    #[must_use]
    pub fn redis(&self) -> &RedisQueues {
        &self.redis
    }

    /// Returns the object store.
    #[must_use]
    pub fn blobs(&self) -> &Arc<dyn BlobStore> {
        &self.blobs
    }
}

/// Builds the gateway router.
pub fn build_router(state: GatewayState) -> Router {
    Router::new()
        .route("/health", get(health::health))
        .with_state(state)
}

/// Parses the optional bind address from `SG_GATEWAY_ADDR`.
pub fn bind_addr_from_env() -> Result<String, StoreError> {
    match std::env::var("SG_GATEWAY_ADDR") {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Ok("127.0.0.1:8080".to_owned()),
    }
}
