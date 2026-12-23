//! @summary Gateway authentication config, opaque token helpers, Argon2id lock hashing, redacted secret values and token-bucket limits by IP, account and device (SG:ENG-18, SG:ENG-19, SG:ENG-21).
use std::fmt;
use std::net::{IpAddr, SocketAddr};

use argon2::Argon2;
use argon2::password_hash::phc::PasswordHash;
use argon2::password_hash::{PasswordHasher, PasswordVerifier};
use axum::extract::{ConnectInfo, FromRequestParts, Request, State};
use axum::http::header::AUTHORIZATION;
use axum::http::request::Parts;
use axum::middleware::Next;
use axum::response::{IntoResponse, Response};
use base64::Engine;
use base64::engine::general_purpose::URL_SAFE_NO_PAD;
use hmac::{Hmac, KeyInit, Mac};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;
use zeroize::{Zeroize, Zeroizing};

use crate::GatewayState;
use crate::error::ApiError;
use crate::hardening::TokenBucketConfig;

type HmacSha256 = Hmac<Sha256>;

/// Lifetime of an access token in seconds (15 minutes).
pub const ACCESS_TOKEN_TTL_SECS: u64 = 15 * 60;
/// Lifetime of a refresh token in days (30 days).
pub const REFRESH_TOKEN_TTL_DAYS: u64 = 30;
/// Lifetime of an OTP challenge in minutes (5 minutes).
pub const OTP_TTL_MINUTES: u64 = 5;
/// Lifetime of a registration token in minutes.
pub const REGISTRATION_TOKEN_TTL_MINUTES: u64 = 15;

/// Server secret and token settings. The HMAC key never appears in `Debug`,
/// is zeroized on drop and implements no `Display`.
///
/// ```compile_fail
/// use sg_gateway::security::AuthConfig;
/// let config = AuthConfig::new([1_u8; 32], [2_u8; 32]);
/// let _ = format!("{config}");
/// ```
#[derive(Clone)]
pub struct AuthConfig {
    hmac_key: Zeroizing<[u8; 32]>,
    otp_pepper: Zeroizing<[u8; 32]>,
}

impl AuthConfig {
    /// Builds config from explicit 32-byte HMAC key material.
    #[must_use]
    pub fn new(hmac_key: [u8; 32], otp_pepper: [u8; 32]) -> Self {
        Self {
            hmac_key: Zeroizing::new(hmac_key),
            otp_pepper: Zeroizing::new(otp_pepper),
        }
    }

    /// Reads auth secrets from the environment.
    ///
    /// Required variables: `SG_AUTH_HMAC_SECRET` and `SG_OTP_PEPPER`, each at
    /// least 32 characters. Their UTF-8 bytes are hashed with SHA-256 to get
    /// fixed 32-byte keys.
    pub fn from_env() -> Result<Self, sg_store::StoreError> {
        let hmac = required_secret("SG_AUTH_HMAC_SECRET")?;
        let pepper = required_secret("SG_OTP_PEPPER")?;
        Ok(Self::new(hash_bytes(&hmac), hash_bytes(&pepper)))
    }

    /// Computes HMAC-SHA256 with the auth key over `context || 0x00 || data`.
    #[must_use]
    pub fn mac(&self, context: &[u8], data: &[u8]) -> [u8; 32] {
        mac_with_key(&self.hmac_key, context, data)
    }

    /// Computes the OTP HMAC with the separate OTP pepper.
    #[must_use]
    pub fn otp_mac(&self, context: &[u8], data: &[u8]) -> [u8; 32] {
        mac_with_key(&self.otp_pepper, context, data)
    }

    /// Hashes an opaque high-entropy token with SHA-256 for storage.
    #[must_use]
    pub fn hash_token(token: &str) -> [u8; 32] {
        hash_bytes(token.as_bytes())
    }

    /// Generates a random opaque token with a short prefix.
    pub fn new_token(prefix: &str) -> Result<String, ApiError> {
        let mut bytes = [0_u8; 32];
        getrandom::fill(&mut bytes).map_err(|_| ApiError::Internal)?;
        Ok(format!("{prefix}_{}", URL_SAFE_NO_PAD.encode(bytes)))
    }

    /// Constant-time comparison of two byte strings.
    #[must_use]
    pub fn constant_time_eq(left: &[u8], right: &[u8]) -> bool {
        left.len() == right.len() && bool::from(left.ct_eq(right))
    }

    /// Hashes a client registration lock secret with Argon2id using OWASP
    /// minimum parameters. It returns a PHC string with parameters and salt.
    pub fn hash_registration_lock(secret: &str) -> Result<String, ApiError> {
        if secret.len() < 6 || secret.len() > 256 {
            return Err(ApiError::BadRequest("weak_registration_lock"));
        }
        let argon = Argon2::default();
        let hash = argon
            .hash_password(secret.as_bytes())
            .map_err(|_| ApiError::Internal)?;
        Ok(hash.to_string())
    }

    /// Verifies a registration lock secret against a stored Argon2id PHC
    /// string in constant-time inside the Argon2 verifier.
    #[must_use]
    pub fn verify_registration_lock(secret: &str, stored_phc: &str) -> bool {
        let Ok(parsed) = PasswordHash::new(stored_phc) else {
            return false;
        };
        Argon2::default()
            .verify_password(secret.as_bytes(), &parsed)
            .is_ok()
    }
}

impl fmt::Debug for AuthConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("AuthConfig")
            .field("hmac_key", &"<redacted>")
            .field("otp_pepper", &"<redacted>")
            .finish()
    }
}

/// Secret text value such as a bearer token, one-time code or lock secret.
///
/// Its `Debug` output is redacted, it zeroizes its memory on drop and it has
/// no `Display` implementation. Serialization is transparent for JSON API
/// payloads and never used for logs.
///
/// ```
/// use sg_gateway::security::SecretString;
/// let secret = SecretString::new("at_example-token-value-0001");
/// assert_eq!(format!("{secret:?}"), "<redacted>");
/// assert_eq!(secret.expose(), "at_example-token-value-0001");
/// ```
///
/// Formatting with `Display` does not compile:
///
/// ```compile_fail
/// use sg_gateway::security::SecretString;
/// let secret = SecretString::new("at_example-token-value-0001");
/// let _ = format!("{secret}");
/// ```
#[derive(Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(transparent)]
pub struct SecretString(String);

impl SecretString {
    /// Wraps a secret value.
    #[must_use]
    pub fn new(value: impl Into<String>) -> Self {
        Self(value.into())
    }

    /// Borrows the secret value for validation, hashing or sending.
    #[must_use]
    pub fn expose(&self) -> &str {
        &self.0
    }
}

impl fmt::Debug for SecretString {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str("<redacted>")
    }
}

impl Drop for SecretString {
    fn drop(&mut self) {
        self.0.zeroize();
    }
}

/// Authenticated caller context bound to one account and device.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AuthContext {
    /// Stable account UUID as text.
    pub account_id: String,
    /// Device UUID as text.
    pub device_id: String,
}

/// Extracted client IP address from the TCP connection.
#[derive(Debug, Clone, Copy)]
pub struct ClientIp(pub Option<IpAddr>);

impl<S: Send + Sync> FromRequestParts<S> for ClientIp {
    type Rejection = std::convert::Infallible;

    async fn from_request_parts(parts: &mut Parts, _state: &S) -> Result<Self, Self::Rejection> {
        let ip = parts
            .extensions
            .get::<ConnectInfo<SocketAddr>>()
            .map(|connect| connect.0.ip());
        Ok(Self(ip))
    }
}

/// Authenticates a bearer access token from the Authorization header.
pub async fn authenticate(state: &GatewayState, parts: &Parts) -> Result<AuthContext, ApiError> {
    let header = parts
        .headers
        .get(AUTHORIZATION)
        .and_then(|value| value.to_str().ok())
        .ok_or(ApiError::Unauthorized)?;
    let token = header
        .strip_prefix("Bearer ")
        .map(str::trim)
        .filter(|value| !value.is_empty() && value.len() <= 256)
        .ok_or(ApiError::Unauthorized)?;
    let hash = AuthConfig::hash_token(token);
    let row = sqlx::query_as::<_, (String, String)>(
        "SELECT t.device_id::text, d.account_id::text \
         FROM access_tokens t \
         JOIN devices d ON d.id = t.device_id \
         JOIN accounts a ON a.id = d.account_id \
         WHERE t.hash = $1 AND t.revoked_at IS NULL AND t.expires_at > now() \
           AND d.revoked_at IS NULL AND d.approved_at IS NOT NULL AND a.deleted_at IS NULL",
    )
    .bind(hash.as_slice())
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some((device_id, account_id)) = row else {
        return Err(ApiError::Unauthorized);
    };
    let hardening = state.hardening();
    let account_key = format!(
        "tb:acct:{}",
        hex_encode(&AuthConfig::hash_token(&account_id))
    );
    enforce_token_bucket(state, &account_key, hardening.account_bucket()).await?;
    let device_key = format!("tb:dev:{}", hex_encode(&AuthConfig::hash_token(&device_id)));
    enforce_token_bucket(state, &device_key, hardening.device_bucket()).await?;
    Ok(AuthContext {
        account_id,
        device_id,
    })
}

/// Consumes one token from a named bucket and maps rejection to HTTP 429.
pub async fn enforce_token_bucket(
    state: &GatewayState,
    key: &str,
    bucket: TokenBucketConfig,
) -> Result<(), ApiError> {
    let hit = state
        .redis()
        .check_token_bucket(key, bucket.capacity, bucket.refill_per_sec)
        .await?;
    if hit.allowed {
        Ok(())
    } else {
        Err(ApiError::RateLimited(hit.retry_after_secs.max(1)))
    }
}

/// Token-bucket middleware keyed by the connecting IP address. The health
/// probe is exempt so orchestrators can always check readiness.
pub async fn ip_token_bucket(
    State(state): State<GatewayState>,
    request: Request,
    next: Next,
) -> Response {
    if request.uri().path() == "/health" {
        return next.run(request).await;
    }
    let ip = request
        .extensions()
        .get::<ConnectInfo<SocketAddr>>()
        .map(|connect| connect.0.ip());
    let ip_text = ip.map_or_else(|| "unknown".to_owned(), |addr| addr.to_string());
    let digest = state.auth().mac(b"rate-ip-v1", ip_text.as_bytes());
    let key = format!("tb:ip:{}", hex_encode(&digest));
    match enforce_token_bucket(&state, &key, state.hardening().ip_bucket()).await {
        Ok(()) => next.run(request).await,
        Err(error) => error.into_response(),
    }
}

/// Enforces a fixed-window rate limit in Redis.
pub async fn enforce_rate_limit(
    state: &GatewayState,
    key: &str,
    limit: u64,
    window_secs: u64,
) -> Result<(), ApiError> {
    let hit = state
        .redis()
        .check_rate_limit(key, limit, window_secs)
        .await?;
    if hit.allowed {
        Ok(())
    } else {
        Err(ApiError::RateLimited(hit.retry_after_secs))
    }
}

/// Encodes bytes as lowercase hexadecimal for safe Redis key and DB text use.
#[must_use]
pub fn hex_encode(bytes: &[u8]) -> String {
    const DIGITS: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len().saturating_mul(2));
    for byte in bytes {
        let high = usize::from(byte >> 4);
        let low = usize::from(byte & 0x0f);
        if let (Some(&high_char), Some(&low_char)) = (DIGITS.get(high), DIGITS.get(low)) {
            out.push(char::from(high_char));
            out.push(char::from(low_char));
        }
    }
    out
}

/// Checks whether text is a canonical hyphenated UUID.
#[must_use]
pub fn is_uuid(text: &str) -> bool {
    if text.len() != 36 {
        return false;
    }
    text.bytes().enumerate().all(|(index, byte)| {
        if matches!(index, 8 | 13 | 18 | 23) {
            byte == b'-'
        } else {
            byte.is_ascii_hexdigit()
        }
    })
}

fn mac_with_key(key: &[u8; 32], context: &[u8], data: &[u8]) -> [u8; 32] {
    let Ok(mut hmac) = HmacSha256::new_from_slice(key) else {
        return [0_u8; 32];
    };
    hmac.update(context);
    hmac.update(&[0_u8]);
    hmac.update(data);
    hmac.finalize().into_bytes().into()
}

fn hash_bytes(bytes: &[u8]) -> [u8; 32] {
    let digest = Sha256::digest(bytes);
    let mut out = [0_u8; 32];
    out.copy_from_slice(digest.as_slice());
    out
}

fn required_secret(name: &'static str) -> Result<Vec<u8>, sg_store::StoreError> {
    match std::env::var(name) {
        Ok(value) if value.len() >= 32 => Ok(value.into_bytes()),
        Ok(_) => Err(sg_store::StoreError::InvalidConfig(name)),
        Err(_) => Err(sg_store::StoreError::MissingConfig(name)),
    }
}
