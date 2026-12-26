//! @summary Linked device management endpoints: list devices with health, rename a device, revoke a device and coarse network classes (SG:ACC-03, SG:ACC-04, SG:STC-07, SG:SCR-011, SG:SCR-014).
use std::net::IpAddr;

use axum::Json;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::http::request::Parts;
use serde::Deserialize;
use serde_json::{Value, json};
use sqlx::Row;

use crate::GatewayState;
use crate::accounts;
use crate::error::ApiError;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode, is_uuid};

/// Maximum number of linked devices on one account (raised from 4 to 6).
pub const MAX_LINKED_DEVICES: i64 = 6;

/// Request body for `PATCH /v1/devices/{id}`.
#[derive(Deserialize)]
pub struct RenameDeviceRequest {
    /// New human-readable device name.
    pub name: String,
}

/// Coarse IP class without storing or showing the raw address.
#[must_use]
pub fn ip_class(ip: Option<IpAddr>) -> &'static str {
    match ip {
        Some(IpAddr::V4(addr)) => {
            if addr.is_loopback() || addr.is_private() || addr.is_link_local() {
                "local_network"
            } else {
                "public_network"
            }
        }
        Some(IpAddr::V6(addr)) => {
            let first = addr.segments()[0];
            if addr.is_loopback() || addr.is_unspecified() || (first & 0xfe00) == 0xfc00 {
                "local_network"
            } else {
                "public_network"
            }
        }
        None => "unknown",
    }
}

/// Coarse place class: local network, same public network or unknown.
#[must_use]
pub fn location_class(ip: Option<IpAddr>) -> &'static str {
    match ip_class(ip) {
        "local_network" => "local_network",
        "public_network" => "wide_network",
        _ => "unknown",
    }
}

/// Keeps a client-declared platform short and printable.
#[must_use]
pub fn sanitize_platform(raw: Option<&str>) -> String {
    let value = raw.unwrap_or("android").trim().to_ascii_lowercase();
    let allowed = ["android", "ios", "desktop", "web"];
    if allowed.contains(&value.as_str()) {
        value
    } else {
        "android".to_owned()
    }
}

/// Keeps a client-declared app version short and printable.
#[must_use]
pub fn sanitize_app_version(raw: Option<&str>) -> String {
    let value = raw.unwrap_or("").trim();
    if value.len() <= 32
        && value
            .chars()
            .all(|ch| ch.is_ascii_alphanumeric() || ch == '.' || ch == '-' || ch == '+')
    {
        value.to_owned()
    } else {
        String::new()
    }
}

fn record_json(
    row: &sqlx::postgres::PgRow,
    current_device: &str,
    now: i64,
) -> Result<Value, ApiError> {
    let id: String = row.try_get("id")?;
    let platform: String = row.try_get("platform")?;
    let app_version: String = row.try_get("app_version")?;
    let last_ip_class: String = row.try_get("last_ip_class")?;
    let location_class: String = row.try_get("location_class")?;
    let last_active_at: i64 = row.try_get("last_active_at")?;
    let created_at: i64 = row.try_get("created_at")?;
    let is_current = id == current_device;
    let dormant = now.saturating_sub(last_active_at) > 14 * 24 * 60 * 60;
    let health = if is_current {
        "current"
    } else if dormant {
        "dormant"
    } else {
        "healthy"
    };
    Ok(json!({
        "id": id,
        "name": row.try_get::<String, _>("name")?,
        "platform": platform,
        "app_version": app_version,
        "health": health,
        "is_current": is_current,
        "last_active_at": last_active_at,
        "last_ip_class": last_ip_class,
        "location_class": location_class,
        "created_at": created_at,
    }))
}

/// `GET /v1/devices`: lists active linked devices for the authenticated account. SG:ACC-03 SG:ACC-04
pub async fn list_devices(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:devices:list:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        120,
        60,
    )
    .await?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let rows = sqlx::query(
        "SELECT id::text, name, platform, app_version, last_ip_class, location_class, \
                EXTRACT(EPOCH FROM COALESCE(last_seen_at, created_at))::bigint AS last_active_at, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at \
         FROM devices \
         WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL \
         ORDER BY (id::text = $2) DESC, created_at, id",
    )
    .bind(&auth.account_id)
    .bind(&auth.device_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut devices = Vec::with_capacity(rows.len());
    for row in rows {
        devices.push(record_json(&row, &auth.device_id, now)?);
    }
    Ok(Json(json!({
        "devices": devices,
        "limit": MAX_LINKED_DEVICES,
    })))
}

fn load_device(
    row: Option<sqlx::postgres::PgRow>,
    current_device: &str,
    now: i64,
) -> Result<Json<Value>, ApiError> {
    let Some(row) = row else {
        return Err(ApiError::NotFound);
    };
    Ok(Json(record_json(&row, current_device, now)?))
}

const DEVICE_SELECT: &str = "SELECT id::text, name, platform, app_version, last_ip_class, location_class, \
     EXTRACT(EPOCH FROM COALESCE(last_seen_at, created_at))::bigint AS last_active_at, \
     EXTRACT(EPOCH FROM created_at)::bigint AS created_at \
     FROM devices";

/// `PATCH /v1/devices/{id}`: renames one linked device of the account. SG:ACC-04 SG:STC-07
pub async fn rename_device(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
    Json(request): Json<RenameDeviceRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:devices:rename:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        60,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    accounts::validate_display_name(&request.name)?;
    let name = request.name.trim().to_owned();
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let updated = sqlx::query(
        "UPDATE devices SET name = $3, last_seen_at = to_timestamp($4::double precision) \
         WHERE id = $1::uuid AND account_id = $2::uuid \
           AND approved_at IS NOT NULL AND revoked_at IS NULL",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .bind(&name)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    if updated.rows_affected() == 0 {
        return Err(ApiError::NotFound);
    }
    let row = sqlx::query(sqlx::AssertSqlSafe(format!(
        "{DEVICE_SELECT} WHERE id = $1::uuid AND account_id = $2::uuid"
    )))
    .bind(&id)
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?;
    load_device(row, &auth.device_id, now)
}

/// `DELETE /v1/devices/{id}`: remotely signs a linked device out and revokes its
/// tokens immediately; the current device cannot revoke itself. SG:ACC-03 SG:ACC-04 SG:STC-07
pub async fn revoke_device(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:devices:revoke:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        60,
    )
    .await?;
    if !is_uuid(&id) {
        return Err(ApiError::NotFound);
    }
    if id == auth.device_id {
        return Err(ApiError::BadRequest("cannot_revoke_self"));
    }
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let mut tx = state.postgres().pool().begin().await?;
    let revoked = sqlx::query(
        "UPDATE devices SET revoked_at = to_timestamp($3::double precision), \
                approval_state = 'approved' \
         WHERE id = $1::uuid AND account_id = $2::uuid \
           AND approved_at IS NOT NULL AND revoked_at IS NULL",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    if revoked.rows_affected() == 0 {
        return Err(ApiError::NotFound);
    }
    sqlx::query(
        "UPDATE device_link_requests SET status = 'denied', decided_at = to_timestamp($2::double precision) \
         WHERE device_id = $1::uuid AND status = 'pending'",
    )
    .bind(&id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE access_tokens SET revoked_at = to_timestamp($2::double precision) \
         WHERE device_id = $1::uuid AND revoked_at IS NULL",
    )
    .bind(&id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    sqlx::query(
        "UPDATE refresh_tokens SET revoked_at = to_timestamp($2::double precision) \
         WHERE device_id = $1::uuid AND revoked_at IS NULL",
    )
    .bind(&id)
    .bind(now as f64)
    .execute(&mut *tx)
    .await?;
    tx.commit().await?;
    Ok(StatusCode::NO_CONTENT)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn device_class_helpers_hide_raw_addresses() {
        let local = Some(IpAddr::V4(std::net::Ipv4Addr::new(192, 168, 1, 20)));
        let public = Some(IpAddr::V4(std::net::Ipv4Addr::new(8, 8, 8, 8)));
        assert_eq!(ip_class(local), "local_network");
        assert_eq!(location_class(local), "local_network");
        assert_eq!(ip_class(public), "public_network");
        assert_eq!(location_class(public), "wide_network");
        assert_eq!(ip_class(None), "unknown");
        assert_eq!(location_class(None), "unknown");
    }

    #[test]
    fn device_platform_and_version_are_sanitized() {
        assert_eq!(sanitize_platform(Some(" IOS ")), "ios");
        assert_eq!(sanitize_platform(Some("unknown")), "android");
        assert_eq!(sanitize_platform(None), "android");
        assert_eq!(sanitize_app_version(Some("1.2.3+ab")), "1.2.3+ab");
        assert_eq!(sanitize_app_version(Some("1.0 <script>")), "");
        assert_eq!(sanitize_app_version(Some(&"9".repeat(33))), "");
        assert_eq!(MAX_LINKED_DEVICES, 6);
    }
}
