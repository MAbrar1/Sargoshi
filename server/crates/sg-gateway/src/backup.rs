//! @summary Encrypted backup blob storage endpoints with opaque account-scoped ids, quotas and idempotent writes (SG:ENG-25).
use axum::Json;
use axum::body::{Body, Bytes};
use axum::extract::{Path, Query, State};
use axum::http::request::Parts;
use axum::http::{StatusCode, header};
use axum::response::Response;
use serde::Deserialize;
use sha2::{Digest, Sha256};
use sqlx::Row;

use sg_store::StoreError;

use crate::GatewayState;
use crate::error::ApiError;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode};

/// Default per-account quota for encrypted backup blobs (100 MiB).
pub const DEFAULT_BACKUP_QUOTA_BYTES: u64 = 100 * 1024 * 1024;
/// Largest accepted backup quota through environment configuration (100 GiB).
pub const MAX_BACKUP_QUOTA_BYTES: u64 = 100 * 1024 * 1024 * 1024;
/// Largest single backup blob accepted by the database constraint (16 MiB).
pub const MAX_BACKUP_BLOB_BYTES: u64 = 16 * 1024 * 1024;
/// Maximum number of blobs returned by one list request.
pub const MAX_BACKUP_LIST_ITEMS: i64 = 1_000;

/// Reads `SG_BACKUP_QUOTA_BYTES` from the environment with a safe default.
pub fn quota_from_env() -> Result<u64, StoreError> {
    match std::env::var("SG_BACKUP_QUOTA_BYTES") {
        Err(std::env::VarError::NotPresent) => Ok(DEFAULT_BACKUP_QUOTA_BYTES),
        Err(_) => Err(StoreError::InvalidConfig("SG_BACKUP_QUOTA_BYTES")),
        Ok(value) if value.trim().is_empty() => Ok(DEFAULT_BACKUP_QUOTA_BYTES),
        Ok(value) => {
            let parsed = value
                .trim()
                .parse::<u64>()
                .map_err(|_| StoreError::InvalidConfig("SG_BACKUP_QUOTA_BYTES"))?;
            if parsed == 0 || parsed > MAX_BACKUP_QUOTA_BYTES {
                return Err(StoreError::InvalidConfig("SG_BACKUP_QUOTA_BYTES"));
            }
            Ok(parsed)
        }
    }
}

/// Query parameters for listing backup blobs by opaque id prefix.
#[derive(Deserialize)]
pub struct ListQuery {
    prefix: Option<String>,
}

/// `PUT /v1/backup/blobs/{id}`: stores one client-encrypted blob.
/// Repeating the same bytes for the same id is idempotent; different bytes conflict.
pub async fn put_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    body: Bytes,
) -> Result<(StatusCode, Json<serde_json::Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "backup:put").await?;
    validate_blob_id(&id)?;
    let size = u64::try_from(body.len()).map_err(|_| ApiError::Internal)?;
    if size > MAX_BACKUP_BLOB_BYTES {
        return Err(ApiError::BadRequest("backup_blob_too_large"));
    }
    let digest: [u8; 32] = Sha256::digest(&body).into();
    let key = blob_key(&auth.account_id, &id);

    let mut tx = state.postgres().pool().begin().await?;
    let object_lock = format!("backup:obj:{}:{}", auth.account_id, id);
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&object_lock)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT size, sha256, extract(epoch from created_at)::bigint AS created_at, \
         extract(epoch from last_ref_at)::bigint AS last_ref_at FROM backup_blobs \
         WHERE account_id = $1::uuid AND id = $2 FOR UPDATE",
    )
    .bind(&auth.account_id)
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = existing {
        let stored_size =
            u64::try_from(row.try_get::<i64, _>("size")?).map_err(|_| ApiError::Internal)?;
        let stored_hash: Vec<u8> = row.try_get("sha256")?;
        if stored_size != size || stored_hash.as_slice() != digest.as_slice() {
            return Err(ApiError::Conflict("backup_blob_exists"));
        }
        let response = blob_metadata_json(&id, row)?;
        tx.commit().await?;
        return Ok((StatusCode::OK, Json(response)));
    }

    state.blobs().put(&key, body).await?;
    let quota_lock = format!("backup:quota:{}", auth.account_id);
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&quota_lock)
        .execute(&mut *tx)
        .await?;
    let used: i64 = sqlx::query_scalar(
        "SELECT COALESCE(sum(size), 0)::bigint FROM backup_blobs WHERE account_id = $1::uuid",
    )
    .bind(&auth.account_id)
    .fetch_one(&mut *tx)
    .await?;
    let used = u64::try_from(used).map_err(|_| ApiError::Internal)?;
    let new_total = used.saturating_add(size);
    if new_total > state.backup_quota_bytes() {
        tx.rollback().await?;
        state.blobs().delete(&key).await?;
        return Err(ApiError::QuotaExceeded);
    }
    let row = sqlx::query(
        "INSERT INTO backup_blobs (account_id, id, size, sha256) \
         VALUES ($1::uuid, $2, $3, $4) \
         RETURNING size, extract(epoch from created_at)::bigint AS created_at, \
         extract(epoch from last_ref_at)::bigint AS last_ref_at",
    )
    .bind(&auth.account_id)
    .bind(&id)
    .bind(i64::try_from(size).map_err(|_| ApiError::Internal)?)
    .bind(digest.as_slice())
    .fetch_one(&mut *tx)
    .await;
    let row = match row {
        Ok(row) => row,
        Err(error) => {
            let _ = tx.rollback().await;
            let _ = state.blobs().delete(&key).await;
            return Err(error.into());
        }
    };
    let response = blob_metadata_json(&id, row)?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response)))
}

/// `GET /v1/backup/blobs` lists the caller's blobs, optionally by id prefix.
pub async fn list_blobs(
    State(state): State<GatewayState>,
    parts: Parts,
    Query(query): Query<ListQuery>,
) -> Result<Json<serde_json::Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:list:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        600,
        60,
    )
    .await?;
    let prefix = query.prefix.unwrap_or_default();
    if prefix.len() > 128 || !prefix.bytes().all(blob_id_byte) {
        return Err(ApiError::BadRequest("invalid_prefix"));
    }
    let rows = sqlx::query(
        "SELECT id, size, extract(epoch from created_at)::bigint AS created_at, \
         extract(epoch from last_ref_at)::bigint AS last_ref_at FROM backup_blobs \
         WHERE account_id = $1::uuid AND id LIKE $2 \
         ORDER BY id LIMIT $3",
    )
    .bind(&auth.account_id)
    .bind(format!("{prefix}%"))
    .bind(MAX_BACKUP_LIST_ITEMS)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut blobs = Vec::with_capacity(rows.len());
    for row in rows {
        let id: String = row.try_get("id")?;
        blobs.push(blob_metadata_json(&id, row)?);
    }
    Ok(Json(serde_json::json!({
        "blobs": blobs,
        "quota_bytes": state.backup_quota_bytes(),
    })))
}

/// `GET /v1/backup/blobs/{id}` serves the caller's ciphertext bytes.
pub async fn get_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Response, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:read:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        600,
        60,
    )
    .await?;
    validate_blob_id(&id)?;
    let row = sqlx::query("SELECT size FROM backup_blobs WHERE account_id = $1::uuid AND id = $2")
        .bind(&auth.account_id)
        .bind(&id)
        .fetch_optional(state.postgres().pool())
        .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let size = u64::try_from(row.try_get::<i64, _>("size")?).map_err(|_| ApiError::Internal)?;
    let bytes = state.blobs().get(&blob_key(&auth.account_id, &id)).await?;
    if u64::try_from(bytes.len()).map_err(|_| ApiError::Internal)? != size {
        return Err(ApiError::Internal);
    }
    touch_blob(&state, &auth.account_id, &id).await?;
    Response::builder()
        .status(StatusCode::OK)
        .header(header::CONTENT_TYPE, "application/octet-stream")
        .header(header::CONTENT_LENGTH, size.to_string())
        .body(Body::from(bytes))
        .map_err(|_| ApiError::Internal)
}

/// `HEAD /v1/backup/blobs/{id}` returns metadata without the blob body.
pub async fn head_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Response, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:backup:read:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        600,
        60,
    )
    .await?;
    validate_blob_id(&id)?;
    let row = sqlx::query("SELECT size FROM backup_blobs WHERE account_id = $1::uuid AND id = $2")
        .bind(&auth.account_id)
        .bind(&id)
        .fetch_optional(state.postgres().pool())
        .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let size = u64::try_from(row.try_get::<i64, _>("size")?).map_err(|_| ApiError::Internal)?;
    touch_blob(&state, &auth.account_id, &id).await?;
    Response::builder()
        .status(StatusCode::OK)
        .header(header::CONTENT_TYPE, "application/octet-stream")
        .header(header::CONTENT_LENGTH, size.to_string())
        .body(Body::empty())
        .map_err(|_| ApiError::Internal)
}

/// `DELETE /v1/backup/blobs/{id}` deletes the blob and is idempotent.
pub async fn delete_blob(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_write_limits(&state, &auth, "backup:delete").await?;
    validate_blob_id(&id)?;
    let key = blob_key(&auth.account_id, &id);
    let mut tx = state.postgres().pool().begin().await?;
    sqlx::query("DELETE FROM backup_blobs WHERE account_id = $1::uuid AND id = $2")
        .bind(&auth.account_id)
        .bind(&id)
        .execute(&mut *tx)
        .await?;
    state.blobs().delete(&key).await?;
    tx.commit().await?;
    Ok(StatusCode::NO_CONTENT)
}

async fn enforce_write_limits(
    state: &GatewayState,
    auth: &crate::security::AuthContext,
    scope: &str,
) -> Result<(), ApiError> {
    enforce_rate_limit(
        state,
        &format!(
            "rl:{scope}:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        300,
        60,
    )
    .await?;
    enforce_rate_limit(
        state,
        &format!(
            "rl:{scope}:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        600,
        60,
    )
    .await
}

async fn touch_blob(state: &GatewayState, account_id: &str, id: &str) -> Result<(), ApiError> {
    sqlx::query(
        "UPDATE backup_blobs SET last_ref_at = now() WHERE account_id = $1::uuid AND id = $2",
    )
    .bind(account_id)
    .bind(id)
    .execute(state.postgres().pool())
    .await?;
    Ok(())
}

fn blob_metadata_json(id: &str, row: sqlx::postgres::PgRow) -> Result<serde_json::Value, ApiError> {
    let size = u64::try_from(row.try_get::<i64, _>("size")?).map_err(|_| ApiError::Internal)?;
    let created_at: i64 = row.try_get("created_at")?;
    let last_ref_at: i64 = row.try_get("last_ref_at")?;
    Ok(serde_json::json!({
        "id": id,
        "size": size,
        "created_at": created_at,
        "last_ref_at": last_ref_at,
    }))
}

fn validate_blob_id(id: &str) -> Result<(), ApiError> {
    if !(8..=128).contains(&id.len()) || !id.bytes().all(blob_id_byte) {
        return Err(ApiError::BadRequest("invalid_backup_id"));
    }
    Ok(())
}

fn blob_id_byte(byte: u8) -> bool {
    byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_'
}

fn blob_key(account_id: &str, id: &str) -> String {
    format!("backup/{account_id}/{id}")
}
