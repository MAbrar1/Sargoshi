//! @summary Axum gateway router, shared state, auth/account/key endpoints, message relay, WebSocket, encrypted media, content-free push, device lifecycle, safety endpoints, scheduled envelopes, check-ins, signed updates and hardening layers (SG:ENG-17, SG:ENG-18, SG:ENG-19, SG:ENG-20, SG:ENG-21, SG:ENG-22, SG:ENG-23, SG:ENG-24, SG:ENG-25, SG:ENG-26).
#![forbid(unsafe_code)]

use std::sync::Arc;

use axum::Router;
use axum::extract::DefaultBodyLimit;
use axum::middleware;
use axum::routing::{delete, get, patch, post, put};
use sg_store::{BlobStore, MinioBlobStore, PgStore, RedisQueues, StoreConfig, StoreError};

pub mod account_lifecycle;
pub mod accounts;
pub mod devices;
pub mod error;
pub mod framing;
pub mod hardening;
pub mod health;
pub mod lifecycle;
pub mod logging;
pub mod media;
pub mod otp;
pub mod passkeys;
pub mod push;
pub mod relay;
pub mod safety;
pub mod scheduled;
pub mod security;
pub mod updates;

pub use account_lifecycle::{
    InactivityReport, next_inactivity_stage, run_due_account_deletions, run_inactivity_sweep,
    spawn_account_lifecycle_job,
};
pub use error::ApiError;
pub use hardening::{HardeningConfig, TokenBucketConfig};
pub use health::{HealthResponse, HealthServices, health};
pub use lifecycle::{
    ApprovalFallbackReport, GatewayClock, SystemClock, run_approval_fallback_job,
    spawn_approval_fallback_job, verify_wipe_command, wipe_command_message,
};
pub use logging::{REDACTED, REDACTED_EMAIL, RedactingWriter, scrub_secrets};
pub use media::{MAX_MEDIA_BYTES, MEDIA_CHUNK_BYTES, purge_expired_media, spawn_media_retention};
pub use otp::{ConfiguredOtpSender, Identifier, OtpConfig, OtpSender};
pub use push::{
    ApnsNotConfigured, ApnsSender, FcmSender, FcmServiceAccount, PushConfig, PushService,
    WAKE_PAYLOAD,
};
pub use safety::{BackupConfig, DEFAULT_BACKUP_FREE_QUOTA_BYTES, DEFAULT_BACKUP_PAID_QUOTA_BYTES};
pub use scheduled::{release_due_checkins, release_due_scheduled, spawn_release_worker};
pub use security::{AuthConfig, SecretString};
pub use updates::SignedUpdates;

/// Shared gateway state backed by real PostgreSQL, Redis, object storage,
/// auth secrets, OTP delivery and hardening limits.
#[derive(Clone)]
pub struct GatewayState {
    postgres: PgStore,
    redis: RedisQueues,
    blobs: Arc<dyn BlobStore>,
    auth: AuthConfig,
    otp_sender: Arc<dyn OtpSender>,
    hardening: HardeningConfig,
    push: Arc<PushService>,
    clock: Arc<dyn GatewayClock>,
    backup: BackupConfig,
    updates: Option<SignedUpdates>,
}

impl GatewayState {
    /// Connects all stores, applies forward-only migrations and keeps the
    /// supplied auth config and OTP sender with default hardening limits.
    pub async fn connect(
        config: &StoreConfig,
        auth: AuthConfig,
        otp_sender: Arc<dyn OtpSender>,
    ) -> Result<Self, StoreError> {
        let push_config = PushConfig::from_env()?;
        Self::connect_with_push(config, auth, otp_sender, &push_config).await
    }

    /// Connects all stores, applies forward-only migrations and builds the
    /// push service from the supplied push config.
    pub async fn connect_with_push(
        config: &StoreConfig,
        auth: AuthConfig,
        otp_sender: Arc<dyn OtpSender>,
        push_config: &PushConfig,
    ) -> Result<Self, StoreError> {
        let postgres = PgStore::connect(config.database_url(), 10).await?;
        postgres.migrate().await?;
        let redis = RedisQueues::connect(config.redis_url()).await?;
        let blobs = Arc::new(MinioBlobStore::new(config.s3())?);
        let push = Arc::new(PushService::from_config(push_config, redis.clone())?);
        Ok(Self {
            postgres,
            redis,
            blobs,
            auth,
            otp_sender,
            hardening: HardeningConfig::default(),
            push,
            clock: Arc::new(SystemClock),
            backup: BackupConfig::default(),
            updates: None,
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
        let push = Arc::new(PushService::new(
            redis.clone(),
            None,
            Arc::new(ApnsNotConfigured),
        ));
        Self {
            postgres,
            redis,
            blobs,
            auth,
            otp_sender,
            hardening: HardeningConfig::default(),
            push,
            clock: Arc::new(SystemClock),
            backup: BackupConfig::default(),
            updates: None,
        }
    }

    /// Replaces the backup quota configuration used for account blob storage.
    #[must_use]
    pub fn with_backup_config(mut self, backup: BackupConfig) -> Self {
        self.backup = backup;
        self
    }

    /// Returns the backup quota configuration.
    #[must_use]
    pub fn backup_config(&self) -> &BackupConfig {
        &self.backup
    }

    /// Installs verified signed update and bridge documents (optional).
    #[must_use]
    pub fn with_updates(mut self, updates: Option<SignedUpdates>) -> Self {
        self.updates = updates;
        self
    }

    /// Returns verified signed update and bridge documents when configured.
    #[must_use]
    pub fn updates(&self) -> Option<&SignedUpdates> {
        self.updates.as_ref()
    }

    /// Replaces the clock used for approval, contact-link and wipe timing.
    #[must_use]
    pub fn with_clock(mut self, clock: Arc<dyn GatewayClock>) -> Self {
        self.clock = clock;
        self
    }

    /// Returns the clock used for lifecycle timing.
    #[must_use]
    pub fn clock(&self) -> &Arc<dyn GatewayClock> {
        &self.clock
    }

    /// Replaces the push service, used by tests with local HTTP doubles.
    #[must_use]
    pub fn with_push(mut self, push: Arc<PushService>) -> Self {
        self.push = push;
        self
    }

    /// Returns the push wake-up service.
    #[must_use]
    pub fn push(&self) -> &Arc<PushService> {
        &self.push
    }

    /// Replaces the hardening limits read from the environment at startup.
    #[must_use]
    pub fn with_hardening(mut self, hardening: HardeningConfig) -> Self {
        self.hardening = hardening;
        self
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

    /// Returns the effective hardening limits.
    #[must_use]
    pub fn hardening(&self) -> &HardeningConfig {
        &self.hardening
    }
}

/// Builds the gateway router with all P03 REST and WebSocket routes, per-route
/// request body limits, IP/account/device token buckets and redacted request logs.
pub fn build_router(state: GatewayState) -> Router {
    let hardening = state.hardening().clone();
    let auth_routes = Router::new()
        .route("/v1/auth/otp", post(accounts::send_otp))
        .route("/v1/auth/verify", post(accounts::verify_otp))
        .route("/v1/auth/recovery", post(accounts::recovery_sign_in))
        .route("/v1/auth/passkey/options", post(passkeys::sign_in_options))
        .route("/v1/auth/passkey/verify", post(passkeys::sign_in_verify))
        .route("/v1/auth/refresh", post(accounts::refresh_token))
        .layer(DefaultBodyLimit::max(hardening.auth_body_limit()));
    let account_routes = Router::new()
        .route(
            "/v1/accounts",
            post(accounts::register_account).delete(safety::delete_account),
        )
        .layer(DefaultBodyLimit::max(hardening.account_body_limit()));
    let small_routes = Router::new()
        .route(
            "/v1/accounts/deletion",
            post(account_lifecycle::request_account_deletion)
                .delete(account_lifecycle::cancel_account_deletion)
                .get(account_lifecycle::get_account_deletion),
        )
        .route(
            "/v1/accounts/export",
            get(account_lifecycle::export_account),
        )
        .route(
            "/v1/accounts/inactive",
            get(account_lifecycle::get_inactive_settings)
                .put(account_lifecycle::set_inactive_settings),
        )
        .route(
            "/v1/accounts/inactive/keep-alive",
            post(account_lifecycle::inactive_keep_alive),
        )
        .route(
            "/v1/accounts/alerts",
            get(account_lifecycle::list_account_alerts),
        )
        .route(
            "/v1/accounts/alerts/{id}/ack",
            post(account_lifecycle::ack_account_alert),
        )
        .route(
            "/v1/accounts/lookup-handle",
            post(accounts::rotate_lookup_handle),
        )
        .route("/v1/accounts/age-band", put(safety::set_age_band))
        .route(
            "/v1/accounts/username",
            get(accounts::check_username).put(accounts::change_username),
        )
        .route(
            "/v1/accounts/registration-lock",
            get(accounts::get_registration_lock)
                .put(accounts::set_registration_lock)
                .delete(accounts::delete_registration_lock),
        )
        .route("/v1/accounts/recovery-key", put(accounts::set_recovery_key))
        .route("/v1/scheduled/{id}", delete(scheduled::cancel_schedule))
        .route(
            "/v1/checkins/{id}/heartbeat",
            post(scheduled::heartbeat_checkin),
        )
        .route("/v1/checkins/{id}", delete(scheduled::cancel_checkin))
        .layer(DefaultBodyLimit::max(hardening.small_body_limit()));
    let key_routes = Router::new()
        .route("/v1/keys/count", get(accounts::count_keys))
        .route(
            "/v1/keys/{target}",
            get(accounts::fetch_keys).put(accounts::upload_keys),
        )
        .layer(DefaultBodyLimit::max(hardening.account_body_limit()));
    let relay_routes = Router::new()
        .route("/v1/messages/{username}", post(relay::send_messages))
        .route("/ws", get(relay::websocket_route))
        .layer(DefaultBodyLimit::max(hardening.relay_body_limit()));
    let media_init_routes = Router::new()
        .route("/v1/media", post(media::init_media))
        .layer(DefaultBodyLimit::max(hardening.small_body_limit()));
    let media_chunk_routes = Router::new()
        .route("/v1/media/{id}/chunks/{index}", put(media::upload_chunk))
        .layer(DefaultBodyLimit::max(MEDIA_CHUNK_BYTES));
    let media_routes = Router::new()
        .route("/v1/media/{id}/complete", post(media::complete_media))
        .route("/v1/media/{id}/status", get(media::media_status))
        .route("/v1/media/{id}/reference", post(media::reference_media))
        .route(
            "/v1/media/{id}",
            get(media::download_media).delete(media::delete_media),
        )
        .layer(DefaultBodyLimit::max(hardening.small_body_limit()));
    let push_routes = Router::new()
        .route("/v1/push/token", post(push::register_push_token))
        .layer(DefaultBodyLimit::max(hardening.small_body_limit()));
    let time_routes = Router::new()
        .route(
            "/v1/messages/{username}/scheduled",
            post(scheduled::create_schedule),
        )
        .route("/v1/checkins", post(scheduled::create_checkin))
        .layer(DefaultBodyLimit::max(hardening.relay_body_limit()));
    let update_routes = Router::new()
        .route("/v1/updates/manifest", get(updates::get_manifest))
        .route("/v1/bridges", get(updates::get_bridges));
    let safety_routes = Router::new()
        .route("/v1/reports", post(safety::create_report))
        .route("/v1/appeals", post(safety::create_appeal))
        .layer(DefaultBodyLimit::max(hardening.relay_body_limit()));
    let backup_list_routes = Router::new()
        .route("/v1/backup/blobs", get(safety::list_backup_blobs))
        .layer(DefaultBodyLimit::max(hardening.small_body_limit()));
    let backup_blob_routes = Router::new()
        .route(
            "/v1/backup/blobs/{id}",
            put(safety::put_backup_blob)
                .get(safety::get_backup_blob)
                .head(safety::head_backup_blob)
                .delete(safety::delete_backup_blob),
        )
        .layer(DefaultBodyLimit::max(hardening.relay_body_limit()));
    let passkey_routes = Router::new()
        .route(
            "/v1/accounts/passkeys/options",
            post(passkeys::registration_options),
        )
        .route(
            "/v1/accounts/passkeys",
            get(passkeys::list_passkeys).post(passkeys::register_passkey),
        )
        .route(
            "/v1/accounts/passkeys/{id}",
            delete(passkeys::remove_passkey),
        )
        .route(
            "/v1/accounts/passkeys/{id}/test/options",
            post(passkeys::test_options),
        )
        .route(
            "/v1/accounts/passkeys/{id}/test",
            post(passkeys::test_verify),
        )
        .layer(DefaultBodyLimit::max(hardening.account_body_limit()));
    let lifecycle_bundle_routes = Router::new()
        .route(
            "/v1/devices/link-requests",
            post(lifecycle::create_link_request),
        )
        .route(
            "/v1/devices/link-requests/{id}/fallback",
            post(lifecycle::fallback_link_request),
        )
        .layer(DefaultBodyLimit::max(hardening.account_body_limit()));
    let lifecycle_routes = Router::new()
        .route(
            "/v1/devices/link-requests/{id}/poll",
            post(lifecycle::poll_link_request),
        )
        .route(
            "/v1/devices/approvals",
            get(lifecycle::list_pending_approvals),
        )
        .route(
            "/v1/devices/approvals/{id}/decision",
            post(lifecycle::decide_approval),
        )
        .route(
            "/v1/accounts/contact-link",
            get(lifecycle::get_contact_link)
                .post(lifecycle::rotate_contact_link)
                .delete(lifecycle::revoke_contact_link),
        )
        .route("/v1/contacts/{token}", get(lifecycle::resolve_contact_link))
        .route(
            "/v1/profiles/{username}",
            get(lifecycle::public_profile_preview),
        )
        .route(
            "/v1/accounts/burners",
            get(lifecycle::list_burner_usernames).post(lifecycle::create_burner_username),
        )
        .route(
            "/v1/accounts/burners/{username}",
            delete(lifecycle::revoke_burner_username),
        )
        .route("/v1/devices", get(devices::list_devices))
        .route(
            "/v1/devices/{id}",
            patch(devices::rename_device).delete(devices::revoke_device),
        )
        .route(
            "/v1/devices/{id}/wipe",
            post(lifecycle::request_remote_wipe),
        )
        .route("/v1/devices/me/wipe", get(lifecycle::get_my_wipe))
        .route(
            "/v1/devices/wipe/{id}/ack",
            post(lifecycle::acknowledge_wipe),
        )
        .route(
            "/v1/devices/wipe/{id}/undo",
            post(lifecycle::undo_remote_wipe),
        )
        .layer(DefaultBodyLimit::max(hardening.small_body_limit()));

    Router::new()
        .route("/health", get(health::health))
        .merge(auth_routes)
        .merge(account_routes)
        .merge(small_routes)
        .merge(key_routes)
        .merge(relay_routes)
        .merge(media_init_routes)
        .merge(media_chunk_routes)
        .merge(media_routes)
        .merge(time_routes)
        .merge(update_routes)
        .merge(push_routes)
        .merge(safety_routes)
        .merge(backup_list_routes)
        .merge(backup_blob_routes)
        .merge(passkey_routes)
        .merge(lifecycle_bundle_routes)
        .merge(lifecycle_routes)
        .layer(middleware::from_fn_with_state(
            state.clone(),
            security::ip_token_bucket,
        ))
        .layer(middleware::from_fn(logging::request_log))
        .with_state(state)
}

/// Parses the optional bind address from `SG_GATEWAY_ADDR`.
pub fn bind_addr_from_env() -> Result<String, StoreError> {
    match std::env::var("SG_GATEWAY_ADDR") {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Ok("127.0.0.1:8080".to_owned()),
    }
}
