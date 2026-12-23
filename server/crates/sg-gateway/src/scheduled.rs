//! @summary Scheduled and repeating sealed envelopes, safety check-in timers and due-release worker (SG:ENG-26).
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use axum::Json;
use axum::body::Bytes;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use sqlx::Row;

use crate::GatewayState;
use crate::error::ApiError;
use crate::relay::{EnvelopeUpload, validate_envelopes};
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode, is_uuid};

/// Longest schedule horizon allowed (5 years).
pub const MAX_SCHEDULE_HORIZON_SECS: u64 = 5 * 365 * 24 * 60 * 60;
/// Shortest repeat interval in seconds.
pub const MIN_REPEAT_SECS: u64 = 60;
/// Longest check-in timer or single extension (30 days).
pub const MAX_CHECKIN_HORIZON_SECS: u64 = 30 * 24 * 60 * 60;
/// Background due-release worker interval in seconds.
pub const RELEASE_WORKER_INTERVAL_SECS: u64 = 5;
const STREAM_TTL_MS: u64 = 30 * 24 * 60 * 60 * 1000;
const MAX_BATCH_PER_SWEEP: i64 = 100;

/// Request body for `POST /v1/messages/{username}/scheduled`.
#[derive(Serialize, Deserialize)]
pub struct ScheduleRequest {
    /// Sealed envelopes addressed to recipient devices.
    pub envelopes: Vec<EnvelopeUpload>,
    /// First release time in Unix seconds.
    pub release_at: u64,
    /// Optional repeat interval in seconds (minimum 60).
    pub repeat_every_s: Option<u64>,
    /// Last release time in Unix seconds for repeating schedules.
    pub repeat_until: Option<u64>,
}

/// Response for a created scheduled envelope batch.
#[derive(Debug, Serialize, Deserialize, PartialEq, Eq)]
pub struct ScheduleResponse {
    /// Random server identifier.
    pub id: String,
    /// First release time in Unix seconds.
    pub release_at: u64,
    /// Repeat interval in seconds, when repeating.
    pub repeat_every_s: Option<u64>,
    /// Last release time in Unix seconds, when repeating.
    pub repeat_until: Option<u64>,
}

/// Request body for `POST /v1/checkins`.
#[derive(Serialize, Deserialize)]
pub struct CheckinRequest {
    /// Pre-sealed envelopes released to trusted contacts when the timer expires.
    pub envelopes_for_trusted_contacts: Vec<EnvelopeUpload>,
    /// Deadline in Unix seconds.
    pub deadline: u64,
}

/// Response for a new check-in timer.
#[derive(Debug, Serialize, Deserialize, PartialEq, Eq)]
pub struct CheckinResponse {
    /// Random server identifier.
    pub id: String,
    /// Deadline in Unix seconds.
    pub deadline: u64,
    /// Normal heartbeat interval in seconds.
    pub interval_secs: u64,
}

/// Optional heartbeat body; `extend_s` adds time (default one interval).
#[derive(Debug, Serialize, Deserialize)]
pub struct HeartbeatRequest {
    /// Seconds to add to the deadline.
    pub extend_s: Option<u64>,
}

/// `POST /v1/messages/{username}/scheduled`: stores sealed envelopes and a
/// release time, with optional repeat rule. The write needs `Idempotency-Key`.
pub async fn create_schedule(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(username): Path<String>,
    Json(request): Json<ScheduleRequest>,
) -> Result<(StatusCode, Json<serde_json::Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "schedule", 30, 60).await?;
    let username = normalize_username(&username)?;
    validate_envelopes(&request.envelopes)?;
    let now = now_secs()?;
    validate_schedule_times(&request, now)?;
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    let request_hash: [u8; 32] =
        Sha256::digest(serde_json::to_vec(&request).map_err(|_| ApiError::Internal)?).into();

    let target = sqlx::query_scalar::<_, String>(
        "SELECT id::text FROM accounts WHERE username = CAST($1 AS citext) AND deleted_at IS NULL",
    )
    .bind(&username)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(recipient_account) = target else {
        return Err(ApiError::NotFound);
    };

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("schedule:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    if let Some(response) = replay_idempotent(
        &mut tx,
        &auth.account_id,
        "scheduled",
        &key_hash,
        &request_hash,
        201,
    )
    .await?
    {
        tx.commit().await?;
        return Ok((StatusCode::CREATED, Json(response)));
    }

    let id = sqlx::query_scalar::<_, String>("SELECT gen_random_uuid()::text")
        .fetch_one(&mut *tx)
        .await?;
    let payload = serde_json::to_vec(&request.envelopes).map_err(|_| ApiError::Internal)?;
    let payload_ref = format!("scheduled/{id}.json");
    state
        .blobs()
        .put(&payload_ref, Bytes::from(payload.clone()))
        .await?;
    let payload_bytes = i64::try_from(payload.len()).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO scheduled_envelopes \
         (id, account_id, recipient_account, release_at, next_release_at, repeat_every_s, repeat_until, payload_ref, payload_bytes) \
         VALUES ($1::uuid, $2::uuid, $3::uuid, to_timestamp($4::double precision), to_timestamp($4::double precision), $5, \
         CASE WHEN $6::bigint IS NULL THEN NULL ELSE to_timestamp($6::double precision) END, $7, $8)",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .bind(&recipient_account)
    .bind(i64::try_from(request.release_at).map_err(|_| ApiError::Internal)?)
    .bind(request.repeat_every_s.map(|v| i64::try_from(v).map_err(|_| ApiError::Internal)).transpose()?)
    .bind(request.repeat_until.map(|v| i64::try_from(v).map_err(|_| ApiError::Internal)).transpose()?)
    .bind(&payload_ref)
    .bind(payload_bytes)
    .execute(&mut *tx)
    .await?;

    let response = ScheduleResponse {
        id,
        release_at: request.release_at,
        repeat_every_s: request.repeat_every_s,
        repeat_until: request.repeat_until,
    };
    let response_json = serde_json::to_value(&response).map_err(|_| ApiError::Internal)?;
    store_idempotent(
        &mut tx,
        &auth.account_id,
        "scheduled",
        &key_hash,
        &request_hash,
        201,
        &response_json,
    )
    .await?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response_json)))
}

/// `DELETE /v1/scheduled/{id}` cancels a schedule and is idempotent.
pub async fn cancel_schedule(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "schedule-cancel", 60, 60).await?;
    if !is_uuid(&id) {
        return Ok(StatusCode::NO_CONTENT);
    }
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT account_id::text, payload_ref, canceled_at IS NULL AS active \
         FROM scheduled_envelopes WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Ok(StatusCode::NO_CONTENT);
    };
    let owner: String = row.try_get("account_id")?;
    if owner != auth.account_id {
        return Ok(StatusCode::NO_CONTENT);
    }
    let active: bool = row.try_get("active")?;
    let payload_ref: String = row.try_get("payload_ref")?;
    if active {
        sqlx::query(
            "UPDATE scheduled_envelopes SET canceled_at = now(), completed_at = COALESCE(completed_at, now()) WHERE id = $1::uuid",
        )
        .bind(&id)
        .execute(&mut *tx)
        .await?;
    }
    tx.commit().await?;
    state.blobs().delete(&payload_ref).await?;
    Ok(StatusCode::NO_CONTENT)
}

/// `POST /v1/checkins`: starts a safety check-in timer with pre-sealed
/// envelopes for trusted contacts. The write needs `Idempotency-Key`.
pub async fn create_checkin(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<CheckinRequest>,
) -> Result<(StatusCode, Json<serde_json::Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "checkin", 20, 30).await?;
    validate_envelopes(&request.envelopes_for_trusted_contacts)?;
    let now = now_secs()?;
    if request.deadline <= now || request.deadline > now.saturating_add(MAX_CHECKIN_HORIZON_SECS) {
        return Err(ApiError::BadRequest("invalid_deadline"));
    }
    let interval_secs = request.deadline - now;
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    let request_hash: [u8; 32] =
        Sha256::digest(serde_json::to_vec(&request).map_err(|_| ApiError::Internal)?).into();

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("checkin:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    if let Some(response) = replay_idempotent(
        &mut tx,
        &auth.account_id,
        "checkin",
        &key_hash,
        &request_hash,
        201,
    )
    .await?
    {
        tx.commit().await?;
        return Ok((StatusCode::CREATED, Json(response)));
    }

    let id = sqlx::query_scalar::<_, String>("SELECT gen_random_uuid()::text")
        .fetch_one(&mut *tx)
        .await?;
    let payload = serde_json::to_vec(&request.envelopes_for_trusted_contacts)
        .map_err(|_| ApiError::Internal)?;
    let payload_ref = format!("checkins/{id}.json");
    state
        .blobs()
        .put(&payload_ref, Bytes::from(payload.clone()))
        .await?;
    let payload_bytes = i64::try_from(payload.len()).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO checkins \
         (id, account_id, deadline, interval_secs, payload_ref, payload_bytes) \
         VALUES ($1::uuid, $2::uuid, to_timestamp($3::double precision), $4, $5, $6)",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .bind(i64::try_from(request.deadline).map_err(|_| ApiError::Internal)?)
    .bind(i64::try_from(interval_secs).map_err(|_| ApiError::Internal)?)
    .bind(&payload_ref)
    .bind(payload_bytes)
    .execute(&mut *tx)
    .await?;
    let response = CheckinResponse {
        id,
        deadline: request.deadline,
        interval_secs,
    };
    let response_json = serde_json::to_value(&response).map_err(|_| ApiError::Internal)?;
    store_idempotent(
        &mut tx,
        &auth.account_id,
        "checkin",
        &key_hash,
        &request_hash,
        201,
        &response_json,
    )
    .await?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response_json)))
}

/// `POST /v1/checkins/{id}/heartbeat`: extends the timer deadline and is
/// idempotent through the required `Idempotency-Key` header.
pub async fn heartbeat_checkin(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    body: Bytes,
) -> Result<Json<serde_json::Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "checkin-heartbeat", 120, 120).await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    let extend_request = parse_heartbeat_body(&body)?;
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    let mut request_hasher = Sha256::new();
    request_hasher.update(id.as_bytes());
    request_hasher.update([0_u8]);
    if let Some(extend) = extend_request.extend_s {
        request_hasher.update(extend.to_be_bytes());
    }
    let request_hash: [u8; 32] = request_hasher.finalize().into();

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("checkin-hb:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    if let Some(response) = replay_idempotent(
        &mut tx,
        &auth.account_id,
        "checkin_heartbeat",
        &key_hash,
        &request_hash,
        200,
    )
    .await?
    {
        tx.commit().await?;
        return Ok(Json(response));
    }

    let row = sqlx::query(
        "SELECT account_id::text, canceled_at IS NOT NULL AS canceled, released_at IS NOT NULL AS released, \
         extract(epoch from deadline)::bigint AS deadline_epoch, interval_secs, \
         extract(epoch from now())::bigint AS now_epoch \
         FROM checkins WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let owner: String = row.try_get("account_id")?;
    if owner != auth.account_id {
        return Err(ApiError::NotFound);
    }
    let canceled: bool = row.try_get("canceled")?;
    let released: bool = row.try_get("released")?;
    if canceled || released {
        return Err(ApiError::Conflict("checkin_closed"));
    }
    let deadline_epoch: i64 = row.try_get("deadline_epoch")?;
    let interval_secs: i64 = row.try_get("interval_secs")?;
    let now_epoch: i64 = row.try_get("now_epoch")?;
    if deadline_epoch <= now_epoch {
        return Err(ApiError::Conflict("checkin_expired"));
    }
    let extend = extend_request
        .extend_s
        .unwrap_or_else(|| u64::try_from(interval_secs).unwrap_or(1));
    if extend == 0 || extend > MAX_CHECKIN_HORIZON_SECS {
        return Err(ApiError::BadRequest("invalid_extend"));
    }
    let now_u64 = u64::try_from(now_epoch).map_err(|_| ApiError::Internal)?;
    let base = deadline_epoch.max(now_epoch);
    let new_deadline = u64::try_from(base)
        .map_err(|_| ApiError::Internal)?
        .saturating_add(extend);
    if new_deadline > now_u64.saturating_add(MAX_CHECKIN_HORIZON_SECS) {
        return Err(ApiError::BadRequest("deadline_too_far"));
    }
    let updated = sqlx::query(
        "UPDATE checkins SET deadline = to_timestamp($2::double precision), heartbeat_at = now() \
         WHERE id = $1::uuid \
         RETURNING extract(epoch from deadline)::bigint AS deadline_epoch, \
         extract(epoch from heartbeat_at)::bigint AS heartbeat_epoch",
    )
    .bind(&id)
    .bind(i64::try_from(new_deadline).map_err(|_| ApiError::Internal)?)
    .fetch_one(&mut *tx)
    .await?;
    let deadline_epoch: i64 = updated.try_get("deadline_epoch")?;
    let heartbeat_epoch: i64 = updated.try_get("heartbeat_epoch")?;
    let response_json = serde_json::json!({
        "id": id,
        "deadline": deadline_epoch,
        "heartbeat_at": heartbeat_epoch,
    });
    store_idempotent(
        &mut tx,
        &auth.account_id,
        "checkin_heartbeat",
        &key_hash,
        &request_hash,
        200,
        &response_json,
    )
    .await?;
    tx.commit().await?;
    Ok(Json(response_json))
}

/// `DELETE /v1/checkins/{id}` cancels a timer and is idempotent.
pub async fn cancel_checkin(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "checkin-cancel", 60, 60).await?;
    if !is_uuid(&id) {
        return Ok(StatusCode::NO_CONTENT);
    }
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT account_id::text, payload_ref, canceled_at IS NULL AS active \
         FROM checkins WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Ok(StatusCode::NO_CONTENT);
    };
    let owner: String = row.try_get("account_id")?;
    if owner != auth.account_id {
        return Ok(StatusCode::NO_CONTENT);
    }
    let active: bool = row.try_get("active")?;
    let payload_ref: String = row.try_get("payload_ref")?;
    if active {
        sqlx::query("UPDATE checkins SET canceled_at = now() WHERE id = $1::uuid")
            .bind(&id)
            .execute(&mut *tx)
            .await?;
    }
    tx.commit().await?;
    state.blobs().delete(&payload_ref).await?;
    Ok(StatusCode::NO_CONTENT)
}

/// Releases all due scheduled envelope batches at or before `now_secs`.
/// Returns the number of schedule occurrences released.
pub async fn release_due_scheduled(state: &GatewayState, now_secs: u64) -> Result<u64, ApiError> {
    let now_ms = now_secs.saturating_mul(1_000);
    let trim_before = now_ms.saturating_sub(STREAM_TTL_MS);
    let mut released = 0_u64;
    let mut cleanup_keys = Vec::new();
    let mut tx = state.postgres().pool().begin().await?;
    let rows = sqlx::query(
        "SELECT id::text, recipient_account::text, payload_ref, \
         extract(epoch from next_release_at)::bigint AS next_epoch, \
         CASE WHEN repeat_until IS NULL THEN NULL ELSE extract(epoch from repeat_until)::bigint END AS until_epoch, \
         repeat_every_s, canceled_at IS NOT NULL AS canceled, completed_at IS NOT NULL AS completed \
         FROM scheduled_envelopes \
         WHERE next_release_at <= to_timestamp($1::double precision) \
         ORDER BY next_release_at LIMIT $2 FOR UPDATE SKIP LOCKED",
    )
    .bind(i64::try_from(now_secs).map_err(|_| ApiError::Internal)?)
    .bind(MAX_BATCH_PER_SWEEP)
    .fetch_all(&mut *tx)
    .await?;
    for row in rows {
        let id: String = row.try_get("id")?;
        let canceled: bool = row.try_get("canceled")?;
        let completed: bool = row.try_get("completed")?;
        if canceled || completed {
            continue;
        }
        let recipient_account: String = row.try_get("recipient_account")?;
        let payload_ref: String = row.try_get("payload_ref")?;
        let next_epoch: i64 = row.try_get("next_epoch")?;
        let until_epoch: Option<i64> = row.try_get("until_epoch")?;
        let repeat_every: Option<i64> = row.try_get("repeat_every_s")?;
        match state.blobs().get(&payload_ref).await {
            Ok(bytes) => match serde_json::from_slice::<Vec<EnvelopeUpload>>(&bytes) {
                Ok(envelopes) if validate_envelopes(&envelopes).is_ok() => {
                    enqueue_envelopes(state, Some(&recipient_account), &envelopes, trim_before)
                        .await?;
                    released = released.saturating_add(1);
                }
                _ => {
                    tracing::warn!(schedule_id = %id, "scheduled payload invalid; closing schedule");
                }
            },
            Err(sg_store::StoreError::NotFound) => {
                tracing::warn!(schedule_id = %id, "scheduled payload missing; closing schedule");
            }
            Err(error) => return Err(error.into()),
        }
        let (next_release_epoch, completed_now) = match repeat_every {
            Some(interval) if interval > 0 => {
                let next = next_epoch.saturating_add(interval);
                let within = until_epoch.is_some_and(|until| next <= until);
                if within {
                    (Some(next), false)
                } else {
                    (None, true)
                }
            }
            _ => (None, true),
        };
        if let Some(next) = next_release_epoch {
            sqlx::query(
                "UPDATE scheduled_envelopes SET next_release_at = to_timestamp($2::double precision), \
                 released_at = COALESCE(released_at, now()), release_count = release_count + 1 \
                 WHERE id = $1::uuid",
            )
            .bind(&id)
            .bind(next)
            .execute(&mut *tx)
            .await?;
        } else if completed_now {
            sqlx::query(
                "UPDATE scheduled_envelopes SET completed_at = now(), \
                 released_at = COALESCE(released_at, now()), release_count = release_count + 1 \
                 WHERE id = $1::uuid",
            )
            .bind(&id)
            .execute(&mut *tx)
            .await?;
            cleanup_keys.push(payload_ref);
        }
    }
    tx.commit().await?;
    cleanup_payloads(state, cleanup_keys).await;
    Ok(released)
}

/// Releases all expired check-in timers at or before `now_secs` and queues
/// their pre-sealed envelopes. Returns the number of timers released.
pub async fn release_due_checkins(state: &GatewayState, now_secs: u64) -> Result<u64, ApiError> {
    let now_ms = now_secs.saturating_mul(1_000);
    let trim_before = now_ms.saturating_sub(STREAM_TTL_MS);
    let mut released = 0_u64;
    let mut cleanup_keys = Vec::new();
    let mut tx = state.postgres().pool().begin().await?;
    let rows = sqlx::query(
        "SELECT id::text, payload_ref, canceled_at IS NOT NULL AS canceled, \
         released_at IS NOT NULL AS released \
         FROM checkins \
         WHERE canceled_at IS NULL AND released_at IS NULL \
           AND deadline <= to_timestamp($1::double precision) \
         ORDER BY deadline LIMIT $2 FOR UPDATE SKIP LOCKED",
    )
    .bind(i64::try_from(now_secs).map_err(|_| ApiError::Internal)?)
    .bind(MAX_BATCH_PER_SWEEP)
    .fetch_all(&mut *tx)
    .await?;
    for row in rows {
        let id: String = row.try_get("id")?;
        let canceled: bool = row.try_get("canceled")?;
        let already: bool = row.try_get("released")?;
        if canceled || already {
            continue;
        }
        let payload_ref: String = row.try_get("payload_ref")?;
        match state.blobs().get(&payload_ref).await {
            Ok(bytes) => match serde_json::from_slice::<Vec<EnvelopeUpload>>(&bytes) {
                Ok(envelopes) if validate_envelopes(&envelopes).is_ok() => {
                    enqueue_envelopes(state, None, &envelopes, trim_before).await?;
                    released = released.saturating_add(1);
                }
                _ => {
                    tracing::warn!(checkin_id = %id, "check-in payload invalid; closing timer");
                }
            },
            Err(sg_store::StoreError::NotFound) => {
                tracing::warn!(checkin_id = %id, "check-in payload missing; closing timer");
            }
            Err(error) => return Err(error.into()),
        }
        sqlx::query("UPDATE checkins SET released_at = now() WHERE id = $1::uuid")
            .bind(&id)
            .execute(&mut *tx)
            .await?;
        cleanup_keys.push(payload_ref);
    }
    tx.commit().await?;
    cleanup_payloads(state, cleanup_keys).await;
    Ok(released)
}

/// Spawns the periodic due-release worker for scheduled envelopes and check-ins.
pub fn spawn_release_worker(state: GatewayState) -> tokio::task::JoinHandle<()> {
    tokio::spawn(async move {
        // SG-ALLOW: periodic timer sweep for scheduled and check-in deadlines.
        let mut ticker = tokio::time::interval(Duration::from_secs(RELEASE_WORKER_INTERVAL_SECS));
        loop {
            ticker.tick().await;
            let now = match now_secs() {
                Ok(value) => value,
                Err(error) => {
                    tracing::error!(error = ?error, "release worker clock failed");
                    continue;
                }
            };
            if let Err(error) = release_due_scheduled(&state, now).await {
                tracing::error!(error = ?error, "scheduled envelope release failed");
            }
            if let Err(error) = release_due_checkins(&state, now).await {
                tracing::error!(error = ?error, "check-in release failed");
            }
        }
    })
}

async fn enqueue_envelopes(
    state: &GatewayState,
    recipient_account: Option<&str>,
    envelopes: &[EnvelopeUpload],
    trim_before_ms: u64,
) -> Result<(), ApiError> {
    for envelope in envelopes {
        let bytes = STANDARD
            .decode(envelope.bytes.trim())
            .map_err(|_| ApiError::BadRequest("invalid_envelope_bytes"))?;
        if bytes.is_empty() || bytes.len() > 64 * 1024 {
            return Err(ApiError::BadRequest("invalid_envelope_bytes"));
        }
        let device = sqlx::query(
            "SELECT d.account_id::text, d.revoked_at IS NOT NULL AS revoked, \
             a.deleted_at IS NOT NULL AS deleted \
             FROM devices d JOIN accounts a ON a.id = d.account_id WHERE d.id = $1::uuid",
        )
        .bind(&envelope.device_id)
        .fetch_optional(state.postgres().pool())
        .await?;
        let Some(device) = device else {
            continue;
        };
        let owner: String = device.try_get("account_id")?;
        let revoked: bool = device.try_get("revoked")?;
        let deleted: bool = device.try_get("deleted")?;
        if revoked || deleted {
            continue;
        }
        if let Some(expected) = recipient_account
            && owner != expected
        {
            continue;
        }
        state
            .redis()
            .append_trimmed(&envelope.device_id, &bytes, trim_before_ms)
            .await?;
    }
    Ok(())
}

async fn cleanup_payloads(state: &GatewayState, keys: Vec<String>) {
    for key in keys {
        if let Err(error) = state.blobs().delete(&key).await {
            tracing::warn!(error = ?error, "time feature payload cleanup failed");
        }
    }
}

fn validate_schedule_times(request: &ScheduleRequest, now: u64) -> Result<(), ApiError> {
    if request.release_at == 0 || request.release_at > now.saturating_add(MAX_SCHEDULE_HORIZON_SECS)
    {
        return Err(ApiError::BadRequest("invalid_release_at"));
    }
    match (request.repeat_every_s, request.repeat_until) {
        (Some(interval), Some(until)) => {
            if !(MIN_REPEAT_SECS..=MAX_SCHEDULE_HORIZON_SECS).contains(&interval)
                || until <= request.release_at
                || until > request.release_at.saturating_add(MAX_SCHEDULE_HORIZON_SECS)
            {
                return Err(ApiError::BadRequest("invalid_repeat_rule"));
            }
        }
        (None, None) => {}
        _ => return Err(ApiError::BadRequest("invalid_repeat_rule")),
    }
    Ok(())
}

fn parse_heartbeat_body(body: &Bytes) -> Result<HeartbeatRequest, ApiError> {
    if body.is_empty() {
        return Ok(HeartbeatRequest { extend_s: None });
    }
    serde_json::from_slice(body).map_err(|_| ApiError::BadRequest("invalid_heartbeat_body"))
}

fn normalize_username(username: &str) -> Result<String, ApiError> {
    let username = username.trim().to_ascii_lowercase();
    if username.is_empty() || username.len() > 32 {
        return Err(ApiError::BadRequest("invalid_lookup_handle"));
    }
    Ok(username)
}

async fn enforce_write_limits(
    state: &GatewayState,
    auth: &crate::security::AuthContext,
    scope: &str,
    account_limit: u64,
    device_limit: u64,
) -> Result<(), ApiError> {
    enforce_rate_limit(
        state,
        &format!(
            "rl:{scope}:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        account_limit,
        60,
    )
    .await?;
    enforce_rate_limit(
        state,
        &format!(
            "rl:{scope}:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        device_limit,
        60,
    )
    .await
}

fn required_idempotency_key(parts: &Parts) -> Result<String, ApiError> {
    let value = parts
        .headers
        .get("idempotency-key")
        .ok_or(ApiError::BadRequest("missing_idempotency_key"))?;
    let text = value
        .to_str()
        .map_err(|_| ApiError::BadRequest("invalid_idempotency_key"))?;
    if !(8..=128).contains(&text.len())
        || !text
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
    {
        return Err(ApiError::BadRequest("invalid_idempotency_key"));
    }
    Ok(text.to_owned())
}

async fn replay_idempotent(
    tx: &mut sqlx::Transaction<'_, sqlx::Postgres>,
    account_id: &str,
    scope: &str,
    key_hash: &[u8; 32],
    request_hash: &[u8; 32],
    expected_status: i32,
) -> Result<Option<serde_json::Value>, ApiError> {
    let existing = sqlx::query(
        "SELECT request_hash, response_status, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = $2 AND key_hash = $3",
    )
    .bind(account_id)
    .bind(scope)
    .bind(key_hash.as_slice())
    .fetch_optional(&mut **tx)
    .await?;
    if let Some(row) = existing {
        let stored_hash: Vec<u8> = row.try_get("request_hash")?;
        if stored_hash.as_slice() != request_hash.as_slice() {
            return Err(ApiError::Conflict("idempotency_key_reused"));
        }
        let status: i32 = row.try_get("response_status")?;
        if status != expected_status {
            return Err(ApiError::Internal);
        }
        let body_text: String = row.try_get("response_body")?;
        let body: serde_json::Value =
            serde_json::from_str(&body_text).map_err(|_| ApiError::Internal)?;
        return Ok(Some(body));
    }
    Ok(None)
}

async fn store_idempotent(
    tx: &mut sqlx::Transaction<'_, sqlx::Postgres>,
    account_id: &str,
    scope: &str,
    key_hash: &[u8; 32],
    request_hash: &[u8; 32],
    status: i32,
    response: &serde_json::Value,
) -> Result<(), ApiError> {
    let response_text = serde_json::to_string(response).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, $2, $3, $4, $5, $6)",
    )
    .bind(account_id)
    .bind(scope)
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(status)
    .bind(response_text)
    .execute(&mut **tx)
    .await?;
    Ok(())
}

fn now_secs() -> Result<u64, ApiError> {
    let duration = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map_err(|_| ApiError::Internal)?;
    Ok(duration.as_secs())
}
