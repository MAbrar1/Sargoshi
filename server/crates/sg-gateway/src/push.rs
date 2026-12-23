//! @summary Content-free push wake-ups: FCM HTTP v1 sender from a service-account file, fixed payload, 2-second per-device coalescing, APNs sender trait and push-token registration (SG:ENG-23).
use std::fmt;
use std::pin::Pin;
use std::sync::Arc;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

use axum::Json;
use axum::extract::State;
use axum::http::StatusCode;
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::{STANDARD, URL_SAFE_NO_PAD};
use ring::rand::SystemRandom;
use ring::signature::{RSA_PKCS1_SHA256, RsaKeyPair};
use serde::Deserialize;
use serde_json::Value;
use sg_store::{RedisQueues, StoreError};
use tokio::sync::Mutex;
use zeroize::Zeroizing;

use crate::GatewayState;
use crate::error::ApiError;
use crate::security::{AuthConfig, SecretString, authenticate, enforce_rate_limit, hex_encode};

/// Fixed content-free wake payload delivered to every app instance.
///
/// FCM HTTP v1 requires string values in `data`, so the numeric version is sent
/// as `"1"`; the logical content stays `{"v":1,"t":"wake"}`.
pub const WAKE_PAYLOAD: &str = r#"{"v":"1","t":"wake"}"#;
/// Per-device coalescing window in milliseconds (at most one wake per 2 s).
pub const COALESCE_WINDOW_MS: u64 = 2_000;
/// OAuth scope for FCM HTTP v1.
const FCM_SCOPE: &str = "https://www.googleapis.com/auth/firebase.messaging";
/// Default Google OAuth token endpoint.
const DEFAULT_TOKEN_URI: &str = "https://oauth2.googleapis.com/token";
/// Default FCM HTTP v1 base URL.
const DEFAULT_FCM_API_BASE: &str = "https://fcm.googleapis.com";
const PUSH_HTTP_TIMEOUT: Duration = Duration::from_secs(10);

/// Error from a push sender. Messages never contain device tokens or payloads.
#[derive(Debug)]
pub enum PushError {
    /// The configured push settings are invalid.
    InvalidConfig(&'static str),
    /// FCM is not configured on this gateway.
    NotConfigured,
    /// APNs has no configured transport on this gateway.
    ApnsNotConfigured,
    /// Obtaining an OAuth access token failed.
    Token,
    /// Delivering the wake-up failed.
    Delivery,
}

impl fmt::Display for PushError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::InvalidConfig(name) => write!(formatter, "invalid push configuration for {name}"),
            Self::NotConfigured => formatter.write_str("push sender is not configured"),
            Self::ApnsNotConfigured => formatter.write_str("apns sender is not configured"),
            Self::Token => formatter.write_str("fcm access token request failed"),
            Self::Delivery => formatter.write_str("push wake-up delivery failed"),
        }
    }
}

impl std::error::Error for PushError {}

/// Result of one wake-up request after coalescing.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PushOutcome {
    /// The wake-up was sent to the platform.
    Sent,
    /// A wake-up for this device was sent inside the coalescing window.
    Coalesced,
}

/// APNs wake-up carrier. The iOS transport arrives with the Apple client
/// phase (P21B); the default implementation reports `ApnsNotConfigured`
/// honestly until credentials and signing are supplied.
pub trait ApnsSender: Send + Sync {
    /// Returns true when an APNs transport is configured.
    fn is_configured(&self) -> bool {
        false
    }

    /// Sends one content-free wake-up to an APNs device token.
    fn send_wake<'a>(
        &'a self,
        device_token: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), PushError>> + Send + 'a>>;
}

/// Default APNs implementation that is not configured.
#[derive(Debug, Default)]
pub struct ApnsNotConfigured;

impl ApnsSender for ApnsNotConfigured {
    fn send_wake<'a>(
        &'a self,
        _device_token: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), PushError>> + Send + 'a>> {
        Box::pin(async move { Err(PushError::ApnsNotConfigured) })
    }
}

/// Push settings read from the environment.
///
/// `SG_FCM_SERVICE_ACCOUNT_PATH` points to the Firebase service-account JSON
/// file. When it is absent or empty the FCM sender stays disabled so local
/// development and tests keep working without Google credentials.
#[derive(Debug, Clone, Default)]
pub struct PushConfig {
    service_account_path: Option<String>,
}

impl PushConfig {
    /// Builds config from an explicit path, used by tests and the binary.
    #[must_use]
    pub fn new(service_account_path: Option<String>) -> Self {
        Self {
            service_account_path,
        }
    }

    /// Reads push settings from the environment only.
    pub fn from_env() -> Result<Self, StoreError> {
        let path = std::env::var("SG_FCM_SERVICE_ACCOUNT_PATH")
            .ok()
            .filter(|value| !value.trim().is_empty());
        Ok(Self {
            service_account_path: path,
        })
    }

    /// Returns the configured service-account file path.
    #[must_use]
    pub fn service_account_path(&self) -> Option<&str> {
        self.service_account_path.as_deref()
    }
}

/// Parsed Firebase service-account settings. The private key is zeroized on
/// drop and never appears in `Debug`.
pub struct FcmServiceAccount {
    client_email: String,
    project_id: String,
    token_uri: String,
    private_key_der: Zeroizing<Vec<u8>>,
}

impl fmt::Debug for FcmServiceAccount {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("FcmServiceAccount")
            .field("client_email", &self.client_email)
            .field("project_id", &self.project_id)
            .field("token_uri", &self.token_uri)
            .field("private_key_der", &"<redacted>")
            .finish()
    }
}

impl FcmServiceAccount {
    /// Reads and validates a service-account JSON file.
    pub fn from_file(path: &str) -> Result<Self, PushError> {
        let text = std::fs::read_to_string(path)
            .map_err(|_| PushError::InvalidConfig("SG_FCM_SERVICE_ACCOUNT_PATH"))?;
        Self::from_json(&text)
    }

    /// Parses a service-account JSON document.
    pub fn from_json(text: &str) -> Result<Self, PushError> {
        let value: Value =
            serde_json::from_str(text).map_err(|_| PushError::InvalidConfig("service_account"))?;
        if value.get("type").and_then(Value::as_str) != Some("service_account") {
            return Err(PushError::InvalidConfig("service_account_type"));
        }
        let client_email = required_string(&value, "client_email")?;
        let project_id = required_string(&value, "project_id")?;
        let private_key = required_string(&value, "private_key")?;
        let token_uri = value
            .get("token_uri")
            .and_then(Value::as_str)
            .filter(|uri| !uri.trim().is_empty())
            .map_or_else(|| DEFAULT_TOKEN_URI.to_owned(), ToOwned::to_owned);
        if !valid_endpoint(&token_uri) {
            return Err(PushError::InvalidConfig("token_uri"));
        }
        let private_key_der = Zeroizing::new(decode_pkcs8_pem(&private_key)?);
        Ok(Self {
            client_email,
            project_id,
            token_uri,
            private_key_der,
        })
    }

    /// Returns the OAuth client email for this service account.
    #[must_use]
    pub fn client_email(&self) -> &str {
        &self.client_email
    }

    /// Returns the Firebase project id.
    #[must_use]
    pub fn project_id(&self) -> &str {
        &self.project_id
    }

    /// Returns the OAuth token endpoint.
    #[must_use]
    pub fn token_uri(&self) -> &str {
        &self.token_uri
    }
}

struct CachedToken {
    token: SecretString,
    expires_at: Instant,
}

/// Real FCM HTTP v1 sender. It exchanges a signed RS256 JWT for an OAuth
/// access token, caches it, and posts the fixed wake payload to
/// `https://fcm.googleapis.com/v1/projects/{project_id}/messages:send`.
pub struct FcmSender {
    account: FcmServiceAccount,
    key_pair: RsaKeyPair,
    rng: SystemRandom,
    http: reqwest::Client,
    token_uri: String,
    api_base: String,
    cached_token: Mutex<Option<CachedToken>>,
}

impl FcmSender {
    /// Builds an FCM sender with Google's production endpoints.
    pub fn new(account: FcmServiceAccount) -> Result<Self, PushError> {
        let token_uri = account.token_uri.clone();
        Self::with_endpoints(account, token_uri, DEFAULT_FCM_API_BASE.to_owned())
    }

    /// Builds an FCM sender with explicit token and API endpoints, used by
    /// tests against a local HTTP test double.
    pub fn with_endpoints(
        account: FcmServiceAccount,
        token_uri: String,
        api_base: String,
    ) -> Result<Self, PushError> {
        if !valid_endpoint(&token_uri) {
            return Err(PushError::InvalidConfig("token_uri"));
        }
        if !valid_endpoint(&api_base) {
            return Err(PushError::InvalidConfig("fcm_api_base"));
        }
        let key_pair = RsaKeyPair::from_pkcs8(&account.private_key_der)
            .map_err(|_| PushError::InvalidConfig("private_key"))?;
        let http = reqwest::Client::builder()
            .timeout(PUSH_HTTP_TIMEOUT)
            .build()
            .map_err(|_| PushError::InvalidConfig("http_client"))?;
        Ok(Self {
            account,
            key_pair,
            rng: SystemRandom::new(),
            http,
            token_uri,
            api_base,
            cached_token: Mutex::new(None),
        })
    }

    /// Returns the fixed wake payload bytes.
    #[must_use]
    pub fn wake_payload() -> &'static [u8] {
        WAKE_PAYLOAD.as_bytes()
    }

    /// Builds the FCM HTTP v1 JSON body for one wake-up. The `data` object is
    /// the same fixed payload bytes for every message and device.
    pub fn wake_body(device_token: &str) -> Result<String, PushError> {
        let escaped =
            serde_json::to_string(device_token).map_err(|_| PushError::InvalidConfig("token"))?;
        Ok(format!(
            r#"{{"message":{{"token":{escaped},"data":{WAKE_PAYLOAD},"android":{{"priority":"high"}}}}}}"#
        ))
    }

    /// Sends one wake-up to a single FCM registration token.
    pub async fn send_wake(&self, device_token: &str) -> Result<(), PushError> {
        if device_token.is_empty() || device_token.len() > 4096 {
            return Err(PushError::InvalidConfig("token"));
        }
        let access = self.access_token().await?;
        let body = Self::wake_body(device_token)?;
        let url = format!(
            "{}/v1/projects/{}/messages:send",
            self.api_base.trim_end_matches('/'),
            self.account.project_id
        );
        let response = self
            .http
            .post(url)
            .bearer_auth(access.expose())
            .header("content-type", "application/json")
            .body(body)
            .send()
            .await
            .map_err(|_| PushError::Delivery)?;
        if response.status().is_success() {
            Ok(())
        } else {
            Err(PushError::Delivery)
        }
    }

    fn build_jwt(&self, now_secs: u64) -> Result<String, PushError> {
        let header = URL_SAFE_NO_PAD.encode(br#"{"alg":"RS256","typ":"JWT"}"#);
        let claims = serde_json::json!({
            "iss": self.account.client_email,
            "scope": FCM_SCOPE,
            "aud": self.token_uri,
            "iat": now_secs,
            "exp": now_secs.saturating_add(3_600),
        });
        let claims_bytes = serde_json::to_vec(&claims).map_err(|_| PushError::Token)?;
        let signing_input = format!("{header}.{}", URL_SAFE_NO_PAD.encode(claims_bytes));
        let mut signature = vec![0_u8; self.key_pair.public().modulus_len()];
        self.key_pair
            .sign(
                &RSA_PKCS1_SHA256,
                &self.rng,
                signing_input.as_bytes(),
                &mut signature,
            )
            .map_err(|_| PushError::Token)?;
        Ok(format!(
            "{signing_input}.{}",
            URL_SAFE_NO_PAD.encode(signature)
        ))
    }

    async fn access_token(&self) -> Result<SecretString, PushError> {
        {
            let cached = self.cached_token.lock().await;
            if let Some(entry) = cached.as_ref()
                && entry.expires_at > Instant::now() + Duration::from_secs(30)
            {
                return Ok(SecretString::new(entry.token.expose().to_owned()));
            }
        }
        let now = now_secs()?;
        let jwt = self.build_jwt(now)?;
        let body =
            format!("grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion={jwt}");
        let response = self
            .http
            .post(&self.token_uri)
            .header("content-type", "application/x-www-form-urlencoded")
            .body(body)
            .send()
            .await
            .map_err(|_| PushError::Token)?;
        if !response.status().is_success() {
            return Err(PushError::Token);
        }
        let parsed: Value = response.json().await.map_err(|_| PushError::Token)?;
        let token = parsed
            .get("access_token")
            .and_then(Value::as_str)
            .filter(|value| !value.is_empty())
            .ok_or(PushError::Token)?;
        let expires_in = parsed
            .get("expires_in")
            .and_then(Value::as_u64)
            .unwrap_or(3_600)
            .clamp(60, 3_600);
        let secret = SecretString::new(token.to_owned());
        let mut cached = self.cached_token.lock().await;
        *cached = Some(CachedToken {
            token: SecretString::new(secret.expose().to_owned()),
            expires_at: Instant::now() + Duration::from_secs(expires_in),
        });
        Ok(secret)
    }
}

/// Coordinates coalescing, FCM delivery and the APNs trait.
pub struct PushService {
    redis: RedisQueues,
    fcm: Option<Arc<FcmSender>>,
    apns: Arc<dyn ApnsSender>,
    window_ms: u64,
}

impl PushService {
    /// Builds a push service from its components.
    #[must_use]
    pub fn new(redis: RedisQueues, fcm: Option<FcmSender>, apns: Arc<dyn ApnsSender>) -> Self {
        Self {
            redis,
            fcm: fcm.map(Arc::new),
            apns,
            window_ms: COALESCE_WINDOW_MS,
        }
    }

    /// Builds the service from environment config. A missing service-account
    /// path leaves FCM disabled; an invalid file fails startup.
    pub fn from_config(config: &PushConfig, redis: RedisQueues) -> Result<Self, StoreError> {
        let fcm = match config.service_account_path() {
            Some(path) => {
                let account = FcmServiceAccount::from_file(path)
                    .map_err(|_| StoreError::InvalidConfig("SG_FCM_SERVICE_ACCOUNT_PATH"))?;
                Some(
                    FcmSender::new(account)
                        .map_err(|_| StoreError::InvalidConfig("SG_FCM_SERVICE_ACCOUNT_PATH"))?,
                )
            }
            None => None,
        };
        Ok(Self {
            redis,
            fcm: fcm.map(Arc::new),
            apns: Arc::new(ApnsNotConfigured),
            window_ms: COALESCE_WINDOW_MS,
        })
    }

    /// Replaces the coalescing window; used by tests with short windows.
    #[must_use]
    pub fn with_window_ms(mut self, window_ms: u64) -> Self {
        self.window_ms = window_ms;
        self
    }

    /// Replaces the APNs sender implementation.
    #[must_use]
    pub fn with_apns(mut self, apns: Arc<dyn ApnsSender>) -> Self {
        self.apns = apns;
        self
    }

    /// Returns true when at least one platform transport is configured.
    #[must_use]
    pub fn is_enabled(&self) -> bool {
        self.fcm.is_some() || self.apns.is_configured()
    }

    /// Sends at most one wake-up per device inside the coalescing window.
    pub async fn send_wake(
        &self,
        device_id: &str,
        platform: &str,
        device_token: &str,
    ) -> Result<PushOutcome, PushError> {
        match platform {
            "android" if self.fcm.is_none() => return Err(PushError::NotConfigured),
            "ios" if !self.apns.is_configured() => return Err(PushError::ApnsNotConfigured),
            "android" | "ios" => {}
            _ => return Err(PushError::InvalidConfig("platform")),
        }
        if device_id.is_empty()
            || device_id.len() > 64
            || !device_id
                .bytes()
                .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
        {
            return Err(PushError::InvalidConfig("device_id"));
        }
        let key = format!("push:cd:{device_id}");
        let acquired = self
            .redis
            .set_if_absent(&key, self.window_ms, "1")
            .await
            .map_err(|_| PushError::Delivery)?;
        if !acquired {
            return Ok(PushOutcome::Coalesced);
        }
        match platform {
            "android" => {
                let fcm = self.fcm.as_ref().ok_or(PushError::NotConfigured)?;
                fcm.send_wake(device_token).await?;
            }
            "ios" => self.apns.send_wake(device_token).await?,
            _ => return Err(PushError::InvalidConfig("platform")),
        }
        Ok(PushOutcome::Sent)
    }
}

/// Request body for `POST /v1/push/token`.
#[derive(Deserialize)]
pub struct PushTokenRequest {
    /// `android` for FCM or `ios` for APNs.
    pub platform: String,
    /// Opaque platform registration token.
    pub token: String,
}

/// `POST /v1/push/token`: stores or replaces the authenticated device's push
/// token for one platform. The write is an idempotent upsert and rate limited.
pub async fn register_push_token(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<PushTokenRequest>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:push:token:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        30,
        60,
    )
    .await?;
    if !matches!(request.platform.as_str(), "android" | "ios") {
        return Err(ApiError::BadRequest("invalid_platform"));
    }
    let token = request.token.trim();
    if !(8..=4096).contains(&token.len())
        || token
            .chars()
            .any(|ch| ch.is_control() || ch.is_whitespace())
    {
        return Err(ApiError::BadRequest("invalid_push_token"));
    }
    sqlx::query(
        "INSERT INTO push_tokens (device_id, platform, token) VALUES ($1::uuid, $2, $3) \
         ON CONFLICT (device_id, platform) DO UPDATE SET token = EXCLUDED.token",
    )
    .bind(&auth.device_id)
    .bind(&request.platform)
    .bind(token)
    .execute(state.postgres().pool())
    .await?;
    Ok(StatusCode::NO_CONTENT)
}

fn required_string(value: &Value, field: &'static str) -> Result<String, PushError> {
    value
        .get(field)
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|text| !text.is_empty())
        .map(ToOwned::to_owned)
        .ok_or(PushError::InvalidConfig(field))
}

fn valid_endpoint(url: &str) -> bool {
    url.starts_with("https://")
        || url.starts_with("http://127.0.0.1:")
        || url.starts_with("http://localhost:")
}

fn decode_pkcs8_pem(pem: &str) -> Result<Vec<u8>, PushError> {
    let mut body = String::new();
    let mut inside = false;
    for line in pem.lines() {
        let line = line.trim();
        if line == "-----BEGIN PRIVATE KEY-----" {
            inside = true;
            continue;
        }
        if line == "-----END PRIVATE KEY-----" {
            break;
        }
        if inside {
            body.push_str(line);
        }
    }
    if body.is_empty() {
        return Err(PushError::InvalidConfig("private_key"));
    }
    STANDARD
        .decode(body)
        .map_err(|_| PushError::InvalidConfig("private_key"))
}

fn now_secs() -> Result<u64, PushError> {
    let duration = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|_| PushError::Token)?;
    Ok(duration.as_secs())
}
