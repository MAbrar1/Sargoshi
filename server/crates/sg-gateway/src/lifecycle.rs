//! @summary Device lifecycle endpoints: signed new-device approval with 24-hour fallback, contact links, burner usernames, remote wipe flags and lifecycle clock (SG:ENG-24).
use std::collections::BTreeSet;
use std::net::IpAddr;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::Json;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::{Deserialize, Serialize};
use serde_json::{Value, json};
use sha2::{Digest, Sha256};
use sqlx::{Postgres, Row, Transaction};

use sg_crypto::asymmetric::{Ed25519Signature, Ed25519VerifyingKey};

use crate::GatewayState;
use crate::accounts::{self, DeviceUpload};
use crate::error::ApiError;
use crate::security::{
    ACCESS_TOKEN_TTL_SECS, AuthConfig, ClientIp, REFRESH_TOKEN_TTL_DAYS, SecretString,
    authenticate, enforce_rate_limit, hex_encode, is_uuid,
};

/// Lifetime of a pending new-device approval in seconds (24 hours).
pub const APPROVAL_TTL_SECS: u64 = 24 * 60 * 60;
/// Signature context for a signed approval decision.
pub const APPROVAL_SIGN_CONTEXT: &[u8] = b"Sargoshi/DeviceApproval/v1";
/// Signature context for a remote wipe command signed by the requesting device.
pub const WIPE_SIGN_CONTEXT: &[u8] = b"Sargoshi/RemoteWipe/v1";
/// Subject for the content-free 24-hour approval fallback email.
pub const FALLBACK_EMAIL_SUBJECT: &str = "Sargoshi security alert";
/// Content-free body for the 24-hour approval fallback email.
pub const FALLBACK_EMAIL_BODY: &str = "A new device is waiting for approval on your Sargoshi account after 24 hours. Open Sargoshi to approve or deny it. If this was not you, deny the request and review your account security.";
/// Window in seconds during which a remote wipe sign-out can be undone.
pub const WIPE_UNDO_SECS: u64 = 600;
/// How often the gateway binary checks pending approvals for the 24-hour fallback.
pub const APPROVAL_FALLBACK_INTERVAL_SECS: u64 = 60;
/// Weekly contact-link lifetime in seconds.
pub const CONTACT_LINK_WEEKLY_SECS: u64 = 7 * 24 * 60 * 60;
/// Monthly contact-link lifetime in seconds (30 days).
pub const CONTACT_LINK_MONTHLY_SECS: u64 = 30 * 24 * 60 * 60;
/// Maximum burner username lifetime in seconds (30 days).
pub const MAX_BURNER_TTL_SECS: u64 = 30 * 24 * 60 * 60;
/// Minimum burner username lifetime in seconds (60 seconds).
pub const MIN_BURNER_TTL_SECS: u64 = 60;
const NETWORK_CONTEXT_TTL_SECS: u64 = 86_400;
const CODE_REQUEST_WINDOW_SECS: i64 = 900;
const MAX_IDEMPOTENCY_KEY_LEN: usize = 128;
const MATCH_EMOJI: [&str; 8] = ["🍎", "🌙", "⭐", "🔥", "🌊", "🍀", "🔔", "🐢"];

/// Clock used by lifecycle decisions so tests can control approval and wipe time.
pub trait GatewayClock: Send + Sync {
    /// Returns the current Unix time in seconds.
    fn now_unix(&self) -> u64;
}

/// Production clock backed by the system clock.
#[derive(Debug, Default, Clone, Copy)]
pub struct SystemClock;

impl GatewayClock for SystemClock {
    fn now_unix(&self) -> u64 {
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|duration| duration.as_secs())
            .unwrap_or(0)
    }
}

/// Report from one 24-hour fallback sweep.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ApprovalFallbackReport {
    /// Pending requests that crossed the 24-hour mark in this sweep.
    pub requests_alerted: usize,
    /// Existing devices that received a fallback alert.
    pub devices_alerted: usize,
    /// Security email alerts delivered for expired requests.
    pub emails_sent: usize,
}

/// Request body for `POST /v1/devices/link-requests`.
#[derive(Deserialize)]
pub struct LinkRequest {
    /// Registration token returned by `POST /v1/auth/verify`.
    pub registration_token: SecretString,
    /// New device name and verified key bundle.
    pub device: DeviceUpload,
}

/// Stored, non-secret approval state returned for a pending link request.
#[derive(Clone, Serialize, Deserialize)]
pub struct LinkRequestState {
    /// Pending approval UUID.
    pub approval_id: String,
    /// `pending`, `approved` or `denied`.
    pub status: String,
    /// Creation time in Unix seconds.
    pub created_at: i64,
    /// 24-hour expiry time in Unix seconds.
    pub expires_at: i64,
    /// Four-emoji match code shown on both devices.
    pub match_code: String,
    /// Plain heuristic signals; they never block approval.
    pub signals: Vec<String>,
}

/// Request body for `POST /v1/devices/link-requests/{id}/poll`.
#[derive(Deserialize)]
pub struct PollLinkRequest {
    /// Poll token returned once when the link request was created.
    pub poll_token: SecretString,
}

/// Request body for `POST /v1/devices/link-requests/{id}/fallback`.
#[derive(Deserialize)]
pub struct FallbackLinkRequest {
    /// Fresh registration token created after the 24-hour expiry.
    pub registration_token: SecretString,
}

/// Request body for `POST /v1/devices/approvals/{id}/decision`.
#[derive(Deserialize)]
pub struct ApprovalDecisionRequest {
    /// `approve` or `deny`.
    pub decision: String,
    /// Base64 Ed25519 signature from the approving device's identity key.
    pub signature: String,
}

/// Request body for `POST /v1/accounts/contact-link`.
#[derive(Deserialize)]
pub struct RotateContactLinkRequest {
    /// Rotation schedule: `weekly`, `monthly` or `manual`.
    pub schedule: String,
}

/// Request body for `POST /v1/accounts/burners`.
#[derive(Deserialize)]
pub struct CreateBurnerRequest {
    /// Temporary lowercase username.
    pub username: String,
    /// Lifetime in seconds (60 to 30 days).
    pub ttl_seconds: u64,
}

/// Request body for `POST /v1/devices/{id}/wipe`.
#[derive(Deserialize)]
pub struct RemoteWipeRequest {
    /// Must be true; confirms the person saw the wipe warning.
    pub confirm: bool,
    /// Client-generated UUID that identifies this wipe command.
    pub wipe_id: String,
    /// Base64 Ed25519 signature from the requesting device's identity key.
    pub signature: String,
}

/// Request body for `POST /v1/devices/wipe/{id}/ack`.
#[derive(Deserialize)]
pub struct WipeAckRequest {
    /// Optional signed receipt from the wiped device.
    pub receipt: Option<String>,
}

fn now_i64(state: &GatewayState) -> i64 {
    i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX)
}

/// Records the coarse network context digest for an identifier after OTP verification.
/// The digest stays in Redis for at most 24 hours; the raw IP is never stored here.
pub(crate) async fn remember_network_context(
    state: &GatewayState,
    identifier_hmac: &[u8],
    ip: Option<IpAddr>,
) -> Result<(), ApiError> {
    let key = format!("ctx:net:{}", hex_encode(identifier_hmac));
    let digest = network_context_digest(state.auth(), ip);
    state
        .redis()
        .set_with_expiry(&key, NETWORK_CONTEXT_TTL_SECS, &digest)
        .await?;
    Ok(())
}

/// Resolves an account by current username or an active, unexpired burner username.
pub(crate) async fn resolve_account_id(
    state: &GatewayState,
    username: &str,
) -> Result<Option<String>, ApiError> {
    let now = now_i64(state);
    let id = sqlx::query_scalar::<_, String>(
        "SELECT a.id::text FROM accounts a \
         WHERE a.username = CAST($1 AS citext) AND a.deleted_at IS NULL \
         UNION ALL \
         SELECT a.id::text FROM burner_usernames b \
         JOIN accounts a ON a.id = b.account_id \
         WHERE b.username = CAST($1 AS citext) AND b.revoked_at IS NULL \
           AND EXTRACT(EPOCH FROM b.expires_at) > $2::double precision \
           AND a.deleted_at IS NULL \
         LIMIT 1",
    )
    .bind(username)
    .bind(now as f64)
    .fetch_optional(state.postgres().pool())
    .await?;
    Ok(id)
}

/// `POST /v1/devices/link-requests`: starts a new-device approval for an existing
/// account. Requires `Idempotency-Key`, consumes the registration token once and
/// returns a poll token plus heuristic link-scam signals.
pub async fn create_link_request(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    parts: Parts,
    Json(request): Json<LinkRequest>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    accounts::validate_display_name(&request.device.name)?;
    let upload = accounts::parse_upload(
        &request.device.upload_bundle,
        &request.device.one_time_prekeys,
    )?;
    let token = request.registration_token.expose();
    if token.is_empty() || token.len() > 256 {
        return Err(ApiError::Unauthorized);
    }
    let registration_hash = AuthConfig::hash_token(token);
    let device_json = serde_json::to_vec(&json!({
        "name": request.device.name.trim(),
        "upload_bundle": request.device.upload_bundle.trim(),
        "one_time_prekeys": request.device.one_time_prekeys,
    }))
    .map_err(|_| ApiError::Internal)?;
    let mut hasher = Sha256::new();
    hasher.update(registration_hash);
    hasher.update(&device_json);
    let request_hash: [u8; 32] = hasher.finalize().into();

    let mut tx = state.postgres().pool().begin().await?;
    let token_row = sqlx::query(
        "SELECT identifier_hmac, consumed_at IS NOT NULL AS consumed, \
                expires_at <= now() AS expired \
         FROM registration_tokens WHERE token_hash = $1",
    )
    .bind(registration_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    let Some(token_row) = token_row else {
        return Err(ApiError::Unauthorized);
    };
    let identifier_hmac: Vec<u8> = token_row.try_get("identifier_hmac")?;
    let consumed: bool = token_row.try_get("consumed")?;
    let token_expired: bool = token_row.try_get("expired")?;
    let account_id: Option<String> = sqlx::query_scalar(
        "SELECT a.id::text FROM account_identifiers i \
         JOIN accounts a ON a.id = i.account_id \
         WHERE i.identifier_hmac = $1 AND a.deleted_at IS NULL",
    )
    .bind(identifier_hmac.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    let Some(account_id) = account_id else {
        return Err(ApiError::NotFound);
    };

    enforce_rate_limit(
        &state,
        &format!("rl:link:req:id:{}", hex_encode(&identifier_hmac)),
        10,
        3_600,
    )
    .await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:link:req:ip:{}",
            network_context_digest(state.auth(), ip)
        ),
        30,
        3_600,
    )
    .await?;

    let lock_scope = format!("link-req:{account_id}:{}", hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT request_hash, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = 'device_link_request' AND key_hash = $2",
    )
    .bind(&account_id)
    .bind(key_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = existing {
        let stored_hash: Vec<u8> = row.try_get("request_hash")?;
        if stored_hash.as_slice() != request_hash.as_slice() {
            return Err(ApiError::Conflict("idempotency_key_reused"));
        }
        let body_text: String = row.try_get("response_body")?;
        let stored: LinkRequestState =
            serde_json::from_str(&body_text).map_err(|_| ApiError::Internal)?;
        let poll_token = derive_poll_token(&state, &stored.approval_id, &account_id);
        tx.commit().await?;
        return Ok((
            StatusCode::CREATED,
            Json(with_poll_token(&stored, &poll_token)?),
        ));
    }
    if consumed || token_expired {
        return Err(ApiError::Unauthorized);
    }
    let consumed_rows = sqlx::query(
        "UPDATE registration_tokens SET consumed_at = now(), alert_email = NULL \
         WHERE token_hash = $1 AND consumed_at IS NULL AND expires_at > now()",
    )
    .bind(registration_hash.as_slice())
    .execute(&mut *tx)
    .await?;
    if consumed_rows.rows_affected() != 1 {
        return Err(ApiError::Unauthorized);
    }

    let now = now_i64(&state);
    let expires_at =
        now.saturating_add(i64::try_from(APPROVAL_TTL_SECS).map_err(|_| ApiError::Internal)?);
    let recent_code: bool = sqlx::query_scalar(
        "SELECT EXISTS(SELECT 1 FROM otp_challenges \
         WHERE identifier_hmac = $1 \
           AND EXTRACT(EPOCH FROM created_at) >= $2::double precision - $3::double precision)",
    )
    .bind(identifier_hmac.as_slice())
    .bind(now as f64)
    .bind(CODE_REQUEST_WINDOW_SECS as f64)
    .fetch_one(&mut *tx)
    .await?;
    let context_key = format!("ctx:net:{}", hex_encode(&identifier_hmac));
    let stored_context = state.redis().get(&context_key).await?;
    let current_context = network_context_digest(state.auth(), ip);
    let mut signals = Vec::new();
    if recent_code {
        signals.push("recent_code_request".to_owned());
    }
    if stored_context.as_deref() != Some(current_context.as_str()) {
        signals.push("unfamiliar_context".to_owned());
    }
    let call_key = format!("call:active:{account_id}");
    if state.redis().get(&call_key).await?.is_some() {
        signals.push("active_call".to_owned());
    }
    let linked_devices: i64 = sqlx::query_scalar(
        "SELECT count(*)::bigint FROM devices \
         WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL",
    )
    .bind(&account_id)
    .fetch_one(&mut *tx)
    .await?;
    if linked_devices >= crate::devices::MAX_LINKED_DEVICES {
        return Err(ApiError::Conflict("device_limit_reached"));
    }

    let device_id = random_uuid()?;
    let platform = crate::devices::sanitize_platform(request.device.platform.as_deref());
    let app_version = crate::devices::sanitize_app_version(request.device.app_version.as_deref());
    let ip_cls = crate::devices::ip_class(ip);
    let place_cls = crate::devices::location_class(ip);
    sqlx::query(
        "INSERT INTO devices \
         (id, account_id, name, approved_at, approval_state, platform, app_version, \
          location_class, last_ip_class) \
         VALUES ($1::uuid, $2::uuid, $3, NULL, 'pending', $4, $5, $6, $7)",
    )
    .bind(&device_id)
    .bind(&account_id)
    .bind(request.device.name.trim())
    .bind(&platform)
    .bind(&app_version)
    .bind(place_cls)
    .bind(ip_cls)
    .execute(&mut *tx)
    .await?;
    accounts::store_verified_bundle(&mut tx, &device_id, &upload).await?;

    let approval_id = random_uuid()?;
    let poll_token = derive_poll_token(&state, &approval_id, &account_id);
    let poll_hash = AuthConfig::hash_token(&poll_token);
    let match_code = generate_match_code()?;
    sqlx::query(
        "INSERT INTO device_link_requests \
         (id, account_id, identifier_hmac, device_id, poll_token_hash, match_code, status, \
          signals, created_at, expires_at) \
         VALUES ($1::uuid, $2::uuid, $3, $4::uuid, $5, $6, 'pending', $7, \
                 to_timestamp($8::double precision), to_timestamp($9::double precision))",
    )
    .bind(&approval_id)
    .bind(&account_id)
    .bind(identifier_hmac.as_slice())
    .bind(&device_id)
    .bind(poll_hash.as_slice())
    .bind(&match_code)
    .bind(&signals)
    .bind(now as f64)
    .bind(expires_at as f64)
    .execute(&mut *tx)
    .await?;

    let stored = LinkRequestState {
        approval_id,
        status: "pending".to_owned(),
        created_at: now,
        expires_at,
        match_code,
        signals,
    };
    let stored_text = serde_json::to_string(&stored).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, 'device_link_request', $2, $3, 201, $4)",
    )
    .bind(&account_id)
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(stored_text)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    let alerted: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM devices \
         WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL \
         ORDER BY created_at, id",
    )
    .bind(&account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    if !alerted.is_empty() {
        let alert = json!({
            "type": "device_link_request",
            "approval_id": stored.approval_id,
            "device_name": request.device.name.trim(),
            "signals": stored.signals,
        });
        let bytes = serde_json::to_vec(&alert).map_err(|_| ApiError::Internal)?;
        for existing in &alerted {
            state.redis().append(existing, &bytes).await?;
        }
        crate::relay::schedule_wake_ups(&state, alerted);
    }
    Ok((
        StatusCode::CREATED,
        Json(with_poll_token(&stored, &poll_token)?),
    ))
}

/// `POST /v1/devices/link-requests/{id}/poll`: returns pending/denied status or
/// the approved device's deterministic, idempotent tokens.
pub async fn poll_link_request(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Path(id): Path<String>,
    Json(request): Json<PollLinkRequest>,
) -> Result<Json<Value>, ApiError> {
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    enforce_rate_limit(
        &state,
        &format!(
            "rl:link:poll:id:{}",
            hex_encode(&AuthConfig::hash_token(&id))
        ),
        120,
        60,
    )
    .await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:link:poll:ip:{}",
            network_context_digest(state.auth(), ip)
        ),
        120,
        60,
    )
    .await?;
    let poll_token = request.poll_token.expose();
    if poll_token.is_empty() || poll_token.len() > 256 {
        return Err(ApiError::BadRequest("invalid_poll_token"));
    }
    let poll_hash = AuthConfig::hash_token(poll_token);
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT l.account_id::text, l.device_id::text, l.status, l.match_code, \
                EXTRACT(EPOCH FROM l.expires_at)::bigint AS expires_at, \
                d.revoked_at IS NOT NULL AS revoked, a.deleted_at IS NOT NULL AS deleted, \
                a.username::text AS username, a.display_name AS display_name \
         FROM device_link_requests l \
         JOIN devices d ON d.id = l.device_id \
         JOIN accounts a ON a.id = l.account_id \
         WHERE l.id = $1::uuid AND l.poll_token_hash = $2",
    )
    .bind(&id)
    .bind(poll_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let account_id: String = row.try_get("account_id")?;
    let device_id: String = row.try_get("device_id")?;
    let status: String = row.try_get("status")?;
    let match_code: String = row.try_get("match_code")?;
    let expires_at: i64 = row.try_get("expires_at")?;
    let revoked: bool = row.try_get("revoked")?;
    let deleted: bool = row.try_get("deleted")?;
    if deleted {
        return Err(ApiError::NotFound);
    }
    match status.as_str() {
        "approved" => {
            if revoked {
                return Err(ApiError::Conflict("device_revoked"));
            }
            let now = now_i64(&state);
            let (access_token, refresh_token) =
                insert_link_tokens(&state, &mut tx, &id, &account_id, &device_id, now).await?;
            sqlx::query(
                "UPDATE device_link_requests SET tokens_issued_at = COALESCE(tokens_issued_at, \
                 to_timestamp($2::double precision)) WHERE id = $1::uuid",
            )
            .bind(&id)
            .bind(now as f64)
            .execute(&mut *tx)
            .await?;
            let username: String = row.try_get("username")?;
            let display_name: String = row.try_get("display_name")?;
            tx.commit().await?;
            Ok(Json(json!({
                "approval_id": id,
                "status": "approved",
                "account_id": account_id,
                "device_id": device_id,
                "username": username,
                "display_name": display_name,
                "access_token": access_token.expose(),
                "refresh_token": refresh_token.expose(),
                "access_expires_in": ACCESS_TOKEN_TTL_SECS,
                "refresh_expires_in": REFRESH_TOKEN_TTL_DAYS * 86_400,
            })))
        }
        "denied" => {
            tx.commit().await?;
            Ok(Json(json!({ "approval_id": id, "status": "denied" })))
        }
        _ => {
            let now = now_i64(&state);
            tx.commit().await?;
            Ok(Json(json!({
                "approval_id": id,
                "status": "pending",
                "match_code": match_code,
                "expires_at": expires_at,
                "fallback_available": now >= expires_at,
            })))
        }
    }
}

/// `POST /v1/devices/link-requests/{id}/fallback`: completes a pending approval
/// after 24 hours only when the new device passes a second OTP verification.
pub async fn fallback_link_request(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Path(id): Path<String>,
    Json(request): Json<FallbackLinkRequest>,
) -> Result<Json<Value>, ApiError> {
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    enforce_rate_limit(
        &state,
        &format!(
            "rl:link:fallback:id:{}",
            hex_encode(&AuthConfig::hash_token(&id))
        ),
        10,
        60,
    )
    .await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:link:fallback:ip:{}",
            network_context_digest(state.auth(), ip)
        ),
        30,
        60,
    )
    .await?;
    let token = request.registration_token.expose();
    if token.is_empty() || token.len() > 256 {
        return Err(ApiError::Unauthorized);
    }
    let token_hash = AuthConfig::hash_token(token);
    let mut tx = state.postgres().pool().begin().await?;
    let link = sqlx::query(
        "SELECT account_id::text, identifier_hmac, device_id::text, status, decision_source, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at \
         FROM device_link_requests WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(link) = link else {
        return Err(ApiError::NotFound);
    };
    let account_id: String = link.try_get("account_id")?;
    let identifier_hmac: Vec<u8> = link.try_get("identifier_hmac")?;
    let device_id: String = link.try_get("device_id")?;
    let status: String = link.try_get("status")?;
    let decision_source: Option<String> = link.try_get("decision_source")?;
    let expires_at: i64 = link.try_get("expires_at")?;
    if status == "approved" && decision_source.as_deref() == Some("fallback") {
        tx.commit().await?;
        return Ok(Json(json!({ "approval_id": id, "status": "approved" })));
    }
    if status != "pending" {
        return Err(ApiError::Conflict("already_decided"));
    }
    let now = now_i64(&state);
    if now < expires_at {
        return Err(ApiError::Conflict("approval_not_expired"));
    }
    let token_row = sqlx::query(
        "SELECT identifier_hmac, EXTRACT(EPOCH FROM created_at)::bigint AS created_at \
         FROM registration_tokens \
         WHERE token_hash = $1 AND consumed_at IS NULL AND expires_at > now()",
    )
    .bind(token_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    let Some(token_row) = token_row else {
        return Err(ApiError::Unauthorized);
    };
    let token_identifier: Vec<u8> = token_row.try_get("identifier_hmac")?;
    let token_created_at: i64 = token_row.try_get("created_at")?;
    if token_identifier.as_slice() != identifier_hmac.as_slice() || token_created_at < expires_at {
        return Err(ApiError::Unauthorized);
    }
    let consumed_rows = sqlx::query(
        "UPDATE registration_tokens SET consumed_at = now(), alert_email = NULL \
         WHERE token_hash = $1 AND consumed_at IS NULL AND expires_at > now()",
    )
    .bind(token_hash.as_slice())
    .execute(&mut *tx)
    .await?;
    if consumed_rows.rows_affected() != 1 {
        return Err(ApiError::Unauthorized);
    }
    sqlx::query(
        "UPDATE devices SET approved_at = to_timestamp($2::double precision), \
         approval_state = 'approved' WHERE id = $1::uuid",
    )
    .bind(&device_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE device_link_requests SET status = 'approved', \
         decided_at = to_timestamp($2::double precision), decision_source = 'fallback', \
         completed_at = to_timestamp($2::double precision) WHERE id = $1::uuid",
    )
    .bind(&id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;

    let alert = json!({
        "type": "device_linked",
        "approval_id": id,
        "device_id": device_id,
        "source": "fallback_24h",
    });
    if let Ok(alerted) = queue_alert(&state, &account_id, Some(&device_id), &alert).await {
        crate::relay::schedule_wake_ups(&state, alerted);
    }
    send_fallback_email(&state, &account_id).await;
    Ok(Json(json!({ "approval_id": id, "status": "approved" })))
}

/// `GET /v1/devices/approvals`: pending approvals for the account, with match
/// codes and heuristic scam signals.
pub async fn list_pending_approvals(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:approvals:list:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    let now = now_i64(&state);
    let rows = sqlx::query(
        "SELECT l.id::text AS approval_id, l.device_id::text, d.name, d.platform, \
                d.app_version, d.location_class, d.last_ip_class, l.match_code, l.signals, \
                EXTRACT(EPOCH FROM l.created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM l.expires_at)::bigint AS expires_at \
         FROM device_link_requests l \
         JOIN devices d ON d.id = l.device_id \
         WHERE l.account_id = $1::uuid AND l.status = 'pending' \
           AND EXTRACT(EPOCH FROM l.expires_at) > $2::double precision \
         ORDER BY l.created_at DESC LIMIT 50",
    )
    .bind(&auth.account_id)
    .bind(now as f64)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut approvals = Vec::with_capacity(rows.len());
    for row in rows {
        let signals: Vec<String> = row.try_get("signals")?;
        approvals.push(json!({
            "approval_id": row.try_get::<String, _>("approval_id")?,
            "device_id": row.try_get::<String, _>("device_id")?,
            "device_name": row.try_get::<String, _>("name")?,
            "platform": row.try_get::<String, _>("platform")?,
            "app_version": row.try_get::<String, _>("app_version")?,
            "location_class": row.try_get::<String, _>("location_class")?,
            "last_ip_class": row.try_get::<String, _>("last_ip_class")?,
            "match_code": row.try_get::<String, _>("match_code")?,
            "signals": signals,
            "created_at": row.try_get::<i64, _>("created_at")?,
            "expires_at": row.try_get::<i64, _>("expires_at")?,
        }));
    }
    Ok(Json(json!({ "approvals": approvals })))
}

/// `POST /v1/devices/approvals/{id}/decision`: records a signed approve or deny
/// from an existing approved device. Signals never block this call.
pub async fn decide_approval(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    Json(request): Json<ApprovalDecisionRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:approvals:decide:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    let decision = match request.decision.as_str() {
        "approve" => "approve",
        "deny" => "deny",
        _ => return Err(ApiError::BadRequest("invalid_decision")),
    };
    verify_approval_signature(&state, &auth.device_id, &id, decision, &request.signature).await?;
    let now = now_i64(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let link = sqlx::query(
        "SELECT account_id::text, device_id::text, status, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at \
         FROM device_link_requests WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(link) = link else {
        return Err(ApiError::NotFound);
    };
    let account_id: String = link.try_get("account_id")?;
    if account_id != auth.account_id {
        return Err(ApiError::NotFound);
    }
    let device_id: String = link.try_get("device_id")?;
    let status: String = link.try_get("status")?;
    let expires_at: i64 = link.try_get("expires_at")?;
    let target_status = if decision == "approve" {
        "approved"
    } else {
        "denied"
    };
    if status != "pending" {
        if status == target_status {
            tx.commit().await?;
            return Ok(Json(json!({ "approval_id": id, "status": status })));
        }
        return Err(ApiError::Conflict("already_decided"));
    }
    if now >= expires_at {
        return Err(ApiError::Conflict("approval_expired"));
    }
    sqlx::query(
        "UPDATE device_link_requests SET status = $2, \
         decided_at = to_timestamp($3::double precision), decided_by_device = $4::uuid, \
         decision_source = 'existing_device', completed_at = to_timestamp($3::double precision) \
         WHERE id = $1::uuid",
    )
    .bind(&id)
    .bind(target_status)
    .bind(now as f64)
    .bind(&auth.device_id)
    .execute(&mut *tx)
    .await?;
    if decision == "approve" {
        sqlx::query(
            "UPDATE devices SET approved_at = to_timestamp($2::double precision), \
             approval_state = 'approved' WHERE id = $1::uuid",
        )
        .bind(&device_id)
        .bind(now as f64)
        .execute(&mut *tx)
        .await?;
    } else {
        sqlx::query(
            "UPDATE devices SET approved_at = NULL, approval_state = 'denied', \
             denied_at = to_timestamp($2::double precision), \
             revoked_at = COALESCE(revoked_at, to_timestamp($2::double precision)) \
             WHERE id = $1::uuid",
        )
        .bind(&device_id)
        .bind(now as f64)
        .execute(&mut *tx)
        .await?;
    }
    tx.commit().await?;
    if decision == "approve" {
        let alert = json!({
            "type": "device_linked",
            "approval_id": id,
            "device_id": device_id,
            "source": "existing_device",
        });
        if let Ok(alerted) = queue_alert(&state, &account_id, Some(&device_id), &alert).await {
            crate::relay::schedule_wake_ups(&state, alerted);
        }
    }
    Ok(Json(json!({ "approval_id": id, "status": target_status })))
}

/// Runs one 24-hour fallback sweep: queues content-free alerts to every existing
/// approved device of accounts with an expired pending approval.
pub async fn run_approval_fallback_job(
    state: &GatewayState,
) -> Result<ApprovalFallbackReport, ApiError> {
    let now = now_i64(state);
    let mut tx = state.postgres().pool().begin().await?;
    let rows = sqlx::query(
        "SELECT id::text, account_id::text, device_id::text \
         FROM device_link_requests \
         WHERE status = 'pending' \
           AND EXTRACT(EPOCH FROM expires_at) <= $1::double precision \
           AND fallback_alerted_at IS NULL \
         FOR UPDATE SKIP LOCKED",
    )
    .bind(now as f64)
    .fetch_all(&mut *tx)
    .await?;
    let mut requests_alerted = 0_usize;
    let mut devices_alerted = 0_usize;
    let mut email_accounts = Vec::new();
    let mut wake = BTreeSet::new();
    for row in rows {
        let approval_id: String = row.try_get("id")?;
        let account_id: String = row.try_get("account_id")?;
        let device_id: String = row.try_get("device_id")?;
        let alert_email: Option<String> = sqlx::query_scalar(
            "SELECT alert_email FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
        )
        .bind(&account_id)
        .fetch_optional(&mut *tx)
        .await?
        .flatten();
        if alert_email.is_some() {
            email_accounts.push(account_id.clone());
        }
        let devices: Vec<String> = sqlx::query_scalar(
            "SELECT id::text FROM devices \
             WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL \
             ORDER BY created_at, id",
        )
        .bind(&account_id)
        .fetch_all(&mut *tx)
        .await?;
        let alert = json!({
            "type": "approval_fallback_due",
            "approval_id": approval_id,
            "device_id": device_id,
        });
        let bytes = serde_json::to_vec(&alert).map_err(|_| ApiError::Internal)?;
        for existing in devices {
            state.redis().append(&existing, &bytes).await?;
            wake.insert(existing);
            devices_alerted += 1;
        }
        sqlx::query(
            "UPDATE device_link_requests SET fallback_alerted_at = to_timestamp($2::double precision) \
             WHERE id = $1::uuid",
        )
        .bind(&approval_id)
        .bind(now as f64)
        .execute(&mut *tx)
        .await?;
        requests_alerted += 1;
    }
    tx.commit().await?;
    crate::relay::schedule_wake_ups(state, wake.into_iter().collect());
    let mut emails_sent = 0_usize;
    for account_id in email_accounts {
        if send_fallback_email(state, &account_id).await {
            emails_sent += 1;
        }
    }
    Ok(ApprovalFallbackReport {
        requests_alerted,
        devices_alerted,
        emails_sent,
    })
}

async fn send_fallback_email(state: &GatewayState, account_id: &str) -> bool {
    let address: Option<String> = sqlx::query_scalar(
        "SELECT alert_email FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(account_id)
    .fetch_optional(state.postgres().pool())
    .await
    .ok()
    .flatten();
    let Some(address) = address else {
        return false;
    };
    match state
        .otp_sender()
        .send_security_email(&address, FALLBACK_EMAIL_SUBJECT, FALLBACK_EMAIL_BODY)
        .await
    {
        Ok(()) => true,
        Err(error) => {
            tracing::warn!(error = ?error, "approval fallback email failed");
            false
        }
    }
}

/// Spawns the periodic 24-hour approval fallback task used by the gateway binary.
pub fn spawn_approval_fallback_job(state: GatewayState) -> tokio::task::JoinHandle<()> {
    tokio::spawn(async move {
        loop {
            match run_approval_fallback_job(&state).await {
                Ok(report) if report.requests_alerted > 0 => {
                    tracing::info!(
                        requests = report.requests_alerted,
                        devices = report.devices_alerted,
                        "approval fallback alerts queued"
                    );
                }
                Ok(_) => {}
                Err(error) => {
                    tracing::warn!(error = ?error, "approval fallback sweep failed");
                }
            }
            // SG-ALLOW: one-minute approval fallback sweep interval, not an artificial delay.
            tokio::time::sleep(Duration::from_secs(APPROVAL_FALLBACK_INTERVAL_SECS)).await;
        }
    })
}

/// `POST /v1/accounts/contact-link`: rotates the contact token, revoking the old
/// one. Requires `Idempotency-Key`; the token is returned in the response.
pub async fn rotate_contact_link(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<RotateContactLinkRequest>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:contact:rotate:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    let schedule = match request.schedule.as_str() {
        "weekly" | "monthly" | "manual" => request.schedule.as_str(),
        _ => return Err(ApiError::BadRequest("invalid_schedule")),
    };
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    let request_hash: [u8; 32] = Sha256::digest(schedule.as_bytes()).into();
    let now = now_i64(&state);
    let expires_at = match schedule {
        "weekly" => Some(now + i64::try_from(CONTACT_LINK_WEEKLY_SECS).unwrap_or(0)),
        "monthly" => Some(now + i64::try_from(CONTACT_LINK_MONTHLY_SECS).unwrap_or(0)),
        _ => None,
    };

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("contact-link:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT request_hash, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = 'contact_link_rotate' AND key_hash = $2",
    )
    .bind(&auth.account_id)
    .bind(key_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = existing {
        let stored_hash: Vec<u8> = row.try_get("request_hash")?;
        if stored_hash.as_slice() != request_hash.as_slice() {
            return Err(ApiError::Conflict("idempotency_key_reused"));
        }
        let body_text: String = row.try_get("response_body")?;
        let stored: Value = serde_json::from_str(&body_text).map_err(|_| ApiError::Internal)?;
        let generation = stored
            .get("generation")
            .and_then(Value::as_i64)
            .ok_or(ApiError::Internal)?;
        let token = contact_link_token(&state, &auth.account_id, generation);
        let mut response = stored.clone();
        if let Some(object) = response.as_object_mut() {
            object.insert("token".to_owned(), json!(token));
        }
        tx.commit().await?;
        return Ok((StatusCode::CREATED, Json(response)));
    }
    let old_generation: Option<i64> = sqlx::query_scalar(
        "SELECT generation FROM contact_links WHERE account_id = $1::uuid FOR UPDATE",
    )
    .bind(&auth.account_id)
    .fetch_optional(&mut *tx)
    .await?;
    let generation = old_generation.unwrap_or(0).saturating_add(1);
    let token = contact_link_token(&state, &auth.account_id, generation);
    let token_hash = AuthConfig::hash_token(&token);
    sqlx::query(
        "INSERT INTO contact_links \
         (account_id, token_hash, generation, schedule, rotated_at, expires_at, revoked_at) \
         VALUES ($1::uuid, $2, $3, $4, to_timestamp($5::double precision), \
                 CASE WHEN $6::double precision IS NULL THEN NULL \
                      ELSE to_timestamp($6::double precision) END, NULL) \
         ON CONFLICT (account_id) DO UPDATE SET token_hash = EXCLUDED.token_hash, \
         generation = EXCLUDED.generation, schedule = EXCLUDED.schedule, \
         rotated_at = EXCLUDED.rotated_at, expires_at = EXCLUDED.expires_at, revoked_at = NULL",
    )
    .bind(&auth.account_id)
    .bind(token_hash.as_slice())
    .bind(generation)
    .bind(schedule)
    .bind(now as f64)
    .bind(expires_at.map(|value| value as f64))
    .execute(&mut *tx)
    .await?;
    let stored = json!({
        "generation": generation,
        "schedule": schedule,
        "active": true,
        "rotated_at": now,
        "expires_at": expires_at,
    });
    let stored_text = serde_json::to_string(&stored).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, 'contact_link_rotate', $2, $3, 201, $4)",
    )
    .bind(&auth.account_id)
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(stored_text)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    let mut response = stored;
    if let Some(object) = response.as_object_mut() {
        object.insert("token".to_owned(), json!(token));
    }
    Ok((StatusCode::CREATED, Json(response)))
}

/// `GET /v1/accounts/contact-link`: returns the active contact link and its schedule.
pub async fn get_contact_link(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:contact:get:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    let now = now_i64(&state);
    let row = sqlx::query(
        "SELECT generation, schedule, \
                EXTRACT(EPOCH FROM rotated_at)::bigint AS rotated_at, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at, \
                revoked_at IS NOT NULL AS revoked \
         FROM contact_links WHERE account_id = $1::uuid",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Ok(Json(json!({ "active": false })));
    };
    let generation: i64 = row.try_get("generation")?;
    let schedule: String = row.try_get("schedule")?;
    let rotated_at: i64 = row.try_get("rotated_at")?;
    let expires_at: Option<i64> = row.try_get("expires_at")?;
    let revoked: bool = row.try_get("revoked")?;
    let active = !revoked && expires_at.is_none_or(|expiry| expiry > now);
    let token = active.then(|| contact_link_token(&state, &auth.account_id, generation));
    Ok(Json(json!({
        "active": active,
        "schedule": schedule,
        "rotated_at": rotated_at,
        "expires_at": expires_at,
        "token": token,
    })))
}

/// `DELETE /v1/accounts/contact-link`: revokes the active contact link now.
pub async fn revoke_contact_link(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:contact:del:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    let now = now_i64(&state);
    sqlx::query(
        "UPDATE contact_links SET revoked_at = to_timestamp($2::double precision) \
         WHERE account_id = $1::uuid AND revoked_at IS NULL",
    )
    .bind(&auth.account_id)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    Ok(StatusCode::NO_CONTENT)
}

/// `GET /v1/contacts/{token}`: resolves an active contact link to username and
/// display name. Revoked, rotated and expired tokens return 404.
pub async fn resolve_contact_link(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Path(token): Path<String>,
) -> Result<Json<Value>, ApiError> {
    if !(16..=128).contains(&token.len())
        || !token
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'_' || byte == b'-')
    {
        return Err(ApiError::NotFound);
    }
    enforce_rate_limit(
        &state,
        &format!(
            "rl:contact:resolve:ip:{}",
            network_context_digest(state.auth(), ip)
        ),
        60,
        60,
    )
    .await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:contact:resolve:tok:{}",
            hex_encode(&AuthConfig::hash_token(&token))
        ),
        60,
        60,
    )
    .await?;
    let now = now_i64(&state);
    let token_hash = AuthConfig::hash_token(&token);
    let row = sqlx::query(
        "SELECT a.username::text AS username, a.display_name \
         FROM contact_links cl JOIN accounts a ON a.id = cl.account_id \
         WHERE cl.token_hash = $1 AND cl.revoked_at IS NULL \
           AND (cl.expires_at IS NULL OR EXTRACT(EPOCH FROM cl.expires_at) > $2::double precision) \
           AND a.deleted_at IS NULL",
    )
    .bind(token_hash.as_slice())
    .bind(now as f64)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    Ok(Json(json!({
        "username": row.try_get::<String, _>("username")?,
        "display_name": row.try_get::<String, _>("display_name")?,
    })))
}

/// `POST /v1/accounts/burners`: creates a temporary username with an end time.
/// Requires `Idempotency-Key`.
pub async fn create_burner_username(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<CreateBurnerRequest>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:burner:create:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    let username = accounts::validate_username(&request.username)?;
    if !(MIN_BURNER_TTL_SECS..=MAX_BURNER_TTL_SECS).contains(&request.ttl_seconds) {
        return Err(ApiError::BadRequest("invalid_burner_ttl"));
    }
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    let request_hash: [u8; 32] =
        Sha256::digest(format!("{username}:{}", request.ttl_seconds).as_bytes()).into();
    let now = now_i64(&state);
    let expires_at =
        now.saturating_add(i64::try_from(request.ttl_seconds).map_err(|_| ApiError::Internal)?);

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("burner:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT request_hash, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = 'burner_create' AND key_hash = $2",
    )
    .bind(&auth.account_id)
    .bind(key_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = existing {
        let stored_hash: Vec<u8> = row.try_get("request_hash")?;
        if stored_hash.as_slice() != request_hash.as_slice() {
            return Err(ApiError::Conflict("idempotency_key_reused"));
        }
        let body_text: String = row.try_get("response_body")?;
        let body: Value = serde_json::from_str(&body_text).map_err(|_| ApiError::Internal)?;
        tx.commit().await?;
        return Ok((StatusCode::CREATED, Json(body)));
    }
    let taken: bool = sqlx::query_scalar(
        "SELECT EXISTS(\
             SELECT 1 FROM accounts WHERE username = CAST($1 AS citext) \
             UNION ALL \
             SELECT 1 FROM burner_usernames WHERE username = CAST($1 AS citext))",
    )
    .bind(&username)
    .fetch_one(&mut *tx)
    .await?;
    if taken {
        return Err(ApiError::Conflict("username_taken"));
    }
    let id = random_uuid()?;
    let insert = sqlx::query(
        "INSERT INTO burner_usernames (id, account_id, username, created_at, expires_at) \
         VALUES ($1::uuid, $2::uuid, CAST($3 AS citext), \
                 to_timestamp($4::double precision), to_timestamp($5::double precision))",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .bind(&username)
    .bind(now as f64)
    .bind(expires_at as f64)
    .execute(&mut *tx)
    .await;
    match insert {
        Ok(_) => {}
        Err(error) if accounts::is_unique_violation(&error) => {
            return Err(ApiError::Conflict("username_taken"));
        }
        Err(error) => return Err(error.into()),
    }
    let response = json!({
        "id": id,
        "username": username,
        "created_at": now,
        "expires_at": expires_at,
    });
    let response_text = serde_json::to_string(&response).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, 'burner_create', $2, $3, 201, $4)",
    )
    .bind(&auth.account_id)
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(response_text)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response)))
}

/// `POST /v1/accounts/burners/{username}/extend`: extends a burner username once by its original lifetime, capped at 30 days from now. SG:PER-02
pub async fn extend_burner_username(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(username): Path<String>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:burner:extend:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    let username = accounts::validate_username(&username)?;
    let _idempotency_key = required_idempotency_key(&parts)?;
    let now = now_i64(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT id::text, EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at, \
                revoked_at IS NOT NULL AS revoked, extended_at IS NOT NULL AS extended \
         FROM burner_usernames \
         WHERE account_id = $1::uuid AND username = CAST($2 AS citext) FOR UPDATE",
    )
    .bind(&auth.account_id)
    .bind(&username)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let revoked: bool = row.try_get("revoked")?;
    let extended: bool = row.try_get("extended")?;
    let id: String = row.try_get("id")?;
    let created_at: i64 = row.try_get("created_at")?;
    let expires_at: i64 = row.try_get("expires_at")?;
    if revoked {
        return Err(ApiError::Conflict("burner_revoked"));
    }
    if expires_at <= now {
        return Err(ApiError::Conflict("burner_expired"));
    }
    if extended {
        return Err(ApiError::Conflict("already_extended"));
    }
    let lifetime = expires_at
        .saturating_sub(created_at)
        .clamp(MIN_BURNER_TTL_SECS as i64, MAX_BURNER_TTL_SECS as i64);
    let cap = now.saturating_add(MAX_BURNER_TTL_SECS as i64);
    let new_expires = expires_at.saturating_add(lifetime).min(cap);
    sqlx::query(
        "UPDATE burner_usernames \
         SET expires_at = to_timestamp($3::double precision), \
             extended_at = to_timestamp($4::double precision) \
         WHERE account_id = $1::uuid AND username = CAST($2 AS citext)",
    )
    .bind(&auth.account_id)
    .bind(&username)
    .bind(new_expires as f64)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok((
        StatusCode::OK,
        Json(json!({
            "id": id,
            "username": username,
            "created_at": created_at,
            "expires_at": new_expires,
            "revoked": false,
            "extended": true,
        })),
    ))
}

/// `GET /v1/accounts/burners`: lists burner usernames with active state.
pub async fn list_burner_usernames(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:burner:list:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    let now = now_i64(&state);
    let rows = sqlx::query(
        "SELECT id::text, username::text AS username, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at, \
                revoked_at IS NOT NULL AS revoked, \
                extended_at IS NOT NULL AS extended \
         FROM burner_usernames WHERE account_id = $1::uuid \
         ORDER BY created_at DESC LIMIT 100",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut burners = Vec::with_capacity(rows.len());
    for row in rows {
        let revoked: bool = row.try_get("revoked")?;
        let expires_at: i64 = row.try_get("expires_at")?;
        burners.push(json!({
            "id": row.try_get::<String, _>("id")?,
            "username": row.try_get::<String, _>("username")?,
            "created_at": row.try_get::<i64, _>("created_at")?,
            "expires_at": expires_at,
            "revoked": revoked,
            "extended": row.try_get::<bool, _>("extended")?,
            "active": !revoked && expires_at > now,
        }));
    }
    Ok(Json(json!({ "burners": burners })))
}

/// `DELETE /v1/accounts/burners/{username}`: revokes a burner username now.
pub async fn revoke_burner_username(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(username): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:burner:del:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    let username = accounts::validate_username(&username)?;
    let now = now_i64(&state);
    let updated = sqlx::query(
        "UPDATE burner_usernames SET revoked_at = to_timestamp($3::double precision) \
         WHERE account_id = $1::uuid AND username = CAST($2 AS citext) AND revoked_at IS NULL",
    )
    .bind(&auth.account_id)
    .bind(&username)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    if updated.rows_affected() == 0 {
        let exists: bool = sqlx::query_scalar(
            "SELECT EXISTS(SELECT 1 FROM burner_usernames \
             WHERE account_id = $1::uuid AND username = CAST($2 AS citext))",
        )
        .bind(&auth.account_id)
        .bind(&username)
        .fetch_one(state.postgres().pool())
        .await?;
        if !exists {
            return Err(ApiError::NotFound);
        }
    }
    Ok(StatusCode::NO_CONTENT)
}

/// `POST /v1/devices/{id}/wipe`: queues a signed remote wipe flag for another
/// approved device of the same account, with a 10-minute undo window.
pub async fn request_remote_wipe(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    Json(request): Json<RemoteWipeRequest>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:wipe:request:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    if !request.confirm {
        return Err(ApiError::BadRequest("confirmation_required"));
    }
    if id == auth.device_id {
        return Err(ApiError::BadRequest("cannot_wipe_self"));
    }
    if !is_uuid(&request.wipe_id) {
        return Err(ApiError::BadRequest("invalid_wipe_id"));
    }
    let signer_pub: Option<Vec<u8>> =
        sqlx::query_scalar("SELECT signing_pub FROM identity_keys WHERE device_id = $1::uuid")
            .bind(&auth.device_id)
            .fetch_optional(state.postgres().pool())
            .await?;
    let Some(signer_pub) = signer_pub else {
        return Err(ApiError::Unauthorized);
    };
    verify_wipe_command(
        &signer_pub,
        &request.wipe_id,
        &id,
        &auth.device_id,
        &request.signature,
    )?;
    let now = now_i64(&state);
    let undo_until =
        now.saturating_add(i64::try_from(WIPE_UNDO_SECS).map_err(|_| ApiError::Internal)?);
    let mut tx = state.postgres().pool().begin().await?;
    let target = sqlx::query(
        "SELECT account_id::text, approved_at IS NOT NULL AS approved, \
                revoked_at IS NOT NULL AS revoked \
         FROM devices WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(target) = target else {
        return Err(ApiError::NotFound);
    };
    let target_account: String = target.try_get("account_id")?;
    let approved: bool = target.try_get("approved")?;
    let revoked: bool = target.try_get("revoked")?;
    if target_account != auth.account_id {
        return Err(ApiError::NotFound);
    }
    if !approved || revoked {
        return Err(ApiError::Conflict("device_unavailable"));
    }
    let existing = sqlx::query(
        "SELECT id::text, EXTRACT(EPOCH FROM undo_until)::bigint AS undo_until \
         FROM device_wipes WHERE device_id = $1::uuid \
           AND cancelled_at IS NULL AND acknowledged_at IS NULL",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = existing {
        let wipe_id: String = row.try_get("id")?;
        let existing_undo: i64 = row.try_get("undo_until")?;
        if wipe_id != request.wipe_id {
            return Err(ApiError::Conflict("wipe_already_pending"));
        }
        tx.commit().await?;
        return Ok((
            StatusCode::ACCEPTED,
            Json(json!({
                "wipe_id": wipe_id,
                "device_id": id,
                "requested_by": auth.device_id,
                "undo_until": existing_undo,
                "queued": false,
                "already_pending": true,
                "signature": request.signature,
            })),
        ));
    }
    let wipe_id = request.wipe_id;
    sqlx::query(
        "INSERT INTO device_wipes \
         (id, device_id, account_id, requested_by, requested_at, undo_until, command_signature) \
         VALUES ($1::uuid, $2::uuid, $3::uuid, $4::uuid, \
                 to_timestamp($5::double precision), to_timestamp($6::double precision), $7)",
    )
    .bind(&wipe_id)
    .bind(&id)
    .bind(&auth.account_id)
    .bind(&auth.device_id)
    .bind(now as f64)
    .bind(undo_until as f64)
    .bind(&request.signature)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    let command = json!({
        "type": "remote_wipe",
        "wipe_id": wipe_id,
        "device_id": id,
        "requested_by": auth.device_id,
        "undo_until": undo_until,
        "signature": request.signature,
    });
    let bytes = serde_json::to_vec(&command).map_err(|_| ApiError::Internal)?;
    state.redis().append(&id, &bytes).await?;
    crate::relay::schedule_wake_ups(&state, vec![id.clone()]);
    Ok((
        StatusCode::ACCEPTED,
        Json(json!({
            "wipe_id": wipe_id,
            "device_id": id,
            "requested_by": auth.device_id,
            "undo_until": undo_until,
            "queued": true,
            "signature": request.signature,
        })),
    ))
}

/// `GET /v1/devices/me/wipe`: returns the target device's active remote wipe flag.
pub async fn get_my_wipe(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:wipe:get:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        120,
        60,
    )
    .await?;
    let row = sqlx::query(
        "SELECT id::text, requested_by::text AS requested_by, command_signature, \
                EXTRACT(EPOCH FROM requested_at)::bigint AS requested_at, \
                EXTRACT(EPOCH FROM undo_until)::bigint AS undo_until \
         FROM device_wipes WHERE device_id = $1::uuid \
           AND cancelled_at IS NULL AND acknowledged_at IS NULL \
           AND command_signature IS NOT NULL",
    )
    .bind(&auth.device_id)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Ok(Json(json!({ "pending": false })));
    };
    let wipe_id: String = row.try_get("id")?;
    let requested_by: String = row.try_get("requested_by")?;
    let signature: String = row.try_get("command_signature")?;
    let requested_at: i64 = row.try_get("requested_at")?;
    let undo_until: i64 = row.try_get("undo_until")?;
    let now = now_i64(&state);
    Ok(Json(json!({
        "pending": true,
        "wipe": {
            "wipe_id": wipe_id,
            "requested_by": requested_by,
            "requested_at": requested_at,
            "undo_until": undo_until,
            "undo_expired": now > undo_until,
            "signature": signature,
        }
    })))
}

/// `POST /v1/devices/wipe/{id}/ack`: target device confirms the wipe applied;
/// the device and its tokens are revoked.
pub async fn acknowledge_wipe(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    Json(request): Json<WipeAckRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:wipe:ack:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        60,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    if let Some(receipt) = &request.receipt
        && (receipt.len() > 512 || receipt.chars().any(char::is_control))
    {
        return Err(ApiError::BadRequest("invalid_receipt"));
    }
    let now = now_i64(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let wipe = sqlx::query(
        "SELECT cancelled_at IS NOT NULL AS cancelled, acknowledged_at IS NOT NULL AS acked \
         FROM device_wipes WHERE id = $1::uuid AND device_id = $2::uuid FOR UPDATE",
    )
    .bind(&id)
    .bind(&auth.device_id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(wipe) = wipe else {
        return Err(ApiError::NotFound);
    };
    let cancelled: bool = wipe.try_get("cancelled")?;
    let acked: bool = wipe.try_get("acked")?;
    if cancelled {
        return Err(ApiError::Conflict("wipe_cancelled"));
    }
    if acked {
        tx.commit().await?;
        return Ok(Json(json!({ "acknowledged": true })));
    }
    sqlx::query(
        "UPDATE device_wipes SET acknowledged_at = to_timestamp($2::double precision), \
         receipt = $3 WHERE id = $1::uuid",
    )
    .bind(&id)
    .bind(now as f64)
    .bind(request.receipt.as_deref())
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE devices SET revoked_at = COALESCE(revoked_at, to_timestamp($2::double precision)) \
         WHERE id = $1::uuid",
    )
    .bind(&auth.device_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE access_tokens SET revoked_at = COALESCE(revoked_at, to_timestamp($2::double precision)) \
         WHERE device_id = $1::uuid",
    )
    .bind(&auth.device_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE refresh_tokens SET revoked_at = COALESCE(revoked_at, to_timestamp($2::double precision)) \
         WHERE device_id = $1::uuid",
    )
    .bind(&auth.device_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query("DELETE FROM push_tokens WHERE device_id = $1::uuid")
        .bind(&auth.device_id)
        .execute(&mut *tx)
        .await?;
    tx.commit().await?;
    Ok(Json(json!({ "acknowledged": true })))
}

/// `POST /v1/devices/wipe/{id}/undo`: cancels an active wipe inside the 10-minute
/// undo window and queues a cancellation event to the target device.
pub async fn undo_remote_wipe(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:wipe:undo:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    let now = now_i64(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let wipe = sqlx::query(
        "SELECT device_id::text, account_id::text, \
                EXTRACT(EPOCH FROM undo_until)::bigint AS undo_until, \
                cancelled_at IS NOT NULL AS cancelled, \
                acknowledged_at IS NOT NULL AS acked \
         FROM device_wipes WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(wipe) = wipe else {
        return Err(ApiError::NotFound);
    };
    let device_id: String = wipe.try_get("device_id")?;
    let account_id: String = wipe.try_get("account_id")?;
    let undo_until: i64 = wipe.try_get("undo_until")?;
    let cancelled: bool = wipe.try_get("cancelled")?;
    let acked: bool = wipe.try_get("acked")?;
    if account_id != auth.account_id {
        return Err(ApiError::NotFound);
    }
    if acked {
        return Err(ApiError::Conflict("wipe_already_applied"));
    }
    if cancelled {
        tx.commit().await?;
        return Ok(Json(json!({ "cancelled": true })));
    }
    if now > undo_until {
        return Err(ApiError::Conflict("undo_expired"));
    }
    sqlx::query(
        "UPDATE device_wipes SET cancelled_at = to_timestamp($2::double precision) \
         WHERE id = $1::uuid",
    )
    .bind(&id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    let event = json!({ "type": "remote_wipe_cancelled", "wipe_id": id, "device_id": device_id });
    let bytes = serde_json::to_vec(&event).map_err(|_| ApiError::Internal)?;
    state.redis().append(&device_id, &bytes).await?;
    Ok(Json(json!({ "cancelled": true })))
}

/// Builds the canonical bytes that the requesting device signs for a remote
/// wipe. The target device verifies the same bytes with the requester's
/// Ed25519 identity signing key, which it can fetch from the account key
/// bundles, so a server alone cannot forge a wipe command.
#[must_use]
pub fn wipe_command_message(wipe_id: &str, device_id: &str, requested_by: &str) -> Vec<u8> {
    let mut message = Vec::with_capacity(
        WIPE_SIGN_CONTEXT.len() + wipe_id.len() + device_id.len() + requested_by.len() + 2,
    );
    message.extend_from_slice(WIPE_SIGN_CONTEXT);
    message.extend_from_slice(wipe_id.as_bytes());
    message.push(b':');
    message.extend_from_slice(device_id.as_bytes());
    message.push(b':');
    message.extend_from_slice(requested_by.as_bytes());
    message
}

/// Verifies a remote wipe command against the requesting device's Ed25519
/// identity public key. The target device runs this check before it wipes any
/// local data, and the gateway runs it before queuing the command.
pub fn verify_wipe_command(
    signing_pub: &[u8],
    wipe_id: &str,
    device_id: &str,
    requested_by: &str,
    signature: &str,
) -> Result<(), ApiError> {
    if signature.len() > 128 {
        return Err(ApiError::BadRequest("invalid_signature"));
    }
    let key = Ed25519VerifyingKey::from_slice(signing_pub)
        .map_err(|_| ApiError::BadRequest("invalid_signing_key"))?;
    let signature_bytes = STANDARD
        .decode(signature.trim())
        .map_err(|_| ApiError::BadRequest("invalid_signature"))?;
    let signature = Ed25519Signature::from_slice(&signature_bytes)
        .map_err(|_| ApiError::BadRequest("invalid_signature"))?;
    let message = wipe_command_message(wipe_id, device_id, requested_by);
    key.verify_strict(&message, &signature)
        .map_err(|_| ApiError::BadRequest("invalid_signature"))
}

fn required_idempotency_key(parts: &Parts) -> Result<String, ApiError> {
    let value = parts
        .headers
        .get("idempotency-key")
        .ok_or(ApiError::BadRequest("missing_idempotency_key"))?;
    let text = value
        .to_str()
        .map_err(|_| ApiError::BadRequest("invalid_idempotency_key"))?;
    if !(8..=MAX_IDEMPOTENCY_KEY_LEN).contains(&text.len())
        || !text
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        return Err(ApiError::BadRequest("invalid_idempotency_key"));
    }
    Ok(text.to_owned())
}

fn network_class(ip: Option<IpAddr>) -> String {
    match ip {
        Some(IpAddr::V4(address)) => {
            let octets = address.octets();
            format!("{}.{}.{}", octets[0], octets[1], octets[2])
        }
        Some(IpAddr::V6(address)) => {
            let segments = address.segments();
            format!("{:x}:{:x}:{:x}", segments[0], segments[1], segments[2])
        }
        None => "unknown".to_owned(),
    }
}

fn network_context_digest(auth: &AuthConfig, ip: Option<IpAddr>) -> String {
    let class = network_class(ip);
    hex_encode(&auth.mac(b"network-context-v1", class.as_bytes()))
}

fn derive_poll_token(state: &GatewayState, approval_id: &str, account_id: &str) -> String {
    let data = format!("{approval_id}:{account_id}");
    hex_encode(&state.auth().mac(b"device-link-poll-v1", data.as_bytes()))
}

fn with_poll_token(stored: &LinkRequestState, poll_token: &str) -> Result<Value, ApiError> {
    let mut value = serde_json::to_value(stored).map_err(|_| ApiError::Internal)?;
    if let Some(object) = value.as_object_mut() {
        object.insert("poll_token".to_owned(), json!(poll_token));
    }
    Ok(value)
}

fn contact_link_token(state: &GatewayState, account_id: &str, generation: i64) -> String {
    let data = format!("{account_id}:{generation}");
    format!(
        "cl_{}",
        hex_encode(&state.auth().mac(b"contact-link-token-v1", data.as_bytes()))
    )
}

fn random_uuid() -> Result<String, ApiError> {
    let mut bytes = [0_u8; 16];
    getrandom::fill(&mut bytes).map_err(|_| ApiError::Internal)?;
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    let hex = hex_encode(&bytes);
    Ok(format!(
        "{}-{}-{}-{}-{}",
        &hex[0..8],
        &hex[8..12],
        &hex[12..16],
        &hex[16..20],
        &hex[20..32]
    ))
}

fn generate_match_code() -> Result<String, ApiError> {
    let mut bytes = [0_u8; 4];
    getrandom::fill(&mut bytes).map_err(|_| ApiError::Internal)?;
    let mut code = String::new();
    for byte in bytes {
        let index = usize::from(byte % MATCH_EMOJI.len() as u8);
        if let Some(emoji) = MATCH_EMOJI.get(index) {
            code.push_str(emoji);
        }
    }
    Ok(code)
}

async fn verify_approval_signature(
    state: &GatewayState,
    device_id: &str,
    approval_id: &str,
    decision: &str,
    signature: &str,
) -> Result<(), ApiError> {
    if signature.len() > 128 {
        return Err(ApiError::BadRequest("invalid_signature"));
    }
    let signature_bytes = STANDARD
        .decode(signature.trim())
        .map_err(|_| ApiError::BadRequest("invalid_signature"))?;
    let signature = Ed25519Signature::from_slice(&signature_bytes)
        .map_err(|_| ApiError::BadRequest("invalid_signature"))?;
    let signing_pub: Option<Vec<u8>> =
        sqlx::query_scalar("SELECT signing_pub FROM identity_keys WHERE device_id = $1::uuid")
            .bind(device_id)
            .fetch_optional(state.postgres().pool())
            .await?;
    let Some(signing_pub) = signing_pub else {
        return Err(ApiError::Unauthorized);
    };
    let key = Ed25519VerifyingKey::from_slice(&signing_pub)
        .map_err(|_| ApiError::BadRequest("invalid_signature"))?;
    let mut message = Vec::with_capacity(APPROVAL_SIGN_CONTEXT.len() + approval_id.len() + 16);
    message.extend_from_slice(APPROVAL_SIGN_CONTEXT);
    message.extend_from_slice(approval_id.as_bytes());
    message.push(b':');
    message.extend_from_slice(decision.as_bytes());
    key.verify_strict(&message, &signature)
        .map_err(|_| ApiError::BadRequest("invalid_signature"))
}

async fn queue_alert(
    state: &GatewayState,
    account_id: &str,
    exclude_device: Option<&str>,
    alert: &Value,
) -> Result<Vec<String>, ApiError> {
    let rows: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM devices \
         WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL \
         ORDER BY created_at, id",
    )
    .bind(account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let bytes = serde_json::to_vec(alert).map_err(|_| ApiError::Internal)?;
    let mut alerted = Vec::new();
    for id in rows {
        if Some(id.as_str()) == exclude_device {
            continue;
        }
        state.redis().append(&id, &bytes).await?;
        alerted.push(id);
    }
    Ok(alerted)
}

async fn insert_link_tokens(
    state: &GatewayState,
    tx: &mut Transaction<'_, Postgres>,
    approval_id: &str,
    account_id: &str,
    device_id: &str,
    now: i64,
) -> Result<(SecretString, SecretString), ApiError> {
    let access_token = derive_link_token(state, "at", account_id, approval_id);
    let refresh_token = derive_link_token(state, "rf", account_id, approval_id);
    let access_hash = AuthConfig::hash_token(&access_token);
    let refresh_hash = AuthConfig::hash_token(&refresh_token);
    sqlx::query(
        "INSERT INTO access_tokens (device_id, hash, expires_at) \
         VALUES ($1::uuid, $2, to_timestamp($3::double precision) \
                 + make_interval(secs => $4)) \
         ON CONFLICT (hash) DO NOTHING",
    )
    .bind(device_id)
    .bind(access_hash.as_slice())
    .bind(now as f64)
    .bind(ACCESS_TOKEN_TTL_SECS as i32)
    .execute(&mut **tx)
    .await?;
    sqlx::query(
        "INSERT INTO refresh_tokens (device_id, hash, expires_at) \
         VALUES ($1::uuid, $2, to_timestamp($3::double precision) \
                 + make_interval(days => $4)) \
         ON CONFLICT (hash) DO NOTHING",
    )
    .bind(device_id)
    .bind(refresh_hash.as_slice())
    .bind(now as f64)
    .bind(REFRESH_TOKEN_TTL_DAYS as i32)
    .execute(&mut **tx)
    .await?;
    Ok((
        SecretString::new(access_token),
        SecretString::new(refresh_token),
    ))
}

fn derive_link_token(
    state: &GatewayState,
    prefix: &str,
    account_id: &str,
    approval_id: &str,
) -> String {
    let data = format!("{approval_id}:{account_id}");
    let context = format!("device-link-{prefix}-v1");
    format!(
        "{prefix}_{}",
        hex_encode(&state.auth().mac(context.as_bytes(), data.as_bytes()))
    )
}

/// `GET /v1/profiles/{username}`: public safe preview for an add-friend card.
/// Returns only username and display name; no account id, contact facts or presence.
/// SG:ACC-02 SG:GRW-03 SG:SCR-010
pub async fn public_profile_preview(
    State(state): State<GatewayState>,
    ClientIp(ip): ClientIp,
    Path(username): Path<String>,
) -> Result<Json<Value>, ApiError> {
    let username = accounts::validate_username(&username)?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:profile:preview:ip:{}",
            network_context_digest(state.auth(), ip)
        ),
        120,
        60,
    )
    .await?;
    let row = sqlx::query(
        "SELECT username::text AS username, display_name \
         FROM accounts WHERE username = $1 AND deleted_at IS NULL",
    )
    .bind(&username)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    Ok(Json(json!({
        "username": row.try_get::<String, _>("username")?,
        "display_name": row.try_get::<String, _>("display_name")?,
    })))
}
