//! @summary Safety and lifecycle endpoints: unverified reports, appeals, account self-deletion, backup blob quotas and age band storage (SG:ENG-25).
use axum::Json;
use axum::body::{Body, Bytes};
use axum::extract::{Path, Query, State};
use axum::http::StatusCode;
use axum::http::header::{CACHE_CONTROL, CONTENT_LENGTH, CONTENT_TYPE, HeaderValue};
use axum::http::request::Parts;
use axum::response::Response;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::Deserialize;
use serde_json::{Value, json};
use sha2::{Digest, Sha256};
use sqlx::Row;

use sg_store::StoreError;

use crate::GatewayState;
use crate::accounts;
use crate::error::ApiError;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode, is_uuid};

/// Default free backup quota in bytes (100 MiB).
pub const DEFAULT_BACKUP_FREE_QUOTA_BYTES: u64 = 100 * 1024 * 1024;
/// Default paid backup quota in bytes (5 GiB).
pub const DEFAULT_BACKUP_PAID_QUOTA_BYTES: u64 = 5 * 1024 * 1024 * 1024;
/// Maximum number of attachments accepted in one report.
pub const MAX_REPORT_ATTACHMENTS: usize = 4;
/// Maximum decoded size of one report attachment.
pub const MAX_REPORT_ATTACHMENT_BYTES: usize = 64 * 1024;
/// Maximum total decoded size of all report attachments.
pub const MAX_REPORT_TOTAL_ATTACHMENT_BYTES: usize = 256 * 1024;
const MAX_IDEMPOTENCY_KEY_LEN: usize = 128;
const AGE_BANDS: [&str; 3] = ["under_13", "13_15", "16_over"];

/// Configuration for account backup storage quotas. Both values come from the
/// environment in production; tests may supply smaller explicit values.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct BackupConfig {
    free_quota_bytes: u64,
    paid_quota_bytes: u64,
}

impl Default for BackupConfig {
    fn default() -> Self {
        Self {
            free_quota_bytes: DEFAULT_BACKUP_FREE_QUOTA_BYTES,
            paid_quota_bytes: DEFAULT_BACKUP_PAID_QUOTA_BYTES,
        }
    }
}

impl BackupConfig {
    /// Builds quota settings from explicit byte values.
    #[must_use]
    pub fn new(free_quota_bytes: u64, paid_quota_bytes: u64) -> Self {
        Self {
            free_quota_bytes,
            paid_quota_bytes,
        }
    }

    /// Reads backup quotas from `SG_BACKUP_FREE_QUOTA_BYTES` (default 100 MiB)
    /// and `SG_BACKUP_PAID_QUOTA_BYTES` (default 5 GiB).
    pub fn from_env() -> Result<Self, StoreError> {
        let free = env_quota(
            "SG_BACKUP_FREE_QUOTA_BYTES",
            DEFAULT_BACKUP_FREE_QUOTA_BYTES,
        )?;
        let paid = env_quota(
            "SG_BACKUP_PAID_QUOTA_BYTES",
            DEFAULT_BACKUP_PAID_QUOTA_BYTES,
        )?;
        if free == 0 || paid < free {
            return Err(StoreError::InvalidConfig("SG_BACKUP_FREE_QUOTA_BYTES"));
        }
        Ok(Self {
            free_quota_bytes: free,
            paid_quota_bytes: paid,
        })
    }

    /// Returns the quota for an account tier (`free` or `paid`).
    #[must_use]
    pub fn quota_for(&self, tier: &str) -> u64 {
        if tier == "paid" {
            self.paid_quota_bytes
        } else {
            self.free_quota_bytes
        }
    }

    /// Returns the configured free quota.
    #[must_use]
    pub fn free_quota_bytes(&self) -> u64 {
        self.free_quota_bytes
    }

    /// Returns the configured paid quota.
    #[must_use]
    pub fn paid_quota_bytes(&self) -> u64 {
        self.paid_quota_bytes
    }
}

fn env_quota(name: &'static str, default: u64) -> Result<u64, StoreError> {
    match std::env::var(name) {
        Ok(value) if value.trim().is_empty() => Ok(default),
        Ok(value) => value
            .trim()
            .parse::<u64>()
            .map_err(|_| StoreError::InvalidConfig(name)),
        Err(std::env::VarError::NotPresent) => Ok(default),
        Err(_) => Err(StoreError::InvalidConfig(name)),
    }
}

/// Request body for `POST /v1/reports`.
#[derive(Deserialize)]
pub struct ReportRequest {
    /// Username or active burner username of the reported account.
    pub reported_username: String,
    /// Reporter-chosen reason text.
    pub reason: String,
    /// Optional base64 attachments the reporter chose to include.
    #[serde(default)]
    pub attachments: Vec<String>,
}

/// Request body for `POST /v1/appeals`.
#[derive(Deserialize)]
pub struct AppealRequest {
    /// Report id that the reported account appeals.
    pub case_id: String,
    /// Appeal text written by the reported account.
    pub text: String,
}

/// Request body for `PUT /v1/accounts/age-band`. Unknown fields such as a date
/// of birth are rejected.
#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub struct AgeBandRequest {
    /// `under_13`, `13_15` or `16_over`.
    pub age_band: String,
}

/// Query for `GET /v1/backup/blobs`.
#[derive(Deserialize)]
pub struct BackupListQuery {
    /// Optional opaque-id prefix filter.
    pub prefix: Option<String>,
}

/// `POST /v1/reports`: stores what the reporter sent, labelled `unverified`.
/// Requires `Idempotency-Key`.
pub async fn create_report(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<ReportRequest>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:report:create:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        20,
        3_600,
    )
    .await?;
    let idempotency_key = required_idempotency_key(&parts)?;
    let reason = validate_reason(&request.reason)?;
    let reported_username = accounts::validate_username(&request.reported_username)?;
    let reported_id = crate::lifecycle::resolve_account_id(&state, &reported_username)
        .await?
        .ok_or(ApiError::NotFound)?;
    if reported_id == auth.account_id {
        return Err(ApiError::BadRequest("cannot_report_self"));
    }
    let attachments = validate_attachments(&request.attachments)?;
    let payload = if attachments.is_empty() {
        None
    } else {
        Some(
            serde_json::to_vec(&json!({ "attachments": attachments }))
                .map_err(|_| ApiError::Internal)?,
        )
    };
    let request_hash: [u8; 32] = Sha256::digest(
        serde_json::to_string(&json!({
            "reported": reported_id,
            "reason": reason,
            "attachments": attachments,
        }))
        .map_err(|_| ApiError::Internal)?
        .as_bytes(),
    )
    .into();
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("report:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT request_hash, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = 'report_create' AND key_hash = $2",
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
    let row = sqlx::query(
        "INSERT INTO reports (reporter, reported, reason, payload, status) \
         VALUES ($1::uuid, $2::uuid, $3, $4, 'unverified') \
         RETURNING id::text, EXTRACT(EPOCH FROM created_at)::bigint AS created_at",
    )
    .bind(&auth.account_id)
    .bind(&reported_id)
    .bind(&reason)
    .bind(payload.as_deref())
    .fetch_one(&mut *tx)
    .await?;
    let report_id: String = row.try_get("id")?;
    let created_at: i64 = row.try_get("created_at")?;
    let response = json!({
        "report_id": report_id,
        "status": "unverified",
        "created_at": created_at,
        "attachments": attachments.len(),
    });
    let response_text = serde_json::to_string(&response).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, 'report_create', $2, $3, 201, $4)",
    )
    .bind(&auth.account_id)
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(&response_text)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response)))
}

/// `POST /v1/appeals`: lets the reported account open an appeal for its case.
/// Requires `Idempotency-Key`.
pub async fn create_appeal(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<AppealRequest>,
) -> Result<(StatusCode, Json<Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:appeal:create:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    let idempotency_key = required_idempotency_key(&parts)?;
    if !is_uuid(&request.case_id) {
        return Err(ApiError::NotFound);
    }
    let text = validate_appeal_text(&request.text)?;
    let request_hash: [u8; 32] =
        Sha256::digest(format!("{}:{text}", request.case_id).as_bytes()).into();
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("appeal:{}:{}", auth.account_id, hex_encode(&key_hash));
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT request_hash, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = 'appeal_create' AND key_hash = $2",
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
    let reported: Option<String> =
        sqlx::query_scalar("SELECT reported::text FROM reports WHERE id = $1::uuid")
            .bind(&request.case_id)
            .fetch_optional(&mut *tx)
            .await?
            .flatten();
    if reported.as_deref() != Some(auth.account_id.as_str()) {
        return Err(ApiError::NotFound);
    }
    let row = sqlx::query(
        "INSERT INTO appeals (report_id, \"text\", status) \
         VALUES ($1::uuid, $2, 'open') \
         RETURNING id::text, EXTRACT(EPOCH FROM created_at)::bigint AS created_at",
    )
    .bind(&request.case_id)
    .bind(&text)
    .fetch_one(&mut *tx)
    .await?;
    let appeal_id: String = row.try_get("id")?;
    let created_at: i64 = row.try_get("created_at")?;
    let response = json!({
        "appeal_id": appeal_id,
        "case_id": request.case_id,
        "status": "open",
        "created_at": created_at,
    });
    let response_text = serde_json::to_string(&response).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, 'appeal_create', $2, $3, 201, $4)",
    )
    .bind(&auth.account_id)
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(&response_text)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response)))
}

/// `PUT /v1/accounts/age-band`: stores only the age band and the time it was
/// set. A repeated identical band is idempotent; a different band conflicts.
pub async fn set_age_band(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<AgeBandRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:ageband:set:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    if !AGE_BANDS.contains(&request.age_band.as_str()) {
        return Err(ApiError::BadRequest("invalid_age_band"));
    }
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT age_band, EXTRACT(EPOCH FROM age_band_set_at)::bigint AS set_at \
         FROM accounts WHERE id = $1::uuid FOR UPDATE",
    )
    .bind(&auth.account_id)
    .fetch_optional(&mut *tx)
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let existing: Option<String> = row.try_get("age_band")?;
    let existing_set_at: Option<i64> = row.try_get("set_at")?;
    if let Some(band) = existing {
        if band != request.age_band {
            return Err(ApiError::Conflict("age_band_locked"));
        }
        tx.commit().await?;
        return Ok(Json(json!({
            "age_band": band,
            "set_at": existing_set_at,
        })));
    }
    sqlx::query(
        "UPDATE accounts SET age_band = $2, age_band_set_at = to_timestamp($3::double precision) \
         WHERE id = $1::uuid",
    )
    .bind(&auth.account_id)
    .bind(&request.age_band)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok(Json(json!({
        "age_band": request.age_band,
        "set_at": now,
    })))
}

/// `DELETE /v1/accounts`: deletes the account row and every dependent record,
/// removes device queues and backup objects, and purges media chunks now.
pub async fn delete_account(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:delete:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    purge_account_data(&state, &auth.account_id).await?;
    Ok(StatusCode::NO_CONTENT)
}

/// Removes every server row, queue entry, backup object and media item owned
/// by one account. Shared by immediate deletion and the 7-day purge worker.
/// SG:ACC-05 SG:ENG-25
pub async fn purge_account_data(state: &GatewayState, account_id: &str) -> Result<(), ApiError> {
    let mut tx = state.postgres().pool().begin().await?;
    let device_ids: Vec<String> =
        sqlx::query_scalar("SELECT id::text FROM devices WHERE account_id = $1::uuid")
            .bind(account_id)
            .fetch_all(&mut *tx)
            .await?;
    let backup_ids: Vec<String> =
        sqlx::query_scalar("SELECT id FROM backup_blobs WHERE account_id = $1::uuid")
            .bind(account_id)
            .fetch_all(&mut *tx)
            .await?;
    sqlx::query("DELETE FROM reports WHERE reporter = $1::uuid")
        .bind(account_id)
        .execute(&mut *tx)
        .await?;
    let deleted = sqlx::query("DELETE FROM accounts WHERE id = $1::uuid")
        .bind(account_id)
        .execute(&mut *tx)
        .await?;
    if deleted.rows_affected() != 1 {
        return Err(ApiError::Unauthorized);
    }
    tx.commit().await?;

    for device_id in &device_ids {
        state.redis().delete_key(&format!("q:{device_id}")).await?;
        state
            .redis()
            .delete_key(&format!("ws:live:{device_id}"))
            .await?;
        state
            .redis()
            .delete_key(&format!("push:cd:{device_id}"))
            .await?;
    }
    for blob_id in &backup_ids {
        state
            .blobs()
            .delete(&backup_object_key(account_id, blob_id))
            .await?;
    }
    let backup_prefix = format!("backup/{account_id}/");
    for object in state.blobs().list_prefix(&backup_prefix).await? {
        state.blobs().delete(&object.key).await?;
    }
    crate::media::purge_expired_media(state).await?;
    Ok(())
}

/// `PUT /v1/backup/blobs/{id}`: stores one opaque ciphertext blob owned by the
/// authenticated account and enforces its tier quota.
pub async fn put_backup_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    body: Bytes,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:put:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    validate_backup_id(&id)?;
    if body.is_empty() {
        return Err(ApiError::BadRequest("empty_blob"));
    }
    let size = u64::try_from(body.len()).map_err(|_| ApiError::Internal)?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!("backup:{}", auth.account_id);
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let tier: String = sqlx::query_scalar("SELECT backup_tier FROM accounts WHERE id = $1::uuid")
        .bind(&auth.account_id)
        .fetch_optional(&mut *tx)
        .await?
        .ok_or(ApiError::Unauthorized)?;
    let quota = state.backup_config().quota_for(&tier);
    let used: i64 = sqlx::query_scalar(
        "SELECT COALESCE(SUM(size), 0)::bigint FROM backup_blobs \
         WHERE account_id = $1::uuid AND id <> $2",
    )
    .bind(&auth.account_id)
    .bind(&id)
    .fetch_one(&mut *tx)
    .await?;
    let used = u64::try_from(used.max(0)).unwrap_or(0);
    if used.saturating_add(size) > quota {
        return Err(ApiError::Conflict("backup_quota_exceeded"));
    }
    state
        .blobs()
        .put(&backup_object_key(&auth.account_id, &id), body)
        .await?;
    let row = sqlx::query(
        "INSERT INTO backup_blobs (account_id, id, size, created_at, last_ref_at) \
         VALUES ($1::uuid, $2, $3, to_timestamp($4::double precision), to_timestamp($4::double precision)) \
         ON CONFLICT (account_id, id) DO UPDATE SET size = EXCLUDED.size, \
         last_ref_at = to_timestamp($4::double precision) \
         RETURNING EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                   EXTRACT(EPOCH FROM last_ref_at)::bigint AS last_ref_at",
    )
    .bind(&auth.account_id)
    .bind(&id)
    .bind(i64::try_from(size).map_err(|_| ApiError::Internal)?)
    .bind(now as f64)
    .fetch_one(&mut *tx)
    .await?;
    let created_at: i64 = row.try_get("created_at")?;
    let last_ref_at: i64 = row.try_get("last_ref_at")?;
    tx.commit().await?;
    Ok(Json(json!({
        "id": id,
        "size": size,
        "created_at": created_at,
        "last_ref_at": last_ref_at,
        "quota_used": used.saturating_add(size),
    })))
}

/// `GET /v1/backup/blobs/{id}`: downloads one stored ciphertext blob.
pub async fn get_backup_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Response, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:get:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        300,
        60,
    )
    .await?;
    validate_backup_id(&id)?;
    let stored: Option<i64> =
        sqlx::query_scalar("SELECT size FROM backup_blobs WHERE account_id = $1::uuid AND id = $2")
            .bind(&auth.account_id)
            .bind(&id)
            .fetch_optional(state.postgres().pool())
            .await?;
    let Some(stored) = stored else {
        return Err(ApiError::NotFound);
    };
    let bytes = state
        .blobs()
        .get(&backup_object_key(&auth.account_id, &id))
        .await?;
    if i64::try_from(bytes.len()).unwrap_or(-1) != stored {
        return Err(ApiError::Internal);
    }
    let mut response = Response::new(Body::from(bytes));
    *response.status_mut() = StatusCode::OK;
    let headers = response.headers_mut();
    headers.insert(
        CONTENT_TYPE,
        HeaderValue::from_static("application/octet-stream"),
    );
    headers.insert(CACHE_CONTROL, HeaderValue::from_static("no-store"));
    headers.insert(
        CONTENT_LENGTH,
        HeaderValue::from_str(&stored.to_string()).map_err(|_| ApiError::Internal)?,
    );
    Ok(response)
}

/// `HEAD /v1/backup/blobs/{id}`: returns blob metadata without the body.
pub async fn head_backup_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Response, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:head:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        300,
        60,
    )
    .await?;
    validate_backup_id(&id)?;
    let stored: Option<i64> =
        sqlx::query_scalar("SELECT size FROM backup_blobs WHERE account_id = $1::uuid AND id = $2")
            .bind(&auth.account_id)
            .bind(&id)
            .fetch_optional(state.postgres().pool())
            .await?;
    let Some(stored) = stored else {
        return Err(ApiError::NotFound);
    };
    let mut response = Response::new(Body::empty());
    *response.status_mut() = StatusCode::OK;
    let headers = response.headers_mut();
    headers.insert(
        CONTENT_TYPE,
        HeaderValue::from_static("application/octet-stream"),
    );
    headers.insert(CACHE_CONTROL, HeaderValue::from_static("no-store"));
    headers.insert(
        CONTENT_LENGTH,
        HeaderValue::from_str(&stored.to_string()).map_err(|_| ApiError::Internal)?,
    );
    Ok(response)
}

/// `DELETE /v1/backup/blobs/{id}`: removes the metadata row and stored object.
/// Repeating the delete succeeds.
pub async fn delete_backup_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:del:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        60,
        60,
    )
    .await?;
    validate_backup_id(&id)?;
    state
        .blobs()
        .delete(&backup_object_key(&auth.account_id, &id))
        .await?;
    sqlx::query("DELETE FROM backup_blobs WHERE account_id = $1::uuid AND id = $2")
        .bind(&auth.account_id)
        .bind(&id)
        .execute(state.postgres().pool())
        .await?;
    Ok(StatusCode::NO_CONTENT)
}

/// `GET /v1/backup/blobs?prefix=`: lists the account's blobs by opaque id.
pub async fn list_backup_blobs(
    State(state): State<GatewayState>,
    parts: Parts,
    Query(query): Query<BackupListQuery>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:list:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    let prefix = query.prefix.unwrap_or_default();
    if prefix.len() > 64
        || !prefix
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        return Err(ApiError::BadRequest("invalid_prefix"));
    }
    let rows = sqlx::query(
        "SELECT id, size, EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM last_ref_at)::bigint AS last_ref_at \
         FROM backup_blobs WHERE account_id = $1::uuid AND left(id, length($2)) = $2 \
         ORDER BY id LIMIT 200",
    )
    .bind(&auth.account_id)
    .bind(&prefix)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut blobs = Vec::with_capacity(rows.len());
    for row in rows {
        blobs.push(json!({
            "id": row.try_get::<String, _>("id")?,
            "size": row.try_get::<i64, _>("size")?,
            "created_at": row.try_get::<i64, _>("created_at")?,
            "last_ref_at": row.try_get::<i64, _>("last_ref_at")?,
        }));
    }
    Ok(Json(json!({ "blobs": blobs })))
}

fn backup_object_key(account_id: &str, id: &str) -> String {
    format!("backup/{account_id}/{id}")
}

fn validate_backup_id(id: &str) -> Result<(), ApiError> {
    if !(8..=128).contains(&id.len())
        || !id
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        return Err(ApiError::BadRequest("invalid_blob_id"));
    }
    Ok(())
}

fn validate_reason(raw: &str) -> Result<String, ApiError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.chars().count() > 200 || trimmed.chars().any(char::is_control)
    {
        return Err(ApiError::BadRequest("invalid_report_reason"));
    }
    Ok(trimmed.to_owned())
}

fn validate_appeal_text(raw: &str) -> Result<String, ApiError> {
    let trimmed = raw.trim();
    if trimmed.is_empty()
        || trimmed.chars().count() > 4_000
        || trimmed
            .chars()
            .any(|ch| ch.is_control() && !matches!(ch, '\n' | '\t' | '\r'))
    {
        return Err(ApiError::BadRequest("invalid_appeal_text"));
    }
    Ok(trimmed.to_owned())
}

fn validate_attachments(raw: &[String]) -> Result<Vec<String>, ApiError> {
    if raw.len() > MAX_REPORT_ATTACHMENTS {
        return Err(ApiError::BadRequest("too_many_attachments"));
    }
    let mut total = 0_usize;
    let mut cleaned = Vec::with_capacity(raw.len());
    for item in raw {
        let trimmed = item.trim();
        if trimmed.is_empty() {
            return Err(ApiError::BadRequest("invalid_attachment"));
        }
        let decoded = STANDARD
            .decode(trimmed)
            .map_err(|_| ApiError::BadRequest("invalid_attachment"))?;
        if decoded.len() > MAX_REPORT_ATTACHMENT_BYTES {
            return Err(ApiError::BadRequest("attachment_too_large"));
        }
        total = total.saturating_add(decoded.len());
        if total > MAX_REPORT_TOTAL_ATTACHMENT_BYTES {
            return Err(ApiError::BadRequest("attachments_too_large"));
        }
        cleaned.push(trimmed.to_owned());
    }
    Ok(cleaned)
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
