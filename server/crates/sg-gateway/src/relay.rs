//! @summary Message relay endpoint, per-device durable Redis queues, authenticated WebSocket replay/ack and content-free wake-ups for offline devices (SG:ENG-20, SG:ENG-21, SG:ENG-23).
use std::collections::HashMap;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::Json;
use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::{Path, State};
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use sqlx::Row;

use sg_store::QueuedEnvelope;

use crate::GatewayState;
use crate::error::ApiError;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode, is_uuid};

const MAX_ENVELOPES_PER_REQUEST: usize = 500;
const MAX_ENVELOPE_BYTES: usize = 64 * 1024;
const MAX_TTL_SECS: u64 = 30 * 24 * 60 * 60;
const STREAM_TTL_MS: u64 = 30 * 24 * 60 * 60 * 1000;
const MAX_IDEMPOTENCY_KEY_LEN: usize = 128;
const WS_PRESENCE_TTL_SECS: u64 = 45;
const WS_PRESENCE_REFRESH_SECS: u64 = 15;

/// One encrypted envelope addressed to a device.
#[derive(Serialize, Deserialize)]
pub struct EnvelopeUpload {
    /// Target device UUID of the recipient account.
    pub device_id: String,
    /// Base64 opaque ciphertext bytes.
    pub bytes: String,
    /// Optional lifetime in seconds (at most 30 days).
    pub ttl_s: Option<u64>,
    /// Envelope class: `message` or `call`.
    pub class: String,
}

/// Request body for `POST /v1/messages/{username}`.
#[derive(Serialize, Deserialize)]
pub struct SendMessagesRequest {
    /// Envelopes to deliver, up to 500 per request.
    pub envelopes: Vec<EnvelopeUpload>,
}

/// Write result for `POST /v1/messages/{username}`.
#[derive(Serialize, Deserialize, PartialEq, Eq)]
pub struct SendMessagesResponse {
    /// Device ids that accepted at least one envelope.
    pub accepted: Vec<String>,
    /// Device ids that belong to the account but are revoked.
    pub stale_devices: Vec<String>,
    /// Device ids that do not belong to the account.
    pub missing_devices: Vec<String>,
}

/// `POST /v1/messages/{username}`: queues opaque envelopes per target device
/// with idempotency and rate limiting.
pub async fn send_messages(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(username): Path<String>,
    Json(request): Json<SendMessagesRequest>,
) -> Result<Json<serde_json::Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:msg:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:msg:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        240,
        60,
    )
    .await?;
    let username = username.trim().to_ascii_lowercase();
    if username.is_empty() || username.len() > 32 {
        return Err(ApiError::BadRequest("invalid_lookup_handle"));
    }
    validate_envelopes(&request.envelopes)?;

    let idempotency_key = parts
        .headers
        .get("idempotency-key")
        .map(|value| -> Result<String, ApiError> {
            let text = value
                .to_str()
                .map_err(|_| ApiError::BadRequest("invalid_idempotency_key"))?;
            if !(8..=MAX_IDEMPOTENCY_KEY_LEN).contains(&text.len())
                || !text
                    .bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
            {
                return Err(ApiError::BadRequest("invalid_idempotency_key"));
            }
            Ok(text.to_owned())
        })
        .transpose()?;
    let request_body = serde_json::to_vec(&request).map_err(|_| ApiError::Internal)?;
    let request_hash: [u8; 32] = Sha256::digest(&request_body).into();

    let target = sqlx::query_scalar::<_, String>(
        "SELECT id::text FROM accounts WHERE username = CAST($1 AS citext) AND deleted_at IS NULL",
    )
    .bind(&username)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(target_id) = target else {
        return Err(ApiError::NotFound);
    };
    let device_rows = sqlx::query("SELECT id::text, revoked_at IS NOT NULL AS revoked FROM devices WHERE account_id = $1::uuid")
        .bind(&target_id)
        .fetch_all(state.postgres().pool())
        .await?;
    let mut devices: HashMap<String, bool> = HashMap::new();
    for row in device_rows {
        let id: String = row.try_get("id")?;
        let revoked: bool = row.try_get("revoked")?;
        devices.insert(id, revoked);
    }

    let mut tx = state.postgres().pool().begin().await?;
    if let Some(key) = &idempotency_key {
        let key_hash = Sha256::digest(key.as_bytes());
        let lock_scope = format!("msg:{}:{}", target_id, hex_encode(&key_hash));
        sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
            .bind(&lock_scope)
            .execute(&mut *tx)
            .await?;
        let existing = sqlx::query(
            "SELECT request_hash, response_status, response_body FROM idempotency_keys \
             WHERE account_id = $1::uuid AND scope = $2 AND key_hash = $3",
        )
        .bind(&auth.account_id)
        .bind("messages")
        .bind(key_hash.as_slice())
        .fetch_optional(&mut *tx)
        .await?;
        if let Some(row) = existing {
            let stored_hash: Vec<u8> = row.try_get("request_hash")?;
            if stored_hash.as_slice() != request_hash.as_slice() {
                return Err(ApiError::Conflict("idempotency_key_reused"));
            }
            let status: i32 = row.try_get("response_status")?;
            let body_text: String = row.try_get("response_body")?;
            let body: serde_json::Value =
                serde_json::from_str(&body_text).map_err(|_| ApiError::Internal)?;
            tx.commit().await?;
            if status == 200 {
                return Ok(Json(body));
            }
            return Err(ApiError::Internal);
        }
    }

    let now_ms = current_time_ms()?;
    let trim_before = now_ms.saturating_sub(STREAM_TTL_MS);
    let mut response = SendMessagesResponse {
        accepted: Vec::new(),
        stale_devices: Vec::new(),
        missing_devices: Vec::new(),
    };
    let mut wake_devices: Vec<String> = Vec::new();
    for envelope in &request.envelopes {
        match devices.get(&envelope.device_id) {
            None => response.missing_devices.push(envelope.device_id.clone()),
            Some(true) => response.stale_devices.push(envelope.device_id.clone()),
            Some(false) => {
                let bytes = STANDARD
                    .decode(envelope.bytes.trim())
                    .map_err(|_| ApiError::BadRequest("invalid_envelope_bytes"))?;
                if bytes.is_empty() || bytes.len() > MAX_ENVELOPE_BYTES {
                    return Err(ApiError::BadRequest("invalid_envelope_bytes"));
                }
                state
                    .redis()
                    .append_trimmed(&envelope.device_id, &bytes, trim_before)
                    .await?;
                response.accepted.push(envelope.device_id.clone());
                if !wake_devices.contains(&envelope.device_id) {
                    wake_devices.push(envelope.device_id.clone());
                }
            }
        }
    }

    let response_json = serde_json::to_value(&response).map_err(|_| ApiError::Internal)?;
    if let Some(key) = &idempotency_key {
        let key_hash = Sha256::digest(key.as_bytes());
        let response_text =
            serde_json::to_string(&response_json).map_err(|_| ApiError::Internal)?;
        sqlx::query(
            "INSERT INTO idempotency_keys \
             (account_id, scope, key_hash, request_hash, response_status, response_body) \
             VALUES ($1::uuid, $2, $3, $4, 200, $5) \
             ON CONFLICT (account_id, scope, key_hash) DO NOTHING",
        )
        .bind(&auth.account_id)
        .bind("messages")
        .bind(key_hash.as_slice())
        .bind(request_hash.as_slice())
        .bind(response_text)
        .execute(&mut *tx)
        .await?;
    }
    tx.commit().await?;
    schedule_wake_ups(&state, wake_devices);
    Ok(Json(response_json))
}

fn schedule_wake_ups(state: &GatewayState, device_ids: Vec<String>) {
    if !state.push().is_enabled() {
        return;
    }
    for device_id in device_ids {
        let push = state.push().clone();
        let redis = state.redis().clone();
        let postgres = state.postgres().clone();
        tokio::spawn(async move {
            match redis.exists(&ws_presence_key(&device_id)).await {
                Ok(true) => return,
                Ok(false) => {}
                Err(error) => {
                    tracing::warn!(error = ?error, "push presence check failed");
                    return;
                }
            }
            let rows =
                sqlx::query("SELECT platform, token FROM push_tokens WHERE device_id = $1::uuid")
                    .bind(&device_id)
                    .fetch_all(postgres.pool())
                    .await;
            let Ok(rows) = rows else {
                tracing::warn!("push token lookup failed");
                return;
            };
            for row in rows {
                let Ok(platform) = row.try_get::<String, _>("platform") else {
                    continue;
                };
                let Ok(token) = row.try_get::<String, _>("token") else {
                    continue;
                };
                if let Err(error) = push.send_wake(&device_id, &platform, &token).await {
                    tracing::warn!(error = ?error, platform = %platform, "push wake failed");
                }
            }
        });
    }
}

fn ws_presence_key(device_id: &str) -> String {
    format!("ws:live:{device_id}")
}

/// `GET /ws`: authenticated WebSocket that replays queued entries in order and
/// accepts `{"ack":"<entry_id>"}` text frames.
pub async fn websocket_route(
    State(state): State<GatewayState>,
    parts: Parts,
    upgrade: WebSocketUpgrade,
) -> Result<axum::response::Response, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:ws:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        60,
        60,
    )
    .await?;
    let reader = state.redis().open_stream_reader().await?;
    let device_id = auth.device_id;
    Ok(upgrade
        .max_message_size(64 * 1024)
        .max_frame_size(64 * 1024)
        .on_upgrade(move |socket| ws_session(state, device_id, socket, reader)))
}

async fn ws_session(
    state: GatewayState,
    device_id: String,
    mut socket: WebSocket,
    reader: sg_store::RedisStreamReader,
) {
    let presence_key = ws_presence_key(&device_id);
    if let Err(error) = state
        .redis()
        .set_with_expiry(&presence_key, WS_PRESENCE_TTL_SECS, "1")
        .await
    {
        tracing::warn!(error = ?error, "websocket presence marker failed");
    }
    let pending = match state.redis().pending(&device_id).await {
        Ok(entries) => entries,
        Err(error) => {
            let _ = state.redis().delete_key(&presence_key).await;
            tracing::warn!(error = ?error, "websocket replay failed");
            return;
        }
    };
    let mut last_id = "0-0".to_owned();
    for entry in pending {
        last_id.clone_from(&entry.entry_id);
        if send_entry(&mut socket, &device_id, &entry).await.is_err() {
            return;
        }
    }

    let (tx, mut rx) = tokio::sync::mpsc::channel::<QueuedEnvelope>(128);
    let reader_device = device_id.clone();
    let reader_task = tokio::spawn(async move {
        let mut reader = reader;
        let mut cursor = last_id;
        loop {
            match reader.read_block(&reader_device, &cursor, 500, 5_000).await {
                Ok(batch) => {
                    for entry in batch.entries {
                        cursor.clone_from(&entry.entry_id);
                        if tx.send(entry).await.is_err() {
                            return;
                        }
                    }
                }
                Err(error) => {
                    tracing::warn!(error = ?error, "websocket stream read stopped");
                    return;
                }
            }
        }
    });

    let mut presence = tokio::time::interval(Duration::from_secs(WS_PRESENCE_REFRESH_SECS));
    presence.set_missed_tick_behavior(tokio::time::MissedTickBehavior::Delay);
    loop {
        tokio::select! {
            _ = presence.tick() => {
                let _ = state
                    .redis()
                    .set_with_expiry(&presence_key, WS_PRESENCE_TTL_SECS, "1")
                    .await;
            }
            maybe_entry = rx.recv() => {
                let Some(entry) = maybe_entry else { break; };
                if send_entry(&mut socket, &device_id, &entry).await.is_err() {
                    break;
                }
            }
            incoming = socket.recv() => {
                match incoming {
                    Some(Ok(Message::Text(text))) => {
                        handle_ack(&state, &device_id, text.as_str()).await;
                    }
                    Some(Ok(Message::Close(_))) | None => break,
                    Some(Ok(_)) => {}
                    Some(Err(_)) => break,
                }
            }
        }
    }
    reader_task.abort();
    let _ = state.redis().delete_key(&presence_key).await;
}

async fn handle_ack(state: &GatewayState, device_id: &str, text: &str) {
    #[derive(Deserialize)]
    struct AckFrame {
        ack: String,
    }
    let Ok(frame) = serde_json::from_str::<AckFrame>(text) else {
        return;
    };
    if frame.ack.is_empty()
        || frame.ack.len() > 64
        || !frame.ack.bytes().all(|b| b.is_ascii_digit() || b == b'-')
    {
        return;
    }
    if let Err(error) = state.redis().ack(device_id, &frame.ack).await {
        tracing::warn!(error = ?error, "websocket ack failed");
    }
}

async fn send_entry(
    socket: &mut WebSocket,
    device_id: &str,
    entry: &QueuedEnvelope,
) -> Result<(), axum::Error> {
    let ts = entry
        .entry_id
        .split_once('-')
        .and_then(|(ms, _)| ms.parse::<u64>().ok())
        .unwrap_or(0);
    let payload = serde_json::json!({
        "id": entry.entry_id,
        "device_id": device_id,
        "ts": ts,
        "bytes": STANDARD.encode(&entry.envelope),
    });
    socket.send(Message::Text(payload.to_string().into())).await
}

fn validate_envelopes(envelopes: &[EnvelopeUpload]) -> Result<(), ApiError> {
    if envelopes.is_empty() || envelopes.len() > MAX_ENVELOPES_PER_REQUEST {
        return Err(ApiError::BadRequest("invalid_envelope_count"));
    }
    for envelope in envelopes {
        if !is_uuid(&envelope.device_id) {
            return Err(ApiError::BadRequest("invalid_device_id"));
        }
        if envelope.bytes.is_empty() || envelope.bytes.len() > MAX_ENVELOPE_BYTES * 2 {
            return Err(ApiError::BadRequest("invalid_envelope_bytes"));
        }
        if !matches!(envelope.class.as_str(), "message" | "call") {
            return Err(ApiError::BadRequest("invalid_envelope_class"));
        }
        if let Some(ttl) = envelope.ttl_s
            && (ttl == 0 || ttl > MAX_TTL_SECS)
        {
            return Err(ApiError::BadRequest("invalid_ttl"));
        }
    }
    Ok(())
}

fn current_time_ms() -> Result<u64, ApiError> {
    let duration = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|_| ApiError::Internal)?;
    u64::try_from(duration.as_millis()).map_err(|_| ApiError::Internal)
}
