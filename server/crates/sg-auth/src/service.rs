//! @summary Auth service: HMAC one-time codes with limits, accounts and rotating device tokens (SG:ENG-18).
use std::net::{IpAddr, Ipv4Addr};
use std::sync::Arc;

use serde::Serialize;
use sqlx::{PgConnection, PgPool, Row};

use crate::config::AuthConfig;
use crate::crypto::{constant_time_eq, generate_otp_code, hmac_sha256, random_token, sha256};
use crate::error::AuthError;
use crate::sender::{OtpRouter, OtpSender, OtpTarget};

/// One-time code lifetime in seconds (5 minutes).
pub const OTP_TTL_SECONDS: i64 = 300;
/// Maximum failed verification attempts per challenge.
pub const OTP_MAX_ATTEMPTS: i64 = 5;
/// Maximum one-time code requests per identifier per hour.
pub const OTP_IDENTIFIER_HOURLY_LIMIT: i64 = 5;
/// Maximum one-time code requests per IP address per hour.
pub const OTP_IP_HOURLY_LIMIT: i64 = 10;
/// Maximum verification attempts per identifier per hour.
pub const OTP_VERIFY_IDENTIFIER_HOURLY_LIMIT: i64 = 15;
/// Maximum verification attempts per IP address per hour.
pub const OTP_VERIFY_IP_HOURLY_LIMIT: i64 = 60;
/// Maximum account creations per IP address per hour.
pub const ACCOUNT_IP_HOURLY_LIMIT: i64 = 30;
/// Maximum token refreshes per IP address per hour.
pub const REFRESH_IP_HOURLY_LIMIT: i64 = 120;
/// Access token lifetime in seconds (15 minutes).
pub const ACCESS_TOKEN_TTL_SECONDS: i64 = 900;
/// Refresh token lifetime in seconds (30 days).
pub const REFRESH_TOKEN_TTL_SECONDS: i64 = 30 * 24 * 60 * 60;
/// Registration token lifetime in seconds (10 minutes).
pub const REGISTRATION_TOKEN_TTL_SECONDS: i64 = 600;

/// Public description of the fixed one-time code policy for documentation and tests.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct OtpChallengePolicy {
    /// Code lifetime in seconds.
    pub ttl_seconds: i64,
    /// Maximum failed attempts per challenge.
    pub max_attempts: i64,
    /// Maximum code requests per identifier per hour.
    pub identifier_hourly_limit: i64,
    /// Maximum code requests per IP address per hour.
    pub ip_hourly_limit: i64,
}

impl Default for OtpChallengePolicy {
    fn default() -> Self {
        Self {
            ttl_seconds: OTP_TTL_SECONDS,
            max_attempts: OTP_MAX_ATTEMPTS,
            identifier_hourly_limit: OTP_IDENTIFIER_HOURLY_LIMIT,
            ip_hourly_limit: OTP_IP_HOURLY_LIMIT,
        }
    }
}

/// Device-bound access and refresh tokens returned after account creation or refresh.
#[derive(Serialize)]
pub struct TokenBundle {
    /// Opaque access token, valid for 15 minutes and bound to the device.
    pub access_token: String,
    /// Unix time in seconds when the access token expires.
    pub access_expires_at: i64,
    /// Opaque rotating refresh token, valid for 30 days.
    pub refresh_token: String,
    /// Unix time in seconds when the refresh token expires.
    pub refresh_expires_at: i64,
}

/// Account and device identifiers with a fresh token bundle.
#[derive(Serialize)]
pub struct AccountSession {
    /// Account identifier.
    pub account_id: String,
    /// Device identifier.
    pub device_id: String,
    /// Fresh access and refresh tokens bound to the device.
    pub tokens: TokenBundle,
}

/// Result of a verified one-time code: a single-use registration token.
#[derive(Serialize)]
pub struct VerifiedRegistration {
    /// Single-use registration token bound to the verified identifier and device name.
    pub registration_token: String,
    /// Unix time in seconds when the registration token expires.
    pub expires_at: i64,
}

/// Authenticated access-token session for later routes.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Session {
    /// Account that owns the device.
    pub account_id: String,
    /// Device bound to the access token.
    pub device_id: String,
}

/// Authentication service backed by PostgreSQL and an [`OtpSender`].
#[derive(Clone)]
pub struct AuthService {
    pool: PgPool,
    config: Arc<AuthConfig>,
    sender: Arc<dyn OtpSender>,
}

impl AuthService {
    /// Creates the service from a PostgreSQL pool, config and sender.
    #[must_use]
    pub fn new(pool: PgPool, config: Arc<AuthConfig>, sender: Arc<dyn OtpSender>) -> Self {
        Self {
            pool,
            config,
            sender,
        }
    }

    /// Creates the service with the real SMTP and HTTP SMS adapters.
    ///
    /// # Errors
    /// Returns configuration errors from the adapters.
    pub fn connect(pool: PgPool, config: Arc<AuthConfig>) -> Result<Self, AuthError> {
        let sender = Arc::new(OtpRouter::from_config(&config)?);
        Ok(Self::new(pool, config, sender))
    }

    /// Returns the server-side one-time code policy.
    #[must_use]
    pub fn otp_policy(&self) -> OtpChallengePolicy {
        OtpChallengePolicy::default()
    }

    /// Requests a six-digit code for an email address or E.164 phone number.
    ///
    /// Five requests per identifier per hour and ten per IP address per hour
    /// are enforced with a sliding window in PostgreSQL. Only keyed HMACs of
    /// the identifier and code are stored.
    ///
    /// # Errors
    /// Returns validation, rate-limit or delivery errors.
    pub async fn request_otp(&self, identifier: &str, client_ip: IpAddr) -> Result<(), AuthError> {
        let (target, canonical) = parse_identifier(identifier)?;
        let secret = self.config.hmac_secret();
        let identifier_hmac = hmac_sha256(
            secret,
            b"Sargoshi/OTP/identifier/v1",
            &[canonical.as_bytes()],
        )?;
        self.enforce_ip_limit(client_ip, b"otp-send", OTP_IP_HOURLY_LIMIT)
            .await?;
        self.enforce_identifier_limit(&identifier_hmac, b"otp-send", OTP_IDENTIFIER_HOURLY_LIMIT)
            .await?;
        let code = generate_otp_code()?;
        let code_hmac = hmac_sha256(
            secret,
            b"Sargoshi/OTP/code/v1",
            &[&identifier_hmac, code.expose().as_bytes()],
        )?;
        let mut transaction = self.pool.begin().await?;
        sqlx::query(
            "UPDATE otp_challenges SET consumed_at = now() \
             WHERE identifier_hmac = $1 AND consumed_at IS NULL",
        )
        .bind(identifier_hmac.as_slice())
        .execute(&mut *transaction)
        .await?;
        let challenge_id: String = sqlx::query_scalar(
            "INSERT INTO otp_challenges (identifier_hmac, code_hmac, expires_at) \
             VALUES ($1, $2, now() + ($3::bigint * interval '1 second')) RETURNING id::text",
        )
        .bind(identifier_hmac.as_slice())
        .bind(code_hmac.as_slice())
        .bind(OTP_TTL_SECONDS)
        .fetch_one(&mut *transaction)
        .await?;
        transaction.commit().await?;
        if self.sender.send_otp(&target, &code).await.is_err() {
            let _ =
                sqlx::query("UPDATE otp_challenges SET consumed_at = now() WHERE id = $1::uuid")
                    .bind(&challenge_id)
                    .execute(&self.pool)
                    .await;
            return Err(AuthError::DeliveryFailed);
        }
        Ok(())
    }

    /// Verifies a one-time code and returns a single-use registration token.
    ///
    /// A successful verification consumes the challenge; a later replay of the
    /// same code returns [`AuthError::CodeReplay`]. Five failed attempts lock
    /// the challenge.
    ///
    /// # Errors
    /// Returns validation, rate-limit, replay, expiry or attempt errors.
    pub async fn verify_otp(
        &self,
        identifier: &str,
        code: &str,
        device_name: &str,
        client_ip: IpAddr,
    ) -> Result<VerifiedRegistration, AuthError> {
        let (_, canonical) = parse_identifier(identifier)?;
        if code.len() != 6 || !code.bytes().all(|byte| byte.is_ascii_digit()) {
            return Err(AuthError::InvalidCode);
        }
        let device_name = validate_device_name(device_name)?;
        let secret = self.config.hmac_secret();
        let identifier_hmac = hmac_sha256(
            secret,
            b"Sargoshi/OTP/identifier/v1",
            &[canonical.as_bytes()],
        )?;
        self.enforce_ip_limit(client_ip, b"otp-verify", OTP_VERIFY_IP_HOURLY_LIMIT)
            .await?;
        self.enforce_identifier_limit(
            &identifier_hmac,
            b"otp-verify",
            OTP_VERIFY_IDENTIFIER_HOURLY_LIMIT,
        )
        .await?;
        let expected = hmac_sha256(
            secret,
            b"Sargoshi/OTP/code/v1",
            &[&identifier_hmac, code.as_bytes()],
        )?;
        let mut transaction = self.pool.begin().await?;
        let row = sqlx::query(
            "SELECT id::text AS id, code_hmac, attempts, \
                    (consumed_at IS NOT NULL) AS consumed, \
                    (expires_at <= now()) AS expired \
             FROM otp_challenges \
             WHERE identifier_hmac = $1 \
             ORDER BY created_at DESC, id DESC LIMIT 1 \
             FOR UPDATE",
        )
        .bind(identifier_hmac.as_slice())
        .fetch_optional(&mut *transaction)
        .await?;
        let Some(row) = row else {
            return Err(AuthError::InvalidCode);
        };
        let challenge_id: String = row.try_get("id")?;
        let stored: Vec<u8> = row.try_get("code_hmac")?;
        let attempts: i64 = i64::from(row.try_get::<i32, _>("attempts")?);
        let consumed: bool = row.try_get("consumed")?;
        let expired: bool = row.try_get("expired")?;
        if consumed {
            return Err(AuthError::CodeReplay);
        }
        if expired {
            return Err(AuthError::CodeExpired);
        }
        if attempts >= OTP_MAX_ATTEMPTS {
            return Err(AuthError::TooManyAttempts);
        }
        if !constant_time_eq(&expected, &stored) {
            let next_attempts = attempts.saturating_add(1);
            sqlx::query("UPDATE otp_challenges SET attempts = $1 WHERE id = $2::uuid")
                .bind(i32::try_from(next_attempts).unwrap_or(i32::MAX))
                .bind(&challenge_id)
                .execute(&mut *transaction)
                .await?;
            transaction.commit().await?;
            if next_attempts >= OTP_MAX_ATTEMPTS {
                return Err(AuthError::TooManyAttempts);
            }
            return Err(AuthError::InvalidCode);
        }
        sqlx::query("UPDATE otp_challenges SET consumed_at = now() WHERE id = $1::uuid")
            .bind(&challenge_id)
            .execute(&mut *transaction)
            .await?;
        let registration_token = random_token()?;
        let token_hash = sha256(registration_token.as_bytes());
        let expires_at: i64 = sqlx::query_scalar(
            "INSERT INTO registration_tokens \
             (identifier_hmac, device_name, token_hash, expires_at) \
             VALUES ($1, $2, $3, now() + ($4::bigint * interval '1 second')) \
             RETURNING EXTRACT(EPOCH FROM expires_at)::bigint",
        )
        .bind(identifier_hmac.as_slice())
        .bind(&device_name)
        .bind(&token_hash[..])
        .bind(REGISTRATION_TOKEN_TTL_SECONDS)
        .fetch_one(&mut *transaction)
        .await?;
        transaction.commit().await?;
        Ok(VerifiedRegistration {
            registration_token: registration_token.to_string(),
            expires_at,
        })
    }

    /// Creates an account and its first device from a registration token.
    ///
    /// The registration token is single-use. The device name comes from the
    /// verified one-time code flow and tokens are bound to the new device.
    ///
    /// # Errors
    /// Returns validation, rate-limit, token, username or database errors.
    pub async fn create_account(
        &self,
        registration_token: &str,
        username: &str,
        display_name: &str,
        client_ip: IpAddr,
    ) -> Result<AccountSession, AuthError> {
        if registration_token.is_empty() || registration_token.len() > 256 {
            return Err(AuthError::InvalidRegistrationToken);
        }
        let username = validate_username(username)?;
        let display_name = validate_display_name(display_name)?;
        self.enforce_ip_limit(client_ip, b"account", ACCOUNT_IP_HOURLY_LIMIT)
            .await?;
        let token_hash = sha256(registration_token.as_bytes());
        let mut transaction = self.pool.begin().await?;
        let registration = sqlx::query(
            "SELECT device_name FROM registration_tokens \
             WHERE token_hash = $1 AND consumed_at IS NULL AND expires_at > now() \
             FOR UPDATE",
        )
        .bind(&token_hash[..])
        .fetch_optional(&mut *transaction)
        .await?;
        let Some(registration) = registration else {
            return Err(AuthError::InvalidRegistrationToken);
        };
        let device_name: String = registration.try_get("device_name")?;
        sqlx::query("UPDATE registration_tokens SET consumed_at = now() WHERE token_hash = $1")
            .bind(&token_hash[..])
            .execute(&mut *transaction)
            .await?;
        let account_id: String = match sqlx::query_scalar(
            "INSERT INTO accounts (username, display_name) VALUES ($1, $2) RETURNING id::text",
        )
        .bind(&username)
        .bind(&display_name)
        .fetch_one(&mut *transaction)
        .await
        {
            Ok(id) => id,
            Err(sqlx::Error::Database(error)) if error.code().as_deref() == Some("23505") => {
                return Err(AuthError::UsernameTaken);
            }
            Err(error) => return Err(AuthError::Database(error)),
        };
        let device_id: String = sqlx::query_scalar(
            "INSERT INTO devices (account_id, name) VALUES ($1::uuid, $2) RETURNING id::text",
        )
        .bind(&account_id)
        .bind(&device_name)
        .fetch_one(&mut *transaction)
        .await?;
        let tokens = issue_tokens(&mut transaction, &device_id).await?;
        transaction.commit().await?;
        Ok(AccountSession {
            account_id,
            device_id,
            tokens,
        })
    }

    /// Rotates a refresh token and returns a fresh token pair.
    ///
    /// A refresh token that was already rotated is reuse: the device and all
    /// its tokens are revoked and [`AuthError::RefreshTokenReused`] is returned.
    ///
    /// # Errors
    /// Returns validation, rate-limit, expiry, revocation or database errors.
    pub async fn refresh_tokens(
        &self,
        refresh_token: &str,
        client_ip: IpAddr,
    ) -> Result<AccountSession, AuthError> {
        if refresh_token.is_empty() || refresh_token.len() > 256 {
            return Err(AuthError::InvalidRefreshToken);
        }
        self.enforce_ip_limit(client_ip, b"refresh", REFRESH_IP_HOURLY_LIMIT)
            .await?;
        let token_hash = sha256(refresh_token.as_bytes());
        let mut transaction = self.pool.begin().await?;
        let row = sqlx::query(
            "SELECT rt.id::text AS id, rt.device_id::text AS device_id, \
                    d.account_id::text AS account_id, \
                    (rt.rotated_at IS NOT NULL) AS rotated, \
                    (rt.revoked_at IS NOT NULL) AS revoked, \
                    (rt.expires_at <= now()) AS expired, \
                    (d.revoked_at IS NOT NULL) AS device_revoked \
             FROM refresh_tokens rt \
             JOIN devices d ON d.id = rt.device_id \
             WHERE rt.hash = $1 \
             FOR UPDATE OF rt, d",
        )
        .bind(&token_hash[..])
        .fetch_optional(&mut *transaction)
        .await?;
        let Some(row) = row else {
            return Err(AuthError::InvalidRefreshToken);
        };
        let device_id: String = row.try_get("device_id")?;
        let account_id: String = row.try_get("account_id")?;
        let rotated: bool = row.try_get("rotated")?;
        let revoked: bool = row.try_get("revoked")?;
        let expired: bool = row.try_get("expired")?;
        let device_revoked: bool = row.try_get("device_revoked")?;
        if rotated {
            sqlx::query(
                "UPDATE devices SET revoked_at = COALESCE(revoked_at, now()) WHERE id = $1::uuid",
            )
            .bind(&device_id)
            .execute(&mut *transaction)
            .await?;
            sqlx::query(
                "UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, now()) \
                 WHERE device_id = $1::uuid AND revoked_at IS NULL",
            )
            .bind(&device_id)
            .execute(&mut *transaction)
            .await?;
            sqlx::query(
                "UPDATE access_tokens SET revoked_at = COALESCE(revoked_at, now()) \
                 WHERE device_id = $1::uuid AND revoked_at IS NULL",
            )
            .bind(&device_id)
            .execute(&mut *transaction)
            .await?;
            transaction.commit().await?;
            return Err(AuthError::RefreshTokenReused);
        }
        if device_revoked {
            return Err(AuthError::DeviceRevoked);
        }
        if revoked || expired {
            return Err(AuthError::InvalidRefreshToken);
        }
        sqlx::query("UPDATE refresh_tokens SET rotated_at = now() WHERE hash = $1")
            .bind(&token_hash[..])
            .execute(&mut *transaction)
            .await?;
        let tokens = issue_tokens(&mut transaction, &device_id).await?;
        transaction.commit().await?;
        Ok(AccountSession {
            account_id,
            device_id,
            tokens,
        })
    }

    /// Resolves an access token to its account and device for later routes.
    ///
    /// # Errors
    /// Returns [`AuthError::InvalidRefreshToken`] style failures as
    /// [`AuthError::DeviceRevoked`] when the token is unknown, expired or the
    /// device was revoked.
    pub async fn authenticate_access(&self, access_token: &str) -> Result<Session, AuthError> {
        if access_token.is_empty() || access_token.len() > 256 {
            return Err(AuthError::DeviceRevoked);
        }
        let token_hash = sha256(access_token.as_bytes());
        let row = sqlx::query(
            "SELECT d.account_id::text AS account_id, d.id::text AS device_id \
             FROM access_tokens a \
             JOIN devices d ON d.id = a.device_id \
             WHERE a.token_hash = $1 AND a.revoked_at IS NULL \
               AND a.expires_at > now() AND d.revoked_at IS NULL",
        )
        .bind(&token_hash[..])
        .fetch_optional(&self.pool)
        .await?;
        let Some(row) = row else {
            return Err(AuthError::DeviceRevoked);
        };
        Ok(Session {
            account_id: row.try_get("account_id")?,
            device_id: row.try_get("device_id")?,
        })
    }

    async fn enforce_ip_limit(
        &self,
        client_ip: IpAddr,
        scope: &[u8],
        limit: i64,
    ) -> Result<(), AuthError> {
        let canonical = match client_ip {
            IpAddr::V4(address) => address.to_string(),
            IpAddr::V6(address) => match address.to_ipv4_mapped() {
                Some(mapped) => mapped.to_string(),
                None => address.to_string(),
            },
        };
        let bucket = hmac_sha256(
            self.config.hmac_secret(),
            b"Sargoshi/Rate/ip/v1",
            &[scope, canonical.as_bytes()],
        )?;
        self.take_rate_limit(&bucket, limit).await
    }

    async fn enforce_identifier_limit(
        &self,
        identifier_hmac: &[u8; 32],
        scope: &[u8],
        limit: i64,
    ) -> Result<(), AuthError> {
        let bucket = hmac_sha256(
            self.config.hmac_secret(),
            b"Sargoshi/Rate/identifier/v1",
            &[scope, identifier_hmac],
        )?;
        self.take_rate_limit(&bucket, limit).await
    }

    async fn take_rate_limit(&self, bucket: &[u8; 32], limit: i64) -> Result<(), AuthError> {
        let mut transaction = self.pool.begin().await?;
        enforce_bucket(&mut transaction, bucket, limit).await?;
        transaction.commit().await?;
        Ok(())
    }
}

fn enforce_bucket<'a>(
    connection: &'a mut PgConnection,
    bucket: &'a [u8; 32],
    limit: i64,
) -> std::pin::Pin<Box<dyn std::future::Future<Output = Result<(), AuthError>> + Send + 'a>> {
    Box::pin(async move {
        let mut key_bytes = [0_u8; 8];
        key_bytes.copy_from_slice(&bucket[..8]);
        let lock_key = i64::from_be_bytes(key_bytes);
        sqlx::query("SELECT pg_advisory_xact_lock($1)")
            .bind(lock_key)
            .execute(&mut *connection)
            .await?;
        sqlx::query(
            "DELETE FROM rate_limit_events \
             WHERE bucket = $1 AND at <= now() - ($2::bigint * interval '1 second')",
        )
        .bind(&bucket[..])
        .bind(3600_i64)
        .execute(&mut *connection)
        .await?;
        let count: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM rate_limit_events \
             WHERE bucket = $1 AND at > now() - ($2::bigint * interval '1 second')",
        )
        .bind(&bucket[..])
        .bind(3600_i64)
        .fetch_one(&mut *connection)
        .await?;
        if count >= limit {
            return Err(AuthError::RateLimited);
        }
        sqlx::query("INSERT INTO rate_limit_events (bucket) VALUES ($1)")
            .bind(&bucket[..])
            .execute(&mut *connection)
            .await?;
        Ok(())
    })
}

async fn issue_tokens(
    connection: &mut PgConnection,
    device_id: &str,
) -> Result<TokenBundle, AuthError> {
    let access_token = random_token()?;
    let access_hash = sha256(access_token.as_bytes());
    let access_expires_at: i64 = sqlx::query_scalar(
        "INSERT INTO access_tokens (device_id, token_hash, expires_at) \
         VALUES ($1::uuid, $2, now() + ($3::bigint * interval '1 second')) \
         RETURNING EXTRACT(EPOCH FROM expires_at)::bigint",
    )
    .bind(device_id)
    .bind(&access_hash[..])
    .bind(ACCESS_TOKEN_TTL_SECONDS)
    .fetch_one(&mut *connection)
    .await?;
    let refresh_token = random_token()?;
    let refresh_hash = sha256(refresh_token.as_bytes());
    let refresh_expires_at: i64 = sqlx::query_scalar(
        "INSERT INTO refresh_tokens (device_id, hash, expires_at) \
         VALUES ($1::uuid, $2, now() + ($3::bigint * interval '1 second')) \
         RETURNING EXTRACT(EPOCH FROM expires_at)::bigint",
    )
    .bind(device_id)
    .bind(&refresh_hash[..])
    .bind(REFRESH_TOKEN_TTL_SECONDS)
    .fetch_one(&mut *connection)
    .await?;
    Ok(TokenBundle {
        access_token: access_token.to_string(),
        access_expires_at,
        refresh_token: refresh_token.to_string(),
        refresh_expires_at,
    })
}

fn parse_identifier(raw: &str) -> Result<(OtpTarget, String), AuthError> {
    let trimmed = raw.trim();
    if trimmed.is_empty()
        || trimmed.len() > 254
        || trimmed
            .bytes()
            .any(|byte| byte.is_ascii_control() || byte.is_ascii_whitespace())
    {
        return Err(AuthError::InvalidIdentifier);
    }
    if let Some((local, domain)) = trimmed.split_once('@') {
        if local.is_empty()
            || domain.is_empty()
            || domain.contains('@')
            || local.len() > 64
            || !domain.contains('.')
            || domain.starts_with('.')
            || domain.ends_with('.')
            || domain.contains("..")
        {
            return Err(AuthError::InvalidIdentifier);
        }
        let email_chars_ok = |value: &str, allow_at: bool| {
            value.bytes().all(|byte| {
                byte.is_ascii_alphanumeric()
                    || matches!(byte, b'.' | b'_' | b'%' | b'+' | b'-')
                    || (allow_at && byte == b'@')
            })
        };
        let domain_ok = domain
            .split('.')
            .all(|label| !label.is_empty() && !label.starts_with('-') && !label.ends_with('-'));
        if !email_chars_ok(local, false) || !email_chars_ok(domain, true) || !domain_ok {
            return Err(AuthError::InvalidIdentifier);
        }
        let normalized = trimmed.to_ascii_lowercase();
        return Ok((OtpTarget::Email(normalized.clone()), normalized));
    }
    if let Some(digits) = trimmed.strip_prefix('+')
        && (8..=15).contains(&digits.len())
        && digits.bytes().all(|byte| byte.is_ascii_digit())
    {
        return Ok((OtpTarget::Phone(trimmed.to_owned()), trimmed.to_owned()));
    }
    Err(AuthError::InvalidIdentifier)
}

fn validate_device_name(raw: &str) -> Result<String, AuthError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.chars().count() > 64 || trimmed.chars().any(char::is_control) {
        return Err(AuthError::InvalidDeviceName);
    }
    Ok(trimmed.to_owned())
}

fn validate_username(raw: &str) -> Result<String, AuthError> {
    let bytes = raw.as_bytes();
    if !(3..=32).contains(&bytes.len()) {
        return Err(AuthError::InvalidUsername);
    }
    let Some(first) = bytes.first() else {
        return Err(AuthError::InvalidUsername);
    };
    if !first.is_ascii_lowercase() {
        return Err(AuthError::InvalidUsername);
    }
    if !bytes
        .iter()
        .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit() || *byte == b'_')
    {
        return Err(AuthError::InvalidUsername);
    }
    Ok(raw.to_owned())
}

fn validate_display_name(raw: &str) -> Result<String, AuthError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.chars().count() > 64 || trimmed.chars().any(char::is_control) {
        return Err(AuthError::InvalidDisplayName);
    }
    Ok(trimmed.to_owned())
}

/// Convenience for tests and callers that need an unspecified IP placeholder.
#[must_use]
pub fn unspecified_ip() -> IpAddr {
    IpAddr::V4(Ipv4Addr::UNSPECIFIED)
}
