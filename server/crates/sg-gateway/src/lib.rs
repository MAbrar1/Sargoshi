//! @summary Axum gateway router, shared state, auth/account/key endpoints, message relay and WebSocket (SG:ENG-17, SG:ENG-18, SG:ENG-19, SG:ENG-20).
#![forbid(unsafe_code)]

use std::sync::Arc;

use axum::Router;
use axum::extract::DefaultBodyLimit;
use axum::routing::{get, post, put};
use sg_store::{BlobStore, MinioBlobStore, PgStore, RedisQueues, StoreConfig, StoreError};

pub mod accounts;
pub mod error;
pub mod framing;
pub mod health;
pub mod otp;
pub mod relay;
pub mod security;

pub use error::ApiError;
pub use health::{HealthResponse, HealthServices, health};
pub use otp::{ConfiguredOtpSender, Identifier, OtpConfig, OtpSender};
pub use security::AuthConfig;

/// Shared gateway state backed by real PostgreSQL, Redis, object storage,
/// auth secrets and an OTP delivery adapter.
#[derive(Clone)]
pub struct GatewayState {
    postgres: PgStore,
    redis: RedisQueues,
    blobs: Arc<dyn BlobStore>,
    auth: AuthConfig,
    otp_sender: Arc<dyn OtpSender>,
}

impl GatewayState {
    /// Connects all stores, applies forward-only migrations and keeps the
    /// supplied auth config and OTP sender.
    pub async fn connect(
        config: &StoreConfig,
        auth: AuthConfig,
        otp_sender: Arc<dyn OtpSender>,
    ) -> Result<Self, StoreError> {
        let postgres = PgStore::connect(config.database_url(), 10).await?;
        postgres.migrate().await?;
        let redis = RedisQueues::connect(config.redis_url()).await?;
        let blobs = Arc::new(MinioBlobStore::new(config.s3())?);
        Ok(Self {
            postgres,
            redis,
            blobs,
            auth,
            otp_sender,
        })
    }

    /// Builds gateway state from already connected stores, used by tests and services.
    #[must_use]
    pub fn from_parts(
        postgres: PgStore,
        redis: RedisQueues,
        blobs: Arc<dyn BlobStore>,
        auth: AuthConfig,
        otp_sender: Arc<dyn OtpSender>,
    ) -> Self {
        Self {
            postgres,
            redis,
            blobs,
            auth,
            otp_sender,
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

    /// Returns auth settings and the server HMAC helper.
    #[must_use]
    pub fn auth(&self) -> &AuthConfig {
        &self.auth
    }

    /// Returns the OTP delivery adapter.
    #[must_use]
    pub fn otp_sender(&self) -> &Arc<dyn OtpSender> {
        &self.otp_sender
    }
}

/// Builds the gateway router with all P03 REST and WebSocket routes.
pub fn build_router(state: GatewayState) -> Router {
    Router::new()
        .route("/health", get(health::health))
        .route("/v1/auth/otp", post(accounts::send_otp))
        .route("/v1/auth/verify", post(accounts::verify_otp))
        .route("/v1/auth/refresh", post(accounts::refresh_token))
        .route("/v1/accounts", post(accounts::register_account))
        .route(
            "/v1/accounts/lookup-handle",
            post(accounts::rotate_lookup_handle),
        )
        .route(
            "/v1/accounts/registration-lock",
            put(accounts::set_registration_lock).delete(accounts::delete_registration_lock),
        )
        .route("/v1/keys/count", get(accounts::count_keys))
        .route(
            "/v1/keys/{target}",
            get(accounts::fetch_keys).put(accounts::upload_keys),
        )
        .route("/v1/messages/{username}", post(relay::send_messages))
        .route("/ws", get(relay::websocket_route))
        .layer(DefaultBodyLimit::max(2 * 1024 * 1024))
        .with_state(state)
}

/// Parses the optional bind address from `SG_GATEWAY_ADDR`.
pub fn bind_addr_from_env() -> Result<String, StoreError> {
    match std::env::var("SG_GATEWAY_ADDR") {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Ok("127.0.0.1:8080".to_owned()),
    }
}
