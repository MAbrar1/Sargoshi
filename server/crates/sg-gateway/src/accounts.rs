//! @summary Auth, account, token, lookup-handle and verified key bundle endpoints with redacted DTOs and rate limits (SG:ENG-18, SG:ENG-19, SG:ENG-21).
use std::collections::BTreeSet;

use axum::Json;
use axum::extract::{Path, Query, State};
use axum::http::StatusCode;
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::{Deserialize, Serialize};
use sqlx::{Postgres, Row, Transaction};

use sg_crypto::identity::verify_bundle;
use sg_proto::bundle::{
    BUNDLE_DH_KEY_LEN, BUNDLE_PQ_KEY_LEN, BUNDLE_SIGNATURE_LEN, IdentityPublicBundle,
    OneTimePreKeyPublic, PqSignedPreKeyPublic, SignedPreKeyPublic, bundle_decode, bundle_encode,
};

use crate::GatewayState;
use crate::error::ApiError;
use crate::security::{
    ACCESS_TOKEN_TTL_SECS, AuthConfig, ClientIp, OTP_TTL_MINUTES, REFRESH_TOKEN_TTL_DAYS,
    REGISTRATION_TOKEN_TTL_MINUTES, SecretString, authenticate, enforce_rate_limit, hex_encode,
    is_uuid,
};

/// Username changes are allowed once every 30 days.
pub const USERNAME_COOLDOWN_SECS: i64 = 30 * 24 * 60 * 60;

const RESERVED_USERNAMES: &[&str] = &[
    "admin",
    "api",
    "bot",
    "channel",
    "everyone",
    "help",
    "here",
    "null",
    "official",
    "root",
    "sargoshi",
    "security",
    "staff",
    "support",
    "system",
    "undefined",
    "www",
];

/// Request body for `POST /v1/auth/otp`.
#[derive(Deserialize)]
pub struct SendOtpRequest {
    /// Email address or E.164 phone number.
    pub identifier: String,
    /// Optional delivery channel: `email`, `sms` or `voice`.
    /// SG:ACC-01 — phone codes can go by SMS or voice call, email codes by email.
    #[serde(default)]
    pub channel: Option<String>,
}

/// Request body for `POST /v1/auth/verify`.
#[derive(Deserialize)]
pub struct VerifyOtpRequest {
    /// Email address or E.164 phone number.
    pub identifier: String,
    /// Six-digit code from the message.
    pub code: SecretString,
    /// Optional device name carried by clients; validated but not stored here.
    pub device_name: Option<String>,
    /// Registration lock secret when the identifier is locked.
    pub registration_lock_secret: Option<SecretString>,
}

/// Response for `POST /v1/auth/verify`.
#[derive(Serialize)]
pub struct VerifyOtpResponse {
    /// Short-lived token for `POST /v1/accounts`.
    pub registration_token: SecretString,
    /// Lifetime in seconds.
    pub expires_in: u64,
}

/// One-time prekey uploaded with a bundle.
#[derive(Clone, Deserialize, Serialize)]
pub struct OneTimePreKeyUpload {
    /// Client-chosen prekey id.
    pub id: u32,
    /// Base64 X25519 public key (32 bytes).
    pub public_key: String,
}

/// Device object in `POST /v1/accounts`.
#[derive(Deserialize, Serialize)]
pub struct DeviceUpload {
    /// Human-readable device name.
    pub name: String,
    /// Base64 v1 `SGKB` bundle containing identity, signed and PQ prekeys.
    pub upload_bundle: String,
    /// Additional one-time prekeys beyond the optional one inside the bundle.
    #[serde(default)]
    pub one_time_prekeys: Vec<OneTimePreKeyUpload>,
    /// Client platform name: `android`, `ios`, `desktop` or `web`.
    #[serde(default)]
    pub platform: Option<String>,
    /// Client app version string, at most 32 characters.
    #[serde(default)]
    pub app_version: Option<String>,
}

/// Request body for `POST /v1/accounts`.
#[derive(Deserialize)]
pub struct RegisterRequest {
    /// Token returned by `POST /v1/auth/verify`.
    pub registration_token: SecretString,
    /// Unique lowercase lookup handle.
    pub username: String,
    /// Display name.
    pub display_name: String,
    /// First device with its key bundle.
    pub device: DeviceUpload,
}

/// Device-bound tokens returned by registration, refresh or login.
#[derive(Serialize)]
pub struct TokenResponse {
    /// Account UUID when returned at registration.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub account_id: Option<String>,
    /// Device UUID when returned at registration.
    #[serde(skip_serializing_if = "Option::is_none")]
    pub device_id: Option<String>,
    /// Bearer token for API calls, valid for `access_expires_in` seconds.
    pub access_token: SecretString,
    /// Rotating refresh token, valid for `refresh_expires_in` seconds.
    pub refresh_token: SecretString,
    /// Access token lifetime in seconds.
    pub access_expires_in: u64,
    /// Refresh token lifetime in seconds.
    pub refresh_expires_in: u64,
}

/// Request body for `POST /v1/auth/refresh`.
#[derive(Deserialize)]
pub struct RefreshRequest {
    /// Current refresh token.
    pub refresh_token: SecretString,
}

/// Request body for rotating the account lookup handle.
#[derive(Deserialize)]
pub struct RotateHandleRequest {
    /// New lowercase lookup handle.
    pub lookup_handle: String,
}

/// Response with the current account lookup handle.
#[derive(Serialize)]
pub struct HandleResponse {
    /// Current lookup handle.
    pub lookup_handle: String,
}

/// Request body for setting or changing a registration lock.
#[derive(Deserialize)]
pub struct RegistrationLockRequest {
    /// New client registration lock secret (at least 6 characters).
    pub secret: SecretString,
    /// Current registration lock secret; required when a lock already exists.
    #[serde(default)]
    pub current_secret: Option<SecretString>,
}

/// Request body for removing a registration lock.
#[derive(Deserialize)]
pub struct RegistrationLockRemoveRequest {
    /// Current registration lock secret; required when a lock exists.
    #[serde(default)]
    pub current_secret: Option<SecretString>,
}

/// Request body for `PUT /v1/accounts/recovery-key`.
#[derive(Deserialize)]
pub struct RecoveryKeyRequest {
    /// Hex verifier derived from the recovery phrase; never the phrase itself.
    pub verifier: SecretString,
}

/// Request body for `POST /v1/auth/recovery`.
#[derive(Deserialize)]
pub struct RecoverySignInRequest {
    /// Email address or E.164 phone number of the account.
    pub identifier: String,
    /// Hex verifier derived from the recovery phrase on this device.
    pub verifier: SecretString,
}

/// Response for `GET /v1/accounts/registration-lock`.
#[derive(Serialize)]
pub struct RegistrationLockStatus {
    /// Whether the account currently has a registration lock PIN.
    pub enabled: bool,
}

/// Request body for `PUT /v1/keys/{device_id}`.
#[derive(Deserialize)]
pub struct KeyUploadRequest {
    /// Base64 v1 `SGKB` bundle.
    pub upload_bundle: String,
    /// Additional one-time prekeys.
    #[serde(default)]
    pub one_time_prekeys: Vec<OneTimePreKeyUpload>,
}

/// Response for key upload.
#[derive(Serialize)]
pub struct KeyUploadResponse {
    /// True when the verified bundle was stored.
    pub stored: bool,
    /// Remaining unconsumed one-time prekeys for the device.
    pub one_time_prekeys: u64,
}

/// One device bundle returned by `GET /v1/keys/{username}`.
#[derive(Serialize)]
pub struct BundleEntry {
    /// Device UUID.
    pub device_id: String,
    /// Base64 v1 `SGKB` bundle with at most one consumed OPK included.
    pub upload_bundle: String,
}

/// Response for `GET /v1/keys/{username}`.
#[derive(Serialize)]
pub struct KeysResponse {
    /// One verified bundle per active device.
    pub bundles: Vec<BundleEntry>,
}

/// Response for `GET /v1/keys/count`.
#[derive(Serialize)]
pub struct CountResponse {
    /// Unconsumed one-time prekey count.
    pub one_time_prekeys: i64,
}

pub(crate) struct ParsedUpload {
    bundle: IdentityPublicBundle,
    one_time_prekeys: Vec<OneTimePreKeyPublic>,
}

/// `POST /v1/auth/otp`: sends a 6-digit code within identifier and IP limits.
pub async fn send_otp(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Json(request): Json<SendOtpRequest>,
) -> Result<(StatusCode, Json<serde_json::Value>), ApiError> {
    let identifier = crate::otp::Identifier::parse(&request.identifier)?;
    let channel = request.channel.as_deref();
    match (&identifier, channel) {
        (crate::otp::Identifier::Email(_), None | Some("email")) => {}
        (crate::otp::Identifier::Phone(_), None | Some("sms")) => {}
        (crate::otp::Identifier::Phone(_), Some("voice")) => {}
        _ => return Err(ApiError::BadRequest("invalid_channel")),
    }
    let id_hmac = state
        .auth()
        .otp_mac(b"otp-identifier-v1", identifier.as_str().as_bytes());
    let id_key = format!("rl:otp:id:{}", hex_encode(&id_hmac));
    enforce_rate_limit(&state, &id_key, 5, 3_600).await?;
    let ip_text = ip.map_or_else(|| "unknown".to_owned(), |addr| addr.to_string());
    let ip_hmac = state.auth().otp_mac(b"otp-ip-v1", ip_text.as_bytes());
    let ip_key = format!("rl:otp:ip:{}", hex_encode(&ip_hmac));
    enforce_rate_limit(&state, &ip_key, 10, 3_600).await?;

    let code = generate_six_digit_code()?;
    let mut code_input = Vec::with_capacity(32 + code.len());
    code_input.extend_from_slice(&id_hmac);
    code_input.extend_from_slice(code.as_bytes());
    let code_hmac = state.auth().otp_mac(b"otp-code-v1", &code_input);

    let challenge_id: String = sqlx::query_scalar(
        "INSERT INTO otp_challenges (identifier_hmac, code_hmac, expires_at) \
         VALUES ($1, $2, now() + make_interval(mins => $3)) RETURNING id::text",
    )
    .bind(id_hmac.as_slice())
    .bind(code_hmac.as_slice())
    .bind(OTP_TTL_MINUTES as i32)
    .fetch_one(state.postgres().pool())
    .await?;

    let send_result = if channel == Some("voice") {
        state.otp_sender().send_voice_code(&identifier, &code).await
    } else {
        state.otp_sender().send_code(&identifier, &code).await
    };
    if let Err(error) = send_result {
        let _ = sqlx::query("DELETE FROM otp_challenges WHERE id = $1::uuid")
            .bind(&challenge_id)
            .execute(state.postgres().pool())
            .await;
        return Err(error.into());
    }
    // ALR-03: tell existing devices when a sign-in code is requested.
    let existing_account: Option<String> = sqlx::query_scalar(
        "SELECT a.id::text FROM account_identifiers i \
         JOIN accounts a ON a.id = i.account_id \
         WHERE i.identifier_hmac = $1 AND a.deleted_at IS NULL",
    )
    .bind(id_hmac.as_slice())
    .fetch_optional(state.postgres().pool())
    .await
    .ok()
    .flatten();
    if let Some(account_id) = existing_account {
        let payload = serde_json::json!({
            "channel": request.channel.as_deref().unwrap_or("default"),
        });
        if let Err(error) = crate::account_lifecycle::record_account_alert(
            &state,
            &account_id,
            "ALR-03",
            &payload,
            None,
        )
        .await
        {
            tracing::warn!(error = ?error, "ALR-03 alert could not be queued");
        }
    }
    Ok((
        StatusCode::ACCEPTED,
        Json(serde_json::json!({ "status": "accepted" })),
    ))
}

/// `POST /v1/auth/verify`: consumes a code once and returns a registration token.
pub async fn verify_otp(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Json(request): Json<VerifyOtpRequest>,
) -> Result<Json<VerifyOtpResponse>, ApiError> {
    let identifier = crate::otp::Identifier::parse(&request.identifier)?;
    let id_hmac = state
        .auth()
        .otp_mac(b"otp-identifier-v1", identifier.as_str().as_bytes());
    let id_key = format!("rl:otp:verify:{}", hex_encode(&id_hmac));
    enforce_rate_limit(&state, &id_key, 20, 3_600).await?;
    if let Some(name) = &request.device_name {
        validate_display_name(name)?;
    }
    let code = request.code.expose();
    if code.len() != 6 || !code.bytes().all(|b| b.is_ascii_digit()) {
        return Err(ApiError::Unauthorized);
    }

    let challenge = sqlx::query(
        "SELECT id::text, code_hmac, attempts FROM otp_challenges \
         WHERE identifier_hmac = $1 AND consumed_at IS NULL AND expires_at > now() \
         ORDER BY created_at DESC LIMIT 1",
    )
    .bind(id_hmac.as_slice())
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(challenge) = challenge else {
        return Err(ApiError::Unauthorized);
    };
    let challenge_id: String = challenge.try_get("id")?;
    let stored_code_hmac: Vec<u8> = challenge.try_get("code_hmac")?;
    let attempts: i32 = challenge.try_get("attempts")?;
    if attempts >= 5 {
        return Err(ApiError::Unauthorized);
    }

    let mut code_input = Vec::with_capacity(32 + code.len());
    code_input.extend_from_slice(&id_hmac);
    code_input.extend_from_slice(code.as_bytes());
    let expected = state.auth().otp_mac(b"otp-code-v1", &code_input);
    let matched = AuthConfig::constant_time_eq(expected.as_slice(), stored_code_hmac.as_slice());

    if !matched {
        sqlx::query(
            "UPDATE otp_challenges SET attempts = attempts + 1 \
             WHERE id = $1::uuid AND attempts < 5 AND consumed_at IS NULL",
        )
        .bind(&challenge_id)
        .execute(state.postgres().pool())
        .await?;
        return Err(ApiError::Unauthorized);
    }

    let lock_row = sqlx::query(
        "SELECT a.id::text AS account_id, a.registration_lock_hash FROM account_identifiers i \
         JOIN accounts a ON a.id = i.account_id \
         WHERE i.identifier_hmac = $1 AND a.deleted_at IS NULL",
    )
    .bind(id_hmac.as_slice())
    .fetch_optional(state.postgres().pool())
    .await?;
    if let Some(row) = &lock_row {
        let lock_hash: Option<String> = row.try_get("registration_lock_hash")?;
        if let Some(lock_hash) = lock_hash {
            let provided = request
                .registration_lock_secret
                .as_ref()
                .map(SecretString::expose)
                .ok_or(ApiError::Unauthorized)?;
            let lock_key = format!("rl:reglock:{}", hex_encode(&id_hmac));
            enforce_rate_limit(&state, &lock_key, 5, 900).await?;
            if !AuthConfig::verify_registration_lock(provided, &lock_hash) {
                return Err(ApiError::Unauthorized);
            }
        }
    }

    let updated = sqlx::query(
        "UPDATE otp_challenges SET attempts = attempts + 1, consumed_at = now() \
         WHERE id = $1::uuid AND attempts < 5 AND consumed_at IS NULL AND expires_at > now()",
    )
    .bind(&challenge_id)
    .execute(state.postgres().pool())
    .await?;
    if updated.rows_affected() != 1 {
        return Err(ApiError::Unauthorized);
    }

    // Keep only the minimal verified email address for the 24-hour fallback
    // security alert; phone identifiers stay hashed only.
    let verified_email = match &identifier {
        crate::otp::Identifier::Email(address) => Some(address.as_str()),
        crate::otp::Identifier::Phone(_) => None,
    };
    if let (Some(email), Some(existing)) = (verified_email, lock_row.as_ref()) {
        let account_id: String = existing.try_get("account_id")?;
        sqlx::query("UPDATE accounts SET alert_email = $1 WHERE id = $2::uuid")
            .bind(email)
            .bind(&account_id)
            .execute(state.postgres().pool())
            .await?;
    }

    let token = AuthConfig::new_token("rt")?;
    let token_hash = AuthConfig::hash_token(&token);
    let now = state.clock().now_unix();
    let now = i64::try_from(now).unwrap_or(i64::MAX);
    // Drop address copies on spent or expired tokens before storing a new one.
    sqlx::query(
        "UPDATE registration_tokens SET alert_email = NULL \
         WHERE identifier_hmac = $1 AND alert_email IS NOT NULL \
           AND (consumed_at IS NOT NULL OR expires_at <= to_timestamp($2::double precision))",
    )
    .bind(id_hmac.as_slice())
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    sqlx::query(
        "INSERT INTO registration_tokens \
         (token_hash, identifier_hmac, alert_email, expires_at, created_at) \
         VALUES ($1, $2, $3, to_timestamp($4::double precision) + make_interval(mins => $5), \
                 to_timestamp($4::double precision))",
    )
    .bind(token_hash.as_slice())
    .bind(id_hmac.as_slice())
    .bind(verified_email)
    .bind(now as f64)
    .bind(REGISTRATION_TOKEN_TTL_MINUTES as i32)
    .execute(state.postgres().pool())
    .await?;
    crate::lifecycle::remember_network_context(&state, &id_hmac, ip).await?;

    Ok(Json(VerifyOtpResponse {
        registration_token: SecretString::new(token),
        expires_in: REGISTRATION_TOKEN_TTL_MINUTES * 60,
    }))
}

/// `POST /v1/accounts`: creates an account, verifies and stores its first key
/// bundle, and returns device-bound tokens.
pub async fn register_account(
    State(state): State<GatewayState>,
    Json(request): Json<RegisterRequest>,
) -> Result<(StatusCode, Json<TokenResponse>), ApiError> {
    let registration_token = request.registration_token.expose();
    enforce_rate_limit(
        &state,
        &format!(
            "rl:register:{}",
            hex_encode(&AuthConfig::hash_token(registration_token))
        ),
        30,
        60,
    )
    .await?;
    let username = validate_username(&request.username)?;
    validate_display_name(&request.display_name)?;
    validate_display_name(&request.device.name)?;
    let upload = parse_upload(
        &request.device.upload_bundle,
        &request.device.one_time_prekeys,
    )?;
    let registration_hash = AuthConfig::hash_token(registration_token);

    let mut tx = state.postgres().pool().begin().await?;
    let registration_row = sqlx::query(
        "UPDATE registration_tokens SET consumed_at = now() \
         WHERE token_hash = $1 AND consumed_at IS NULL AND expires_at > now() \
         RETURNING identifier_hmac, alert_email",
    )
    .bind(registration_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    let Some(registration_row) = registration_row else {
        return Err(ApiError::Unauthorized);
    };
    let identifier_hmac: Vec<u8> = registration_row.try_get("identifier_hmac")?;
    let alert_email: Option<String> = registration_row.try_get("alert_email")?;

    let account_result = sqlx::query_scalar::<_, String>(
        "INSERT INTO accounts (username, display_name, alert_email) \
         VALUES (CAST($1 AS citext), $2, $3) RETURNING id::text",
    )
    .bind(&username)
    .bind(request.display_name.trim())
    .bind(alert_email.as_deref())
    .fetch_one(&mut *tx)
    .await;
    let account_id = match account_result {
        Ok(id) => id,
        Err(error) if is_unique_violation(&error) => {
            return Err(ApiError::Conflict("username_taken"));
        }
        Err(error) => return Err(error.into()),
    };

    let identifier_result = sqlx::query(
        "INSERT INTO account_identifiers (account_id, identifier_hmac) VALUES ($1::uuid, $2)",
    )
    .bind(&account_id)
    .bind(identifier_hmac.as_slice())
    .execute(&mut *tx)
    .await;
    match identifier_result {
        Ok(_) => {}
        Err(error) if is_unique_violation(&error) => {
            return Err(ApiError::Conflict("identifier_in_use"));
        }
        Err(error) => return Err(error.into()),
    }

    let device_id: String = sqlx::query_scalar(
        "INSERT INTO devices (account_id, name) VALUES ($1::uuid, $2) RETURNING id::text",
    )
    .bind(&account_id)
    .bind(request.device.name.trim())
    .fetch_one(&mut *tx)
    .await?;

    store_verified_bundle(&mut tx, &device_id, &upload).await?;
    let (access_token, refresh_token) = issue_tokens(&mut tx, &device_id).await?;
    // The address now lives only on the account row; clear the short-lived copy.
    sqlx::query("UPDATE registration_tokens SET alert_email = NULL WHERE token_hash = $1")
        .bind(registration_hash.as_slice())
        .execute(&mut *tx)
        .await?;
    tx.commit().await?;

    Ok((
        StatusCode::CREATED,
        Json(TokenResponse {
            account_id: Some(account_id),
            device_id: Some(device_id),
            access_token: SecretString::new(access_token),
            refresh_token: SecretString::new(refresh_token),
            access_expires_in: ACCESS_TOKEN_TTL_SECS,
            refresh_expires_in: REFRESH_TOKEN_TTL_DAYS * 86_400,
        }),
    ))
}

/// `POST /v1/auth/refresh`: rotates a refresh token; reuse revokes the device.
pub async fn refresh_token(
    State(state): State<GatewayState>,
    Json(request): Json<RefreshRequest>,
) -> Result<Json<TokenResponse>, ApiError> {
    let refresh_token = request.refresh_token.expose();
    if refresh_token.len() > 256 || refresh_token.len() < 16 {
        return Err(ApiError::Unauthorized);
    }
    let hash = AuthConfig::hash_token(refresh_token);
    enforce_rate_limit(&state, &format!("rl:refresh:{}", hex_encode(&hash)), 60, 60).await?;
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT rt.device_id::text, rt.rotated_at IS NOT NULL AS rotated, \
                rt.revoked_at IS NOT NULL AS revoked, rt.expires_at <= now() AS expired, \
                d.revoked_at IS NOT NULL AS device_revoked \
         FROM refresh_tokens rt JOIN devices d ON d.id = rt.device_id \
         WHERE rt.hash = $1 FOR UPDATE OF rt",
    )
    .bind(hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Err(ApiError::Unauthorized);
    };
    let device_id: String = row.try_get("device_id")?;
    let rotated: bool = row.try_get("rotated")?;
    let revoked: bool = row.try_get("revoked")?;
    let expired: bool = row.try_get("expired")?;
    let device_revoked: bool = row.try_get("device_revoked")?;
    if revoked || expired || device_revoked {
        return Err(ApiError::Unauthorized);
    }
    if rotated {
        sqlx::query(
            "UPDATE devices SET revoked_at = now() WHERE id = $1::uuid AND revoked_at IS NULL",
        )
        .bind(&device_id)
        .execute(&mut *tx)
        .await?;
        sqlx::query(
            "UPDATE refresh_tokens SET revoked_at = now() WHERE device_id = $1::uuid AND revoked_at IS NULL",
        )
        .bind(&device_id)
        .execute(&mut *tx)
        .await?;
        sqlx::query(
            "UPDATE access_tokens SET revoked_at = now() WHERE device_id = $1::uuid AND revoked_at IS NULL",
        )
        .bind(&device_id)
        .execute(&mut *tx)
        .await?;
        let _ = state
            .redis()
            .append(&device_id, br#"{"type":"device_revoked"}"#)
            .await;
        tx.commit().await?;
        return Err(ApiError::Unauthorized);
    }

    sqlx::query("UPDATE refresh_tokens SET rotated_at = now() WHERE hash = $1")
        .bind(hash.as_slice())
        .execute(&mut *tx)
        .await?;
    let (access_token, refresh_token) = issue_tokens(&mut tx, &device_id).await?;
    let account_id: Option<String> =
        sqlx::query_scalar("SELECT account_id::text FROM devices WHERE id = $1::uuid")
            .bind(&device_id)
            .fetch_optional(&mut *tx)
            .await?;
    tx.commit().await?;
    if let Some(account_id) = account_id
        && let Err(error) =
            crate::account_lifecycle::touch_account_activity(&state, &account_id).await
    {
        tracing::warn!(error = ?error, "account activity touch failed");
    }
    Ok(Json(TokenResponse {
        account_id: None,
        device_id: None,
        access_token: SecretString::new(access_token),
        refresh_token: SecretString::new(refresh_token),
        access_expires_in: ACCESS_TOKEN_TTL_SECS,
        refresh_expires_in: REFRESH_TOKEN_TTL_DAYS * 86_400,
    }))
}

/// `POST /v1/accounts/lookup-handle`: rotates the authenticated account's
/// lookup handle. The old handle stops resolving immediately.
pub async fn rotate_lookup_handle(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<RotateHandleRequest>,
) -> Result<Json<HandleResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let handle = validate_username(&request.lookup_handle)?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:handle:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    let burner_exists: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM burner_usernames WHERE username = CAST($1 AS citext))",
    )
    .bind(&handle)
    .fetch_one(state.postgres().pool())
    .await?;
    if burner_exists {
        return Err(ApiError::Conflict("handle_taken"));
    }
    let result =
        sqlx::query("UPDATE accounts SET username = CAST($1 AS citext) WHERE id = $2::uuid")
            .bind(&handle)
            .bind(&auth.account_id)
            .execute(state.postgres().pool())
            .await;
    match result {
        Ok(done) if done.rows_affected() == 1 => Ok(Json(HandleResponse {
            lookup_handle: handle,
        })),
        Ok(_) => Err(ApiError::Unauthorized),
        Err(error) if is_unique_violation(&error) => Err(ApiError::Conflict("handle_taken")),
        Err(error) => Err(error.into()),
    }
}

/// `GET /v1/accounts/registration-lock`: reports whether a registration lock is set.
pub async fn get_registration_lock(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<RegistrationLockStatus>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:reglock:get:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        60,
        60,
    )
    .await?;
    let existing: Option<String> =
        sqlx::query_scalar("SELECT registration_lock_hash FROM accounts WHERE id = $1::uuid")
            .bind(&auth.account_id)
            .fetch_one(state.postgres().pool())
            .await?;
    Ok(Json(RegistrationLockStatus {
        enabled: existing.is_some(),
    }))
}

/// `PUT /v1/accounts/registration-lock`: sets or changes the registration lock.
/// Changing an existing lock requires the current PIN.
pub async fn set_registration_lock(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<RegistrationLockRequest>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:reglock:set:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    let existing: Option<String> =
        sqlx::query_scalar("SELECT registration_lock_hash FROM accounts WHERE id = $1::uuid")
            .bind(&auth.account_id)
            .fetch_one(state.postgres().pool())
            .await?;
    if let Some(stored) = existing.as_deref() {
        let current = request
            .current_secret
            .as_ref()
            .ok_or(ApiError::BadRequest("registration_lock_current_required"))?;
        if !AuthConfig::verify_registration_lock(current.expose(), stored) {
            return Err(ApiError::BadRequest("invalid_registration_lock_current"));
        }
    }
    let hash = AuthConfig::hash_registration_lock(request.secret.expose())?;
    sqlx::query("UPDATE accounts SET registration_lock_hash = $1 WHERE id = $2::uuid")
        .bind(&hash)
        .bind(&auth.account_id)
        .execute(state.postgres().pool())
        .await?;
    notify_security_setting_changed(&state, &auth.account_id, "registration_lock", "set").await;
    Ok(StatusCode::NO_CONTENT)
}

/// `DELETE /v1/accounts/registration-lock`: removes the account lock.
/// Removing an existing lock requires the current PIN.
pub async fn delete_registration_lock(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<RegistrationLockRemoveRequest>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:reglock:del:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    let existing: Option<String> =
        sqlx::query_scalar("SELECT registration_lock_hash FROM accounts WHERE id = $1::uuid")
            .bind(&auth.account_id)
            .fetch_one(state.postgres().pool())
            .await?;
    if let Some(stored) = existing.as_deref() {
        let current = request
            .current_secret
            .as_ref()
            .ok_or(ApiError::BadRequest("registration_lock_current_required"))?;
        if !AuthConfig::verify_registration_lock(current.expose(), stored) {
            return Err(ApiError::BadRequest("invalid_registration_lock_current"));
        }
    }
    sqlx::query("UPDATE accounts SET registration_lock_hash = NULL WHERE id = $1::uuid")
        .bind(&auth.account_id)
        .execute(state.postgres().pool())
        .await?;
    notify_security_setting_changed(&state, &auth.account_id, "registration_lock", "removed").await;
    Ok(StatusCode::NO_CONTENT)
}

/// `PUT /v1/accounts/recovery-key`: stores an Argon2id hash of the phrase verifier.
pub async fn set_recovery_key(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<RecoveryKeyRequest>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:reckey:set:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    let hash = AuthConfig::hash_registration_lock(request.verifier.expose())?;
    sqlx::query("UPDATE accounts SET recovery_key_hash = $1 WHERE id = $2::uuid")
        .bind(&hash)
        .bind(&auth.account_id)
        .execute(state.postgres().pool())
        .await?;
    notify_security_setting_changed(&state, &auth.account_id, "recovery_key", "set").await;
    Ok(StatusCode::NO_CONTENT)
}

/// ALR-07: queues a critical alert on every active device after a registration
/// lock or recovery key change.
async fn notify_security_setting_changed(
    state: &GatewayState,
    account_id: &str,
    kind: &str,
    action: &str,
) {
    let payload = serde_json::json!({ "kind": kind, "action": action });
    if let Err(error) =
        crate::account_lifecycle::record_account_alert(state, account_id, "ALR-07", &payload, None)
            .await
    {
        tracing::warn!(error = ?error, "ALR-07 alert could not be queued");
    }
}

/// `POST /v1/auth/recovery`: signs in with the recovery-key verifier instead
/// of a one-time code and returns a registration token for device linking.
pub async fn recovery_sign_in(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Json(request): Json<RecoverySignInRequest>,
) -> Result<Json<VerifyOtpResponse>, ApiError> {
    let identifier = crate::otp::Identifier::parse(&request.identifier)?;
    let id_hmac = state
        .auth()
        .otp_mac(b"otp-identifier-v1", identifier.as_str().as_bytes());
    let key = format!("rl:recovery:signin:{}", hex_encode(&id_hmac));
    enforce_rate_limit(&state, &key, 10, 900).await?;
    let row = sqlx::query(
        "SELECT a.id::text AS account_id, a.recovery_key_hash FROM account_identifiers i \
         JOIN accounts a ON a.id = i.account_id \
         WHERE i.identifier_hmac = $1 AND a.deleted_at IS NULL",
    )
    .bind(id_hmac.as_slice())
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Err(ApiError::Unauthorized);
    };
    let stored: Option<String> = row.try_get("recovery_key_hash")?;
    let Some(stored) = stored else {
        return Err(ApiError::Unauthorized);
    };
    if !AuthConfig::verify_registration_lock(request.verifier.expose(), &stored) {
        return Err(ApiError::Unauthorized);
    }
    let token = AuthConfig::new_token("rt")?;
    let token_hash = AuthConfig::hash_token(&token);
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    sqlx::query(
        "INSERT INTO registration_tokens \
         (token_hash, identifier_hmac, alert_email, expires_at, created_at) \
         VALUES ($1, $2, NULL, to_timestamp($3::double precision) + make_interval(mins => $4), \
                 to_timestamp($3::double precision))",
    )
    .bind(token_hash.as_slice())
    .bind(id_hmac.as_slice())
    .bind(now as f64)
    .bind(REGISTRATION_TOKEN_TTL_MINUTES as i32)
    .execute(state.postgres().pool())
    .await?;
    crate::lifecycle::remember_network_context(&state, &id_hmac, ip).await?;
    Ok(Json(VerifyOtpResponse {
        registration_token: SecretString::new(token),
        expires_in: REGISTRATION_TOKEN_TTL_MINUTES * 60,
    }))
}

/// `PUT /v1/keys/{device_id}`: verifies a key bundle with `sg-crypto` before
/// storing it for an authenticated device.
pub async fn upload_keys(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(device_id): Path<String>,
    Json(request): Json<KeyUploadRequest>,
) -> Result<Json<KeyUploadResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    if !is_uuid(&device_id) || device_id != auth.device_id {
        return Err(ApiError::Forbidden);
    }
    enforce_rate_limit(
        &state,
        &format!(
            "rl:keys:put:{}",
            hex_encode(&AuthConfig::hash_token(&device_id))
        ),
        30,
        60,
    )
    .await?;
    let upload = parse_upload(&request.upload_bundle, &request.one_time_prekeys)?;
    let mut tx = state.postgres().pool().begin().await?;
    let remaining = store_verified_bundle(&mut tx, &device_id, &upload).await?;
    tx.commit().await?;
    Ok(Json(KeyUploadResponse {
        stored: true,
        one_time_prekeys: remaining,
    }))
}

/// `GET /v1/keys/:username`: returns one bundle per active device and consumes
/// one one-time prekey per device.
pub async fn fetch_keys(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(username): Path<String>,
) -> Result<Json<KeysResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:keys:get:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    let username = validate_username(&username)?;
    let target = crate::lifecycle::resolve_account_id(&state, &username).await?;
    let Some(target_id) = target else {
        return Err(ApiError::NotFound);
    };
    let devices: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM devices WHERE account_id = $1::uuid \
         AND approved_at IS NOT NULL AND revoked_at IS NULL ORDER BY created_at, id",
    )
    .bind(&target_id)
    .fetch_all(state.postgres().pool())
    .await?;
    if devices.is_empty() {
        return Err(ApiError::NotFound);
    }

    let mut tx = state.postgres().pool().begin().await?;
    let mut bundles = Vec::with_capacity(devices.len());
    for device_id in devices {
        let bundle = build_device_bundle(&mut tx, &device_id).await?;
        verify_bundle(&bundle)?;
        bundles.push(BundleEntry {
            device_id,
            upload_bundle: STANDARD.encode(bundle_encode(&bundle)),
        });
    }
    tx.commit().await?;
    Ok(Json(KeysResponse { bundles }))
}

/// `GET /v1/keys/count`: returns the authenticated device's remaining OPKs.
pub async fn count_keys(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<CountResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let count: i64 = sqlx::query_scalar(
        "SELECT count(*)::bigint FROM one_time_prekeys WHERE device_id = $1::uuid AND consumed_at IS NULL",
    )
    .bind(&auth.device_id)
    .fetch_one(state.postgres().pool())
    .await?;
    Ok(Json(CountResponse {
        one_time_prekeys: count,
    }))
}

pub(crate) fn parse_upload(
    bundle_text: &str,
    extra: &[OneTimePreKeyUpload],
) -> Result<ParsedUpload, ApiError> {
    if bundle_text.len() > 8_192 || extra.len() > 100 {
        return Err(ApiError::BadRequest("bundle_too_large"));
    }
    let raw = STANDARD
        .decode(bundle_text.trim())
        .map_err(|_| ApiError::BadRequest("malformed_bundle"))?;
    if raw.len() > 4_096 {
        return Err(ApiError::BadRequest("bundle_too_large"));
    }
    let bundle = bundle_decode(&raw).map_err(ApiError::from)?;
    let verified = verify_bundle(&bundle).map_err(ApiError::from)?;
    if verified.pq_signed_prekey.is_none() {
        return Err(ApiError::BadRequest("bundle_missing_pq_prekey"));
    }
    let mut one_time_prekeys = Vec::new();
    let mut seen = BTreeSet::new();
    if let Some(opk) = bundle.one_time_prekey {
        if !seen.insert(opk.id) {
            return Err(ApiError::BadRequest("duplicate_prekey_id"));
        }
        one_time_prekeys.push(opk);
    }
    for item in extra {
        if !seen.insert(item.id) {
            return Err(ApiError::BadRequest("duplicate_prekey_id"));
        }
        let decoded = STANDARD
            .decode(item.public_key.trim())
            .map_err(|_| ApiError::BadRequest("invalid_prekey"))?;
        let key: [u8; BUNDLE_DH_KEY_LEN] = decoded
            .try_into()
            .map_err(|_| ApiError::BadRequest("invalid_prekey"))?;
        one_time_prekeys.push(OneTimePreKeyPublic {
            id: item.id,
            public_key: key,
        });
    }
    if one_time_prekeys.len() > 100 {
        return Err(ApiError::BadRequest("too_many_prekeys"));
    }
    Ok(ParsedUpload {
        bundle,
        one_time_prekeys,
    })
}

pub(crate) async fn store_verified_bundle(
    tx: &mut Transaction<'_, Postgres>,
    device_id: &str,
    upload: &ParsedUpload,
) -> Result<u64, ApiError> {
    let bundle = &upload.bundle;
    let signed = bundle.signed_prekey;
    sqlx::query(
        "INSERT INTO identity_keys (device_id, signing_pub, dh_pub, dh_sig) VALUES ($1::uuid, $2, $3, $4) \
         ON CONFLICT (device_id) DO UPDATE SET signing_pub = EXCLUDED.signing_pub, \
         dh_pub = EXCLUDED.dh_pub, dh_sig = EXCLUDED.dh_sig",
    )
    .bind(device_id)
    .bind(bundle.signing_key.as_slice())
    .bind(bundle.dh_key.as_slice())
    .bind(bundle.dh_signature.as_slice())
    .execute(&mut **tx)
    .await?;

    sqlx::query("DELETE FROM signed_prekeys WHERE device_id = $1::uuid")
        .bind(device_id)
        .execute(&mut **tx)
        .await?;
    sqlx::query(
        "INSERT INTO signed_prekeys (device_id, id, pub, sig, created_at) \
         VALUES ($1::uuid, $2, $3, $4, to_timestamp($5::double precision))",
    )
    .bind(device_id)
    .bind(i32::try_from(signed.id).map_err(|_| ApiError::BadRequest("invalid_prekey_id"))?)
    .bind(signed.public_key.as_slice())
    .bind(signed.signature.as_slice())
    .bind(signed.created_at as f64)
    .execute(&mut **tx)
    .await?;

    sqlx::query("DELETE FROM pq_prekeys WHERE device_id = $1::uuid")
        .bind(device_id)
        .execute(&mut **tx)
        .await?;
    if let Some(pq) = &bundle.pq_signed_prekey {
        sqlx::query(
            "INSERT INTO pq_prekeys (device_id, id, ek, sig, last_resort) VALUES ($1::uuid, $2, $3, $4, false)",
        )
        .bind(device_id)
        .bind(i32::try_from(pq.id).map_err(|_| ApiError::BadRequest("invalid_prekey_id"))?)
        .bind(pq.encapsulation_key.as_slice())
        .bind(pq.signature.as_slice())
        .execute(&mut **tx)
        .await?;
    }

    for opk in &upload.one_time_prekeys {
        sqlx::query(
            "INSERT INTO one_time_prekeys (device_id, id, pub) VALUES ($1::uuid, $2, $3) \
             ON CONFLICT (device_id, id) DO NOTHING",
        )
        .bind(device_id)
        .bind(i32::try_from(opk.id).map_err(|_| ApiError::BadRequest("invalid_prekey_id"))?)
        .bind(opk.public_key.as_slice())
        .execute(&mut **tx)
        .await?;
    }

    let remaining: i64 = sqlx::query_scalar(
        "SELECT count(*)::bigint FROM one_time_prekeys WHERE device_id = $1::uuid AND consumed_at IS NULL",
    )
    .bind(device_id)
    .fetch_one(&mut **tx)
    .await?;
    Ok(u64::try_from(remaining).unwrap_or(0))
}

pub(crate) async fn issue_tokens(
    tx: &mut Transaction<'_, Postgres>,
    device_id: &str,
) -> Result<(String, String), ApiError> {
    let access_token = AuthConfig::new_token("at")?;
    let access_hash = AuthConfig::hash_token(&access_token);
    sqlx::query(
        "INSERT INTO access_tokens (device_id, hash, expires_at) \
         VALUES ($1::uuid, $2, now() + make_interval(secs => $3))",
    )
    .bind(device_id)
    .bind(access_hash.as_slice())
    .bind(ACCESS_TOKEN_TTL_SECS as i32)
    .execute(&mut **tx)
    .await?;
    let refresh_token = AuthConfig::new_token("rf")?;
    let refresh_hash = AuthConfig::hash_token(&refresh_token);
    sqlx::query(
        "INSERT INTO refresh_tokens (device_id, hash, expires_at) \
         VALUES ($1::uuid, $2, now() + make_interval(days => $3))",
    )
    .bind(device_id)
    .bind(refresh_hash.as_slice())
    .bind(REFRESH_TOKEN_TTL_DAYS as i32)
    .execute(&mut **tx)
    .await?;
    Ok((access_token, refresh_token))
}

async fn build_device_bundle(
    tx: &mut Transaction<'_, Postgres>,
    device_id: &str,
) -> Result<IdentityPublicBundle, ApiError> {
    let identity = sqlx::query(
        "SELECT signing_pub, dh_pub, dh_sig FROM identity_keys WHERE device_id = $1::uuid",
    )
    .bind(device_id)
    .fetch_optional(&mut **tx)
    .await?
    .ok_or(ApiError::NotFound)?;
    let signing_key: [u8; 32] = bytes_to_array(identity.try_get("signing_pub")?)?;
    let dh_key: [u8; 32] = bytes_to_array(identity.try_get("dh_pub")?)?;
    let dh_signature: [u8; BUNDLE_SIGNATURE_LEN] = bytes_to_array(identity.try_get("dh_sig")?)?;

    let spk = sqlx::query(
        "SELECT id, pub, sig, EXTRACT(EPOCH FROM created_at)::bigint AS created FROM signed_prekeys \
         WHERE device_id = $1::uuid ORDER BY id DESC LIMIT 1",
    )
    .bind(device_id)
    .fetch_optional(&mut **tx)
    .await?
    .ok_or(ApiError::NotFound)?;
    let spk_id = u32::try_from(spk.try_get::<i32, _>("id")?)
        .map_err(|_| ApiError::BadRequest("invalid_prekey_id"))?;
    let spk_pub: [u8; 32] = bytes_to_array(spk.try_get("pub")?)?;
    let spk_sig: [u8; BUNDLE_SIGNATURE_LEN] = bytes_to_array(spk.try_get("sig")?)?;
    let spk_created = u64::try_from(spk.try_get::<i64, _>("created")?).unwrap_or(0);

    let pq = sqlx::query(
        "SELECT id, ek, sig FROM pq_prekeys WHERE device_id = $1::uuid ORDER BY id DESC LIMIT 1",
    )
    .bind(device_id)
    .fetch_optional(&mut **tx)
    .await?
    .ok_or(ApiError::NotFound)?;
    let pq_id = u32::try_from(pq.try_get::<i32, _>("id")?)
        .map_err(|_| ApiError::BadRequest("invalid_prekey_id"))?;
    let pq_ek: [u8; BUNDLE_PQ_KEY_LEN] = bytes_to_array(pq.try_get("ek")?)?;
    let pq_sig: [u8; BUNDLE_SIGNATURE_LEN] = bytes_to_array(pq.try_get("sig")?)?;

    let opk = sqlx::query(
        "SELECT id, pub FROM one_time_prekeys WHERE device_id = $1::uuid AND consumed_at IS NULL \
         ORDER BY id LIMIT 1 FOR UPDATE",
    )
    .bind(device_id)
    .fetch_optional(&mut **tx)
    .await?;
    let one_time_prekey = if let Some(opk) = opk {
        let opk_id = u32::try_from(opk.try_get::<i32, _>("id")?)
            .map_err(|_| ApiError::BadRequest("invalid_prekey_id"))?;
        let opk_pub: [u8; 32] = bytes_to_array(opk.try_get("pub")?)?;
        sqlx::query(
            "UPDATE one_time_prekeys SET consumed_at = now() WHERE device_id = $1::uuid AND id = $2",
        )
        .bind(device_id)
        .bind(i32::try_from(opk_id).unwrap_or(0))
        .execute(&mut **tx)
        .await?;
        Some(OneTimePreKeyPublic {
            id: opk_id,
            public_key: opk_pub,
        })
    } else {
        None
    };

    Ok(IdentityPublicBundle {
        signing_key,
        dh_key,
        dh_signature,
        signed_prekey: SignedPreKeyPublic {
            id: spk_id,
            public_key: spk_pub,
            created_at: spk_created,
            signature: spk_sig,
        },
        pq_signed_prekey: Some(PqSignedPreKeyPublic {
            id: pq_id,
            encapsulation_key: pq_ek,
            signature: pq_sig,
        }),
        one_time_prekey,
    })
}

fn bytes_to_array<const N: usize>(bytes: Vec<u8>) -> Result<[u8; N], ApiError> {
    bytes
        .try_into()
        .map_err(|_| ApiError::BadRequest("malformed_stored_key"))
}

pub(crate) fn validate_username(raw: &str) -> Result<String, ApiError> {
    let username = raw.trim();
    if !(3..=32).contains(&username.len()) {
        return Err(ApiError::BadRequest("invalid_lookup_handle"));
    }
    let mut bytes = username.bytes();
    let Some(first) = bytes.next() else {
        return Err(ApiError::BadRequest("invalid_lookup_handle"));
    };
    if !first.is_ascii_lowercase()
        || !username
            .bytes()
            .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'_')
    {
        return Err(ApiError::BadRequest("invalid_lookup_handle"));
    }
    if RESERVED_USERNAMES.contains(&username) {
        return Err(ApiError::BadRequest("reserved_lookup_handle"));
    }
    Ok(username.to_owned())
}

pub(crate) fn validate_display_name(raw: &str) -> Result<(), ApiError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.len() > 80 || trimmed.chars().any(|ch| ch.is_control()) {
        return Err(ApiError::BadRequest("invalid_display_name"));
    }
    Ok(())
}

fn generate_six_digit_code() -> Result<String, ApiError> {
    let mut bytes = [0_u8; 4];
    getrandom::fill(&mut bytes).map_err(|_| ApiError::Internal)?;
    let value = u32::from_be_bytes(bytes) % 1_000_000;
    Ok(format!("{value:06}"))
}

pub(crate) fn is_unique_violation(error: &sqlx::Error) -> bool {
    error
        .as_database_error()
        .is_some_and(|db| db.is_unique_violation())
}

/// Returns the seconds left in the 30-day username cooldown, or `None` when a
/// change is allowed now. SG:ACC-10
#[must_use]
pub fn username_cooldown_remaining(changed_at: Option<i64>, now: i64) -> Option<u64> {
    let changed_at = changed_at?;
    let next_change_at = changed_at.saturating_add(USERNAME_COOLDOWN_SECS);
    if next_change_at > now {
        u64::try_from(next_change_at.saturating_sub(now)).ok()
    } else {
        None
    }
}

/// Query for `GET /v1/accounts/username`.
#[derive(Deserialize)]
pub struct UsernameCheckQuery {
    /// Username to check for availability.
    pub username: String,
}

/// Availability answer for a candidate username.
#[derive(Serialize)]
pub struct UsernameCheckResponse {
    /// Normalized candidate username.
    pub username: String,
    /// True when the authenticated account can take the username now.
    pub available: bool,
    /// Stable reason code when unavailable (`same`, `taken`, `reserved`, `burner`).
    pub reason: Option<&'static str>,
    /// True when the candidate is the account's own reserved old username.
    pub reclaimable: bool,
    /// Unix seconds until the account's own reservation expires.
    pub reserved_until: Option<i64>,
}

/// Request body for `PUT /v1/accounts/username`.
#[derive(Deserialize)]
pub struct ChangeUsernameRequest {
    /// New username to claim.
    pub username: String,
}

/// Result of a successful username change.
#[derive(Serialize)]
pub struct UsernameChangeResponse {
    /// New username.
    pub username: String,
    /// Unix seconds when the change landed.
    pub changed_at: i64,
    /// Unix seconds when the next change is allowed.
    pub next_change_at: i64,
    /// Previous username held only for this account.
    pub reserved_username: String,
    /// Unix seconds when the old username reservation ends.
    pub reserved_until: i64,
}

/// `GET /v1/accounts/username`: instant availability with the 30-day
/// reservation rules and the account's own reclaimable old username. SG:ACC-10
pub async fn check_username(
    State(state): State<GatewayState>,
    parts: Parts,
    Query(query): Query<UsernameCheckQuery>,
) -> Result<Json<UsernameCheckResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:uname:check:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        3_600,
    )
    .await?;
    let username = validate_username(&query.username)?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let pool = state.postgres().pool();
    let current: String = sqlx::query_scalar(
        "SELECT username::text FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(pool)
    .await?
    .ok_or(ApiError::Unauthorized)?;
    if current == username {
        return Ok(Json(UsernameCheckResponse {
            username,
            available: false,
            reason: Some("same"),
            reclaimable: false,
            reserved_until: None,
        }));
    }
    let reservation = sqlx::query(
        "SELECT account_id::text, EXTRACT(EPOCH FROM reserved_until)::bigint AS until \
         FROM reserved_usernames WHERE username = CAST($1 AS citext)",
    )
    .bind(&username)
    .fetch_optional(pool)
    .await?;
    if let Some(row) = reservation {
        let owner: String = row.try_get("account_id")?;
        let until: i64 = row.try_get("until")?;
        if until > now {
            if owner == auth.account_id {
                return Ok(Json(UsernameCheckResponse {
                    username,
                    available: true,
                    reason: None,
                    reclaimable: true,
                    reserved_until: Some(until),
                }));
            }
            return Ok(Json(UsernameCheckResponse {
                username,
                available: false,
                reason: Some("reserved"),
                reclaimable: false,
                reserved_until: None,
            }));
        }
        sqlx::query(
            "DELETE FROM reserved_usernames \
             WHERE username = CAST($1 AS citext) AND reserved_until <= to_timestamp($2::double precision)",
        )
        .bind(&username)
        .bind(now as f64)
        .execute(pool)
        .await?;
    }
    let taken: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM accounts \
         WHERE username = CAST($1 AS citext) AND id <> $2::uuid AND deleted_at IS NULL)",
    )
    .bind(&username)
    .bind(&auth.account_id)
    .fetch_one(pool)
    .await?;
    if taken {
        return Ok(Json(UsernameCheckResponse {
            username,
            available: false,
            reason: Some("taken"),
            reclaimable: false,
            reserved_until: None,
        }));
    }
    let burner: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM burner_usernames \
         WHERE username = CAST($1 AS citext) AND revoked_at IS NULL \
           AND expires_at > to_timestamp($2::double precision))",
    )
    .bind(&username)
    .bind(now as f64)
    .fetch_one(pool)
    .await?;
    if burner {
        return Ok(Json(UsernameCheckResponse {
            username,
            available: false,
            reason: Some("burner"),
            reclaimable: false,
            reserved_until: None,
        }));
    }
    Ok(Json(UsernameCheckResponse {
        username,
        available: true,
        reason: None,
        reclaimable: false,
        reserved_until: None,
    }))
}

/// `PUT /v1/accounts/username`: changes the username with a 30-day cooldown
/// and reserves the old username for this account for 30 days. SG:ACC-10
pub async fn change_username(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<ChangeUsernameRequest>,
) -> Result<Json<UsernameChangeResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:uname:change:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    let username = validate_username(&request.username)?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT username::text, \
         EXTRACT(EPOCH FROM username_changed_at)::bigint AS changed_at \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL FOR UPDATE",
    )
    .bind(&auth.account_id)
    .fetch_optional(&mut *tx)
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let current: String = row.try_get("username")?;
    let changed_at: Option<i64> = row.try_get("changed_at")?;
    if current == username {
        return Err(ApiError::Conflict("username_same"));
    }
    if let Some(remaining) = username_cooldown_remaining(changed_at, now) {
        return Err(ApiError::UsernameCooldown(remaining));
    }
    let reservation = sqlx::query(
        "SELECT account_id::text, EXTRACT(EPOCH FROM reserved_until)::bigint AS until \
         FROM reserved_usernames WHERE username = CAST($1 AS citext) FOR UPDATE",
    )
    .bind(&username)
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = reservation {
        let owner: String = row.try_get("account_id")?;
        let until: i64 = row.try_get("until")?;
        if until > now && owner != auth.account_id {
            return Err(ApiError::Conflict("username_reserved"));
        }
    }
    let taken: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM accounts \
         WHERE username = CAST($1 AS citext) AND id <> $2::uuid AND deleted_at IS NULL)",
    )
    .bind(&username)
    .bind(&auth.account_id)
    .fetch_one(&mut *tx)
    .await?;
    if taken {
        return Err(ApiError::Conflict("username_taken"));
    }
    let burner: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM burner_usernames \
         WHERE username = CAST($1 AS citext) AND revoked_at IS NULL \
           AND expires_at > to_timestamp($2::double precision))",
    )
    .bind(&username)
    .bind(now as f64)
    .fetch_one(&mut *tx)
    .await?;
    if burner {
        return Err(ApiError::Conflict("username_taken"));
    }
    // Drop a stale or own reservation for the new name before claiming it.
    sqlx::query("DELETE FROM reserved_usernames WHERE username = CAST($1 AS citext)")
        .bind(&username)
        .execute(&mut *tx)
        .await?;
    let next_change_at = now.saturating_add(USERNAME_COOLDOWN_SECS);
    let update = sqlx::query(
        "UPDATE accounts SET username = CAST($1 AS citext), \
         username_changed_at = to_timestamp($2::double precision) \
         WHERE id = $3::uuid",
    )
    .bind(&username)
    .bind(now as f64)
    .bind(&auth.account_id)
    .execute(&mut *tx)
    .await;
    match update {
        Ok(done) if done.rows_affected() == 1 => {}
        Ok(_) => return Err(ApiError::Unauthorized),
        Err(error) if is_unique_violation(&error) => {
            return Err(ApiError::Conflict("username_taken"));
        }
        Err(error) => return Err(error.into()),
    }
    sqlx::query(
        "INSERT INTO reserved_usernames (username, account_id, reserved_until, created_at) \
         VALUES (CAST($1 AS citext), $2::uuid, to_timestamp($3::double precision), \
                 to_timestamp($4::double precision)) \
         ON CONFLICT (username) DO UPDATE SET account_id = EXCLUDED.account_id, \
           reserved_until = EXCLUDED.reserved_until, created_at = EXCLUDED.created_at",
    )
    .bind(&current)
    .bind(&auth.account_id)
    .bind(next_change_at as f64)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok(Json(UsernameChangeResponse {
        username,
        changed_at: now,
        next_change_at,
        reserved_username: current,
        reserved_until: next_change_at,
    }))
}
