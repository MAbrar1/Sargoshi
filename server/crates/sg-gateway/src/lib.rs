//! @summary Axum gateway router, shared state and routes for health, auth, keys and registration lock (SG:ENG-17, SG:ENG-18, SG:ENG-19).
#![forbid(unsafe_code)]

use std::sync::Arc;

use axum::Router;
use axum::routing::{get, post, put};
use sg_auth::{AuthConfig, AuthError, AuthService};
use sg_store::{BlobStore, MinioBlobStore, PgStore, RedisQueues, StoreConfig, StoreError};

mod auth;
mod keys;

pub mod health;

pub use health::{HealthResponse, HealthServices, health};

/// Errors returned while starting the gateway from environment configuration.
#[derive(Debug, thiserror::Error)]
pub enum GatewayError {
    /// A store connection or migration failed.
    #[error("store startup failed")]
    Store(#[from] StoreError),
    /// Authentication configuration or the OTP adapters failed.
    #[error("auth startup failed")]
    Auth(#[from] AuthError),
}

/// Shared gateway state backed by real PostgreSQL, Redis and object storage.
#[derive(Clone)]
pub struct GatewayState {
    postgres: PgStore,
    redis: RedisQueues,
    blobs: Arc<dyn BlobStore>,
    auth: AuthService,
}

impl GatewayState {
    /// Connects all stores, applies forward-only migrations and builds the
    /// real authentication senders from environment configuration.
    pub async fn connect(config: &StoreConfig) -> Result<Self, GatewayError> {
        let postgres = PgStore::connect(config.database_url(), 10).await?;
        postgres.migrate().await?;
        let redis = RedisQueues::connect(config.redis_url()).await?;
        let blobs = Arc::new(MinioBlobStore::new(config.s3())?);
        let auth_config = Arc::new(AuthConfig::from_env()?);
        let auth = AuthService::connect(postgres.pool().clone(), auth_config)?;
        Ok(Self {
            postgres,
            redis,
            blobs,
            auth,
        })
    }

    /// Builds gateway state from already connected stores and auth service.
    #[must_use]
    pub fn from_parts(
        postgres: PgStore,
        redis: RedisQueues,
        blobs: Arc<dyn BlobStore>,
        auth: AuthService,
    ) -> Self {
        Self {
            postgres,
            redis,
            blobs,
            auth,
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

    /// Returns the authentication service.
    #[must_use]
    pub fn auth(&self) -> &AuthService {
        &self.auth
    }
}

/// Builds the gateway router.
pub fn build_router(state: GatewayState) -> Router {
    Router::new()
        .route("/health", get(health::health))
        .route("/v1/auth/otp", post(auth::request_otp))
        .route("/v1/auth/verify", post(auth::verify_otp))
        .route("/v1/accounts", post(auth::create_account))
        .route(
            "/v1/accounts/registration-lock",
            put(keys::set_registration_lock).delete(keys::remove_registration_lock),
        )
        .route("/v1/auth/refresh", post(auth::refresh_tokens))
        .route("/v1/keys/count", get(keys::count))
        .route("/v1/keys/lookup", post(keys::lookup))
        .route(
            "/v1/keys/{name}",
            get(keys::fetch_by_username).put(keys::upload),
        )
        .with_state(state)
}

/// Parses the optional bind address from `SG_GATEWAY_ADDR`.
pub fn bind_addr_from_env() -> Result<String, StoreError> {
    match std::env::var("SG_GATEWAY_ADDR") {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Ok("127.0.0.1:8080".to_owned()),
    }
}
