//! @summary Encrypted resumable media storage: random ids, chunked upload, 2 GB cap, range download, owner delete and 30-day or hard-delete retention cleanup (SG:ENG-22).
use std::time::Duration;

use axum::Json;
use axum::body::{Body, Bytes};
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::http::header::{
    ACCEPT_RANGES, CACHE_CONTROL, CONTENT_LENGTH, CONTENT_RANGE, CONTENT_TYPE, HeaderValue, RANGE,
};
use axum::http::request::Parts;
use axum::response::Response;
use futures_util::stream;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use sqlx::Row;

use crate::GatewayState;
use crate::error::ApiError;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode};

/// Fixed size of every non-final chunk uploaded by clients (1 MiB).
pub const MEDIA_CHUNK_BYTES: usize = 1024 * 1024;
/// Maximum encrypted media object size (2 GiB).
pub const MAX_MEDIA_BYTES: u64 = 2 * 1024 * 1024 * 1024;
/// Maximum number of chunks for a 2 GiB object at the fixed chunk size.
pub const MAX_MEDIA_CHUNKS: u32 = 2048;
/// Days after the last reference before a completed media object is deleted.
pub const MEDIA_RETENTION_DAYS: i64 = 30;
/// How often the gateway binary runs the retention sweep.
pub const MEDIA_SWEEP_INTERVAL_SECS: u64 = 3_600;
const MAX_IDEMPOTENCY_KEY_LEN: usize = 128;

/// Request body for `POST /v1/media`.
#[derive(Deserialize)]
pub struct InitMediaRequest {
    /// Exact total ciphertext size in bytes (1 to 2 GiB).
    pub size: u64,
}

/// Response for `POST /v1/media`.
#[derive(Serialize, Deserialize, PartialEq, Eq)]
pub struct InitMediaResponse {
    /// Random, unguessable media id used in later calls.
    pub id: String,
    /// Fixed chunk size in bytes.
    pub chunk_size: usize,
    /// Expected number of chunks for the declared size.
    pub chunk_count: u32,
    /// Maximum allowed object size in bytes.
    pub max_bytes: u64,
    /// Declared total ciphertext size in bytes.
    pub size: u64,
}

/// Response for one chunk upload.
#[derive(Serialize)]
pub struct ChunkResponse {
    /// Zero-based chunk index stored.
    pub index: u32,
    /// Stored chunk size in bytes.
    pub size: usize,
    /// Always true when the chunk is present.
    pub uploaded: bool,
    /// Total chunks currently stored for this upload.
    pub uploaded_chunks: u64,
}

/// Response for `GET /v1/media/{id}/status`.
#[derive(Serialize)]
pub struct MediaStatusResponse {
    /// Media id.
    pub id: String,
    /// Declared total size in bytes.
    pub size: u64,
    /// Fixed chunk size in bytes.
    pub chunk_size: usize,
    /// Expected number of chunks.
    pub chunk_count: u32,
    /// Zero-based indexes that are already stored.
    pub uploaded_chunks: Vec<u32>,
    /// True after `complete` succeeds.
    pub completed: bool,
}

/// Response for `POST /v1/media/{id}/complete`.
#[derive(Serialize)]
pub struct CompleteMediaResponse {
    /// Media id.
    pub id: String,
    /// Final ciphertext size in bytes.
    pub size: u64,
    /// SHA-256 of the complete ciphertext as lowercase hex.
    pub sha256: String,
    /// Number of chunks stored.
    pub chunk_count: u32,
    /// True when the object is complete.
    pub completed: bool,
}

/// `POST /v1/media`: starts a resumable upload and returns a random id.
/// The write is idempotent through the required `Idempotency-Key` header.
pub async fn init_media(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<InitMediaRequest>,
) -> Result<(StatusCode, Json<serde_json::Value>), ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:init:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    if request.size == 0 {
        return Err(ApiError::BadRequest("invalid_media_size"));
    }
    if request.size > MAX_MEDIA_BYTES {
        return Err(ApiError::BadRequest("media_too_large"));
    }
    let chunk_count = expected_chunk_count(request.size, MEDIA_CHUNK_BYTES)
        .ok_or(ApiError::BadRequest("media_too_large"))?;
    let idempotency_key = required_idempotency_key(&parts)?;
    let key_hash: [u8; 32] = Sha256::digest(idempotency_key.as_bytes()).into();
    let request_hash: [u8; 32] = Sha256::digest(request.size.to_be_bytes()).into();

    let mut tx = state.postgres().pool().begin().await?;
    let lock_scope = format!(
        "media-init:{}:{}",
        auth.account_id,
        hex_encode(key_hash.as_slice())
    );
    sqlx::query("SELECT pg_advisory_xact_lock(hashtext($1)::bigint)")
        .bind(&lock_scope)
        .execute(&mut *tx)
        .await?;
    let existing = sqlx::query(
        "SELECT request_hash, response_body FROM idempotency_keys \
         WHERE account_id = $1::uuid AND scope = $2 AND key_hash = $3",
    )
    .bind(&auth.account_id)
    .bind("media_init")
    .bind(key_hash.as_slice())
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(row) = existing {
        let stored_hash: Vec<u8> = row.try_get("request_hash")?;
        if stored_hash.as_slice() != request_hash.as_slice() {
            return Err(ApiError::Conflict("idempotency_key_reused"));
        }
        let body_text: String = row.try_get("response_body")?;
        let body: serde_json::Value =
            serde_json::from_str(&body_text).map_err(|_| ApiError::Internal)?;
        tx.commit().await?;
        return Ok((StatusCode::CREATED, Json(body)));
    }

    let id = AuthConfig::new_token("m")?;
    let zero_hash = [0_u8; 32];
    sqlx::query(
        "INSERT INTO media_blobs \
         (id, owner_account, size, sha256, expected_size, chunk_size, chunk_count) \
         VALUES ($1, $2::uuid, 0, $3, $4, $5, 0)",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .bind(zero_hash.as_slice())
    .bind(i64::try_from(request.size).map_err(|_| ApiError::Internal)?)
    .bind(i32::try_from(MEDIA_CHUNK_BYTES).map_err(|_| ApiError::Internal)?)
    .execute(&mut *tx)
    .await?;

    let response = InitMediaResponse {
        id,
        chunk_size: MEDIA_CHUNK_BYTES,
        chunk_count,
        max_bytes: MAX_MEDIA_BYTES,
        size: request.size,
    };
    let response_json = serde_json::to_value(&response).map_err(|_| ApiError::Internal)?;
    let response_text = serde_json::to_string(&response_json).map_err(|_| ApiError::Internal)?;
    sqlx::query(
        "INSERT INTO idempotency_keys \
         (account_id, scope, key_hash, request_hash, response_status, response_body) \
         VALUES ($1::uuid, $2, $3, $4, 201, $5)",
    )
    .bind(&auth.account_id)
    .bind("media_init")
    .bind(key_hash.as_slice())
    .bind(request_hash.as_slice())
    .bind(response_text)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok((StatusCode::CREATED, Json(response_json)))
}

/// `PUT /v1/media/{id}/chunks/{index}`: stores one client-encrypted chunk.
/// Retrying the same index with the same bytes is idempotent.
pub async fn upload_chunk(
    State(state): State<GatewayState>,
    parts: Parts,
    Path((id, index)): Path<(String, u32)>,
    body: Bytes,
) -> Result<Json<ChunkResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:chunk:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        1200,
        60,
    )
    .await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:chunk:dev:{}",
            hex_encode(&AuthConfig::hash_token(&auth.device_id))
        ),
        600,
        60,
    )
    .await?;
    validate_media_id(&id)?;
    if index >= MAX_MEDIA_CHUNKS {
        return Err(ApiError::BadRequest("invalid_chunk_index"));
    }
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT owner_account::text, expected_size, chunk_size, completed_at IS NOT NULL AS completed \
         FROM media_blobs WHERE id = $1 FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let owner_account: String = row.try_get("owner_account")?;
    if owner_account != auth.account_id {
        return Err(ApiError::NotFound);
    }
    let completed: bool = row.try_get("completed")?;
    if completed {
        return Err(ApiError::Conflict("media_complete"));
    }
    let expected_size =
        u64::try_from(row.try_get::<i64, _>("expected_size")?).map_err(|_| ApiError::Internal)?;
    let chunk_size =
        usize::try_from(row.try_get::<i32, _>("chunk_size")?).map_err(|_| ApiError::Internal)?;
    let chunk_count = expected_chunk_count(expected_size, chunk_size)
        .ok_or(ApiError::BadRequest("media_too_large"))?;
    if index >= chunk_count {
        return Err(ApiError::BadRequest("invalid_chunk_index"));
    }
    let expected_len =
        expected_chunk_len(expected_size, chunk_size, index).ok_or(ApiError::Internal)?;
    if body.len() != expected_len {
        return Err(ApiError::BadRequest("invalid_chunk_size"));
    }
    let chunk_hash: [u8; 32] = Sha256::digest(&body).into();
    let existing = sqlx::query(
        "SELECT size, sha256 FROM media_chunks WHERE media_id = $1 AND chunk_index = $2",
    )
    .bind(&id)
    .bind(i32::try_from(index).map_err(|_| ApiError::Internal)?)
    .fetch_optional(&mut *tx)
    .await?;
    if let Some(existing) = existing {
        let stored_size =
            usize::try_from(existing.try_get::<i32, _>("size")?).map_err(|_| ApiError::Internal)?;
        let stored_hash: Vec<u8> = existing.try_get("sha256")?;
        if stored_size != body.len() || stored_hash.as_slice() != chunk_hash.as_slice() {
            return Err(ApiError::Conflict("chunk_conflict"));
        }
        let uploaded: i64 =
            sqlx::query_scalar("SELECT count(*)::bigint FROM media_chunks WHERE media_id = $1")
                .bind(&id)
                .fetch_one(&mut *tx)
                .await?;
        tx.commit().await?;
        return Ok(Json(ChunkResponse {
            index,
            size: body.len(),
            uploaded: true,
            uploaded_chunks: u64::try_from(uploaded).unwrap_or(0),
        }));
    }

    let key = chunk_key(&id, index);
    state.blobs().put(&key, body.clone()).await?;
    sqlx::query(
        "INSERT INTO media_chunks (media_id, chunk_index, size, sha256) \
         VALUES ($1, $2, $3, $4)",
    )
    .bind(&id)
    .bind(i32::try_from(index).map_err(|_| ApiError::Internal)?)
    .bind(i32::try_from(body.len()).map_err(|_| ApiError::Internal)?)
    .bind(chunk_hash.as_slice())
    .execute(&mut *tx)
    .await?;
    let uploaded: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM media_chunks WHERE media_id = $1")
            .bind(&id)
            .fetch_one(&mut *tx)
            .await?;
    tx.commit().await?;
    Ok(Json(ChunkResponse {
        index,
        size: body.len(),
        uploaded: true,
        uploaded_chunks: u64::try_from(uploaded).unwrap_or(0),
    }))
}

/// `GET /v1/media/{id}/status`: returns uploaded chunk indexes for resume.
pub async fn media_status(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Json<MediaStatusResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:status:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        300,
        60,
    )
    .await?;
    validate_media_id(&id)?;
    let row = sqlx::query(
        "SELECT expected_size, chunk_size, completed_at IS NOT NULL AS completed \
         FROM media_blobs WHERE id = $1 AND owner_account = $2::uuid",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let expected_size =
        u64::try_from(row.try_get::<i64, _>("expected_size")?).map_err(|_| ApiError::Internal)?;
    let chunk_size =
        usize::try_from(row.try_get::<i32, _>("chunk_size")?).map_err(|_| ApiError::Internal)?;
    let completed: bool = row.try_get("completed")?;
    let chunk_count = expected_chunk_count(expected_size, chunk_size).ok_or(ApiError::Internal)?;
    let indexes: Vec<i32> = sqlx::query_scalar(
        "SELECT chunk_index FROM media_chunks WHERE media_id = $1 ORDER BY chunk_index",
    )
    .bind(&id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut uploaded_chunks = Vec::with_capacity(indexes.len());
    for index in indexes {
        uploaded_chunks.push(u32::try_from(index).map_err(|_| ApiError::Internal)?);
    }
    Ok(Json(MediaStatusResponse {
        id,
        size: expected_size,
        chunk_size,
        chunk_count,
        uploaded_chunks,
        completed,
    }))
}

/// `POST /v1/media/{id}/complete`: verifies all chunks are present, hashes the
/// ciphertext and marks the object ready for download. Repeating it is safe.
pub async fn complete_media(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Json<CompleteMediaResponse>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:complete:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    validate_media_id(&id)?;
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT owner_account::text, expected_size, chunk_size, chunk_count, \
                completed_at IS NOT NULL AS completed, size, sha256 \
         FROM media_blobs WHERE id = $1 FOR UPDATE",
    )
    .bind(&id)
    .fetch_optional(&mut *tx)
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let owner_account: String = row.try_get("owner_account")?;
    if owner_account != auth.account_id {
        return Err(ApiError::NotFound);
    }
    let completed: bool = row.try_get("completed")?;
    if completed {
        let size = u64::try_from(row.try_get::<i64, _>("size")?).map_err(|_| ApiError::Internal)?;
        let stored_chunk_count =
            u32::try_from(row.try_get::<i32, _>("chunk_count")?).map_err(|_| ApiError::Internal)?;
        let stored_hash: Vec<u8> = row.try_get("sha256")?;
        tx.commit().await?;
        return Ok(Json(CompleteMediaResponse {
            id,
            size,
            sha256: hex_encode(&stored_hash),
            chunk_count: stored_chunk_count,
            completed: true,
        }));
    }
    let expected_size =
        u64::try_from(row.try_get::<i64, _>("expected_size")?).map_err(|_| ApiError::Internal)?;
    let chunk_size =
        usize::try_from(row.try_get::<i32, _>("chunk_size")?).map_err(|_| ApiError::Internal)?;
    let chunk_count = expected_chunk_count(expected_size, chunk_size).ok_or(ApiError::Internal)?;
    let chunk_rows: Vec<(i32, i32)> = sqlx::query_as(
        "SELECT chunk_index, size FROM media_chunks WHERE media_id = $1 ORDER BY chunk_index",
    )
    .bind(&id)
    .fetch_all(&mut *tx)
    .await?;
    if chunk_rows.len() != usize::try_from(chunk_count).map_err(|_| ApiError::Internal)? {
        return Err(ApiError::Conflict("upload_incomplete"));
    }
    for (expected_index, (stored_index, stored_size)) in chunk_rows.iter().enumerate() {
        let expected_index = u32::try_from(expected_index).map_err(|_| ApiError::Internal)?;
        if *stored_index != i32::try_from(expected_index).map_err(|_| ApiError::Internal)? {
            return Err(ApiError::Conflict("upload_incomplete"));
        }
        let expected_len = expected_chunk_len(expected_size, chunk_size, expected_index)
            .ok_or(ApiError::Internal)?;
        if usize::try_from(*stored_size).map_err(|_| ApiError::Internal)? != expected_len {
            return Err(ApiError::Conflict("upload_incomplete"));
        }
    }

    let mut hasher = Sha256::new();
    for index in 0..chunk_count {
        let bytes = state.blobs().get(&chunk_key(&id, index)).await?;
        let expected_len =
            expected_chunk_len(expected_size, chunk_size, index).ok_or(ApiError::Internal)?;
        if bytes.len() != expected_len {
            return Err(ApiError::Conflict("upload_incomplete"));
        }
        hasher.update(&bytes);
    }
    let digest: [u8; 32] = hasher.finalize().into();
    sqlx::query(
        "UPDATE media_blobs SET size = $2, sha256 = $3, chunk_count = $4, \
         completed_at = now(), last_ref_at = now() WHERE id = $1",
    )
    .bind(&id)
    .bind(i64::try_from(expected_size).map_err(|_| ApiError::Internal)?)
    .bind(digest.as_slice())
    .bind(i32::try_from(chunk_count).map_err(|_| ApiError::Internal)?)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok(Json(CompleteMediaResponse {
        id,
        size: expected_size,
        sha256: hex_encode(&digest),
        chunk_count,
        completed: true,
    }))
}

/// `GET /v1/media/{id}`: downloads a completed object with optional HTTP range.
pub async fn download_media(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<Response, ApiError> {
    let _auth = authenticate(&state, &parts).await?;
    validate_media_id(&id)?;
    let row = sqlx::query(
        "SELECT size, chunk_size FROM media_blobs WHERE id = $1 AND completed_at IS NOT NULL",
    )
    .bind(&id)
    .fetch_optional(state.postgres().pool())
    .await?;
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    let size = u64::try_from(row.try_get::<i64, _>("size")?).map_err(|_| ApiError::Internal)?;
    let chunk_size =
        usize::try_from(row.try_get::<i32, _>("chunk_size")?).map_err(|_| ApiError::Internal)?;
    if size == 0 || chunk_size == 0 {
        return Err(ApiError::Internal);
    }

    let range_header = parts.headers.get(RANGE);
    let (start, end, partial) = match range_header {
        Some(value) => {
            let text = value
                .to_str()
                .map_err(|_| ApiError::RangeNotSatisfiable(size))?;
            let (start, end) = parse_range(text, size)?;
            (start, end, true)
        }
        None => (0, size - 1, false),
    };
    let chunk_size_u64 = u64::try_from(chunk_size).map_err(|_| ApiError::Internal)?;
    let first_chunk = start / chunk_size_u64;
    let last_chunk = end / chunk_size_u64;
    let first_offset = usize::try_from(start % chunk_size_u64).map_err(|_| ApiError::Internal)?;
    let last_end = usize::try_from(end % chunk_size_u64).map_err(|_| ApiError::Internal)? + 1;
    let blobs = state.blobs().clone();
    if first_chunk == last_chunk {
        let index = u32::try_from(first_chunk).map_err(|_| ApiError::Internal)?;
        let bytes = blobs
            .get_range(
                &chunk_key(&id, index),
                u64::try_from(first_offset).map_err(|_| ApiError::Internal)?,
                u64::try_from(last_end).map_err(|_| ApiError::Internal)?,
            )
            .await?;
        if usize::try_from(end - start + 1).map_err(|_| ApiError::Internal)? != bytes.len() {
            return Err(ApiError::Internal);
        }
        return media_response(Body::from(bytes), start, end, size, partial);
    }
    let media_id = id.clone();
    let stream_state = (
        blobs,
        media_id,
        first_chunk,
        last_chunk,
        first_offset,
        last_end,
        chunk_size,
        first_chunk,
    );
    let body_stream = stream::unfold(
        stream_state,
        |(blobs, media_id, first, last, first_off, last_end, chunk_size, current)| async move {
            if current > last {
                return None;
            }
            let key = chunk_key(&media_id, u32::try_from(current).ok()?);
            let begin = if current == first { first_off } else { 0 };
            let finish = if current == last {
                last_end
            } else {
                chunk_size
            };
            let range_start = u64::try_from(begin).ok()?;
            let range_end = u64::try_from(finish).ok()?;
            let result = match blobs.get_range(&key, range_start, range_end).await {
                Ok(bytes) if bytes.len() == finish.saturating_sub(begin) => Ok(bytes),
                Ok(_) => Err(std::io::Error::other("media chunk truncated")),
                Err(_) => Err(std::io::Error::other("media chunk unavailable")),
            };
            Some((
                result,
                (
                    blobs,
                    media_id,
                    first,
                    last,
                    first_off,
                    last_end,
                    chunk_size,
                    current + 1,
                ),
            ))
        },
    );
    media_response(Body::from_stream(body_stream), start, end, size, partial)
}

fn media_response(
    body: Body,
    start: u64,
    end: u64,
    size: u64,
    partial: bool,
) -> Result<Response, ApiError> {
    let length = end - start + 1;
    let mut response = Response::new(body);
    *response.status_mut() = if partial {
        StatusCode::PARTIAL_CONTENT
    } else {
        StatusCode::OK
    };
    let headers = response.headers_mut();
    headers.insert(
        CONTENT_TYPE,
        HeaderValue::from_static("application/octet-stream"),
    );
    headers.insert(ACCEPT_RANGES, HeaderValue::from_static("bytes"));
    headers.insert(CACHE_CONTROL, HeaderValue::from_static("no-store"));
    headers.insert(
        CONTENT_LENGTH,
        HeaderValue::from_str(&length.to_string()).map_err(|_| ApiError::Internal)?,
    );
    if partial {
        headers.insert(
            CONTENT_RANGE,
            HeaderValue::from_str(&format!("bytes {start}-{end}/{size}"))
                .map_err(|_| ApiError::Internal)?,
        );
    }
    Ok(response)
}

/// `DELETE /v1/media/{id}`: the owner removes the metadata and every stored
/// chunk immediately. Repeating the delete on an absent media id succeeds.
pub async fn delete_media(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:del:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    validate_media_id(&id)?;
    let owner = sqlx::query_scalar::<_, String>(
        "SELECT owner_account::text FROM media_blobs WHERE id = $1",
    )
    .bind(&id)
    .fetch_optional(state.postgres().pool())
    .await?;
    match owner {
        Some(owner) if owner != auth.account_id => return Err(ApiError::NotFound),
        Some(_) => {
            delete_stored_chunks(&state, &id).await?;
            sqlx::query("DELETE FROM media_blobs WHERE id = $1")
                .bind(&id)
                .execute(state.postgres().pool())
                .await?;
            sqlx::query("DELETE FROM media_delete_queue WHERE media_id = $1")
                .bind(&id)
                .execute(state.postgres().pool())
                .await?;
        }
        None => {}
    }
    Ok(StatusCode::NO_CONTENT)
}

/// `POST /v1/media/{id}/reference`: refreshes the last-reference time so the
/// object stays alive for another 30 days. Any authenticated holder of the
/// random media id may record a reference.
pub async fn reference_media(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:media:ref:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    validate_media_id(&id)?;
    let updated = sqlx::query(
        "UPDATE media_blobs SET last_ref_at = now() \
         WHERE id = $1 AND completed_at IS NOT NULL",
    )
    .bind(&id)
    .execute(state.postgres().pool())
    .await?;
    if updated.rows_affected() == 0 {
        return Err(ApiError::NotFound);
    }
    Ok(StatusCode::NO_CONTENT)
}

/// Deletes media objects queued for cleanup, whose owner account is soft
/// deleted, or whose last reference is older than 30 days. A delete trigger
/// queues media ids removed by hard account deletion (cascades) so object
/// storage chunks are still cleaned. Objects are removed before metadata rows
/// so a failed delete can be retried safely.
pub async fn purge_expired_media(state: &GatewayState) -> Result<u64, ApiError> {
    let queued: Vec<String> =
        sqlx::query_scalar("SELECT media_id FROM media_delete_queue ORDER BY queued_at, media_id")
            .fetch_all(state.postgres().pool())
            .await?;
    for id in queued {
        delete_stored_chunks(state, &id).await?;
        sqlx::query("DELETE FROM media_delete_queue WHERE media_id = $1")
            .bind(&id)
            .execute(state.postgres().pool())
            .await?;
    }
    let ids: Vec<String> = sqlx::query_scalar(
        "SELECT m.id FROM media_blobs m JOIN accounts a ON a.id = m.owner_account \
         WHERE a.deleted_at IS NOT NULL \
            OR (m.completed_at IS NOT NULL AND m.last_ref_at < now() - make_interval(days => $1)) \
            OR (m.completed_at IS NULL AND m.created_at < now() - make_interval(days => $1))",
    )
    .bind(i32::try_from(MEDIA_RETENTION_DAYS).map_err(|_| ApiError::Internal)?)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut removed = 0_u64;
    for id in ids {
        delete_stored_chunks(state, &id).await?;
        let deleted = sqlx::query("DELETE FROM media_blobs WHERE id = $1")
            .bind(&id)
            .execute(state.postgres().pool())
            .await?;
        sqlx::query("DELETE FROM media_delete_queue WHERE media_id = $1")
            .bind(&id)
            .execute(state.postgres().pool())
            .await?;
        removed = removed.saturating_add(deleted.rows_affected());
    }
    Ok(removed)
}

async fn delete_stored_chunks(state: &GatewayState, id: &str) -> Result<(), ApiError> {
    let prefix = media_prefix(id);
    let objects = state.blobs().list_prefix(&prefix).await?;
    for object in objects {
        state.blobs().delete(&object.key).await?;
    }
    Ok(())
}

/// Starts the periodic retention sweep task used by the gateway binary.
pub fn spawn_media_retention(state: GatewayState) -> tokio::task::JoinHandle<()> {
    tokio::spawn(async move {
        loop {
            match purge_expired_media(&state).await {
                Ok(removed) if removed > 0 => {
                    tracing::info!(removed, "expired media purged");
                }
                Ok(_) => {}
                Err(error) => {
                    tracing::warn!(error = ?error, "media retention sweep failed");
                }
            }
            // SG-ALLOW: hourly retention sweep interval, not an artificial delay.
            tokio::time::sleep(Duration::from_secs(MEDIA_SWEEP_INTERVAL_SECS)).await;
        }
    })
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

fn validate_media_id(id: &str) -> Result<(), ApiError> {
    let Some(rest) = id.strip_prefix("m_") else {
        return Err(ApiError::BadRequest("invalid_media_id"));
    };
    if rest.len() != 43
        || !rest
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        return Err(ApiError::BadRequest("invalid_media_id"));
    }
    Ok(())
}

fn media_prefix(id: &str) -> String {
    format!("media/{id}/")
}

fn chunk_key(id: &str, index: u32) -> String {
    format!("media/{id}/chunks/{index:08}")
}

fn expected_chunk_count(size: u64, chunk_size: usize) -> Option<u32> {
    let chunk_size = u64::try_from(chunk_size).ok()?;
    if chunk_size == 0 {
        return None;
    }
    let count = size.div_ceil(chunk_size);
    if count == 0 || count > u64::from(MAX_MEDIA_CHUNKS) {
        return None;
    }
    u32::try_from(count).ok()
}

fn expected_chunk_len(size: u64, chunk_size: usize, index: u32) -> Option<usize> {
    let chunk_size = u64::try_from(chunk_size).ok()?;
    let index = u64::from(index);
    let start = index.checked_mul(chunk_size)?;
    if start >= size {
        return None;
    }
    let remaining = size - start;
    usize::try_from(remaining.min(chunk_size)).ok()
}

fn parse_range(value: &str, size: u64) -> Result<(u64, u64), ApiError> {
    let invalid = || ApiError::RangeNotSatisfiable(size);
    let spec = value.trim().strip_prefix("bytes=").ok_or_else(invalid)?;
    if spec.contains(',') {
        return Err(invalid());
    }
    let (start_text, end_text) = spec.split_once('-').ok_or_else(invalid)?;
    if start_text.is_empty() {
        let suffix: u64 = end_text.parse().map_err(|_| invalid())?;
        if suffix == 0 {
            return Err(invalid());
        }
        let start = size.saturating_sub(suffix);
        return Ok((start, size - 1));
    }
    let start: u64 = start_text.parse().map_err(|_| invalid())?;
    if start >= size {
        return Err(invalid());
    }
    let end = if end_text.is_empty() {
        size - 1
    } else {
        let parsed: u64 = end_text.parse().map_err(|_| invalid())?;
        if parsed < start {
            return Err(invalid());
        }
        parsed.min(size - 1)
    };
    Ok((start, end))
}
