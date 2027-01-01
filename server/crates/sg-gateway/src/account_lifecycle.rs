//! @summary Account lifecycle endpoints: 7-day deletion undo window, encrypted data export payload, inactive account manager with 30/7/1-day reminders and a due-deletion worker (SG:ACC-05, SG:ACC-15, SG:ACC-18).
use axum::Json;
use axum::extract::State;
use axum::http::request::Parts;
use serde::Deserialize;
use serde_json::{Value, json};
use sqlx::Row;

use crate::GatewayState;
use crate::error::ApiError;
use crate::safety::purge_account_data;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode};

/// Days before a requested account deletion becomes final. SG:ACC-05
pub const ACCOUNT_DELETE_UNDO_DAYS: i64 = 7;
/// Seconds between lifecycle sweeps (due purges and inactivity reminders).
pub const ACCOUNT_LIFECYCLE_SWEEP_SECS: u64 = 300;

/// Request body for `PUT /v1/accounts/inactivity`.
#[derive(Deserialize)]
pub struct InactivityRequest {
    /// `6`, `12` or `24` months, or `null` to turn the timer off.
    pub months: Option<i32>,
}

/// `POST /v1/accounts/delete-request`: starts the 7-day undo window. SG:ACC-05
pub async fn request_delete(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:delete_request:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let purge_after = now.saturating_add(ACCOUNT_DELETE_UNDO_DAYS * 86_400);
    let updated = sqlx::query(
        "UPDATE accounts SET deletion_requested_at = COALESCE(deletion_requested_at, to_timestamp($2::double precision)), \
         purge_after = COALESCE(purge_after, to_timestamp($3::double precision)) \
         WHERE id = $1::uuid AND deleted_at IS NULL \
         RETURNING EXTRACT(EPOCH FROM deletion_requested_at)::bigint AS requested_at, \
                   EXTRACT(EPOCH FROM purge_after)::bigint AS purge_after",
    )
    .bind(&auth.account_id)
    .bind(now as f64)
    .bind(purge_after as f64)
    .fetch_optional(state.postgres().pool())
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let requested_at: i64 = updated.try_get("requested_at")?;
    let purge_after: i64 = updated.try_get("purge_after")?;
    Ok(Json(json!({
        "scheduled": true,
        "undo_days": ACCOUNT_DELETE_UNDO_DAYS,
        "requested_at": requested_at,
        "purge_after": purge_after,
    })))
}

/// `POST /v1/accounts/delete-cancel`: cancels a pending deletion. SG:ACC-05
pub async fn cancel_delete(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:delete_cancel:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        30,
        3_600,
    )
    .await?;
    sqlx::query(
        "UPDATE accounts SET deletion_requested_at = NULL, purge_after = NULL \
         WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .execute(state.postgres().pool())
    .await?;
    Ok(Json(json!({ "cancelled": true })))
}

/// `GET /v1/accounts/deletion`: current pending deletion state. SG:ACC-05
pub async fn deletion_status(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let row = sqlx::query(
        "SELECT deletion_requested_at IS NOT NULL AS pending, \
                COALESCE(EXTRACT(EPOCH FROM deletion_requested_at)::bigint, 0) AS requested_at, \
                COALESCE(EXTRACT(EPOCH FROM purge_after)::bigint, 0) AS purge_after \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let pending: bool = row.try_get("pending")?;
    let requested_at: i64 = row.try_get("requested_at")?;
    let purge_after: i64 = row.try_get("purge_after")?;
    Ok(Json(json!({
        "pending": pending,
        "undo_days": ACCOUNT_DELETE_UNDO_DAYS,
        "requested_at": pending.then_some(requested_at),
        "purge_after": pending.then_some(purge_after),
    })))
}

/// `POST /v1/accounts/data-export`: returns the server-held account data as a
/// JSON archive plus a plain-language summary. The client encrypts the archive
/// with the Recovery Kit before writing it to disk. SG:ACC-15
pub async fn request_data_export(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:export:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let pool = state.postgres().pool();
    let account = sqlx::query(
        "SELECT username::text AS username, display_name, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at, alert_email, age_band, backup_tier \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(pool)
    .await?
    .ok_or(ApiError::Unauthorized)?;
    sqlx::query("UPDATE accounts SET data_export_requested_at = to_timestamp($2::double precision) WHERE id = $1::uuid")
        .bind(&auth.account_id)
        .bind(now as f64)
        .execute(pool)
        .await?;
    let devices = sqlx::query(
        "SELECT id::text AS id, name, EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                COALESCE(EXTRACT(EPOCH FROM last_seen_at)::bigint, 0) AS last_seen_at, \
                revoked_at IS NOT NULL AS revoked \
         FROM devices WHERE account_id = $1::uuid ORDER BY created_at",
    )
    .bind(&auth.account_id)
    .fetch_all(pool)
    .await?;
    let blobs = sqlx::query(
        "SELECT id, size, EXTRACT(EPOCH FROM created_at)::bigint AS created_at \
         FROM backup_blobs WHERE account_id = $1::uuid ORDER BY created_at",
    )
    .bind(&auth.account_id)
    .fetch_all(pool)
    .await?;
    let report_count: i64 =
        sqlx::query_scalar("SELECT count(*)::bigint FROM reports WHERE reporter = $1::uuid")
            .bind(&auth.account_id)
            .fetch_one(pool)
            .await?;
    let device_rows: Vec<Value> = devices
        .iter()
        .map(|row| {
            Ok(json!({
                "id": row.try_get::<String, _>("id")?,
                "name": row.try_get::<String, _>("name")?,
                "created_at": row.try_get::<i64, _>("created_at")?,
                "last_seen_at": row.try_get::<i64, _>("last_seen_at")?,
                "revoked": row.try_get::<bool, _>("revoked")?,
            }))
        })
        .collect::<Result<Vec<_>, sqlx::Error>>()?;
    let blob_rows: Vec<Value> = blobs
        .iter()
        .map(|row| {
            Ok(json!({
                "id": row.try_get::<String, _>("id")?,
                "size": row.try_get::<i64, _>("size")?,
                "created_at": row.try_get::<i64, _>("created_at")?,
            }))
        })
        .collect::<Result<Vec<_>, sqlx::Error>>()?;
    let account_json = json!({
        "username": account.try_get::<String, _>("username")?,
        "display_name": account.try_get::<String, _>("display_name")?,
        "created_at": account.try_get::<i64, _>("created_at")?,
        "alert_email": account.try_get::<Option<String>, _>("alert_email")?,
        "age_band": account.try_get::<Option<String>, _>("age_band")?,
        "backup_tier": account.try_get::<String, _>("backup_tier")?,
    });
    Ok(Json(json!({
        "generated_at": now,
        "archive": {
            "v": 1,
            "account": account_json,
            "devices": device_rows,
            "backup_blobs": blob_rows,
            "report_count": report_count,
        },
        "summary": {
            "devices": device_rows.len(),
            "backup_blobs": blob_rows.len(),
            "reports": report_count,
        },
    })))
}

/// `GET /v1/accounts/inactivity`: timer settings and the gentle 30/7/1-day
/// reminder stage. SG:ACC-18
pub async fn get_inactivity(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    // New accounts start with a NULL last_seen_at; use created_at as the
    // baseline so this GET matches the purge and reminder queries.
    let row = sqlx::query(
        "SELECT inactivity_months, \
                COALESCE(EXTRACT(EPOCH FROM COALESCE(last_seen_at, created_at))::bigint, 0) AS last_seen_at, \
                CASE WHEN inactivity_months IS NULL THEN NULL ELSE \
                  EXTRACT(EPOCH FROM (COALESCE(last_seen_at, created_at) + make_interval(months => inactivity_months)))::bigint \
                END AS deadline_at \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let months: Option<i32> = row.try_get("inactivity_months")?;
    let last_seen_at: i64 = row.try_get("last_seen_at")?;
    let deadline_at: Option<i64> = row.try_get("deadline_at")?;
    let days_left = deadline_at.map(|deadline| (deadline.saturating_sub(now) / 86_400).max(0));
    let stage = reminder_stage(days_left);
    Ok(Json(json!({
        "months": months,
        "last_seen_at": last_seen_at,
        "deadline_at": deadline_at,
        "days_left": days_left,
        "reminder_stage": stage,
        "reminder_days": [30, 7, 1],
    })))
}

/// Maps days left before deletion to the 30/7/1-day reminder stage. SG:ACC-18
#[must_use]
pub fn reminder_stage(days_left: Option<i64>) -> i32 {
    match days_left {
        Some(days) if days <= 1 => 3,
        Some(days) if days <= 7 => 2,
        Some(days) if days <= 30 => 1,
        _ => 0,
    }
}

/// `PUT /v1/accounts/inactivity`: sets Off (null), 6, 12 or 24 months. SG:ACC-18
pub async fn set_inactivity(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<InactivityRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:inactivity:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        10,
        3_600,
    )
    .await?;
    if let Some(months) = request.months
        && !matches!(months, 6 | 12 | 24)
    {
        return Err(ApiError::BadRequest("invalid_inactivity_months"));
    }
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let updated = sqlx::query(
        "UPDATE accounts SET inactivity_months = $2, inactivity_reminder_stage = 0, \
         last_seen_at = to_timestamp($3::double precision) \
         WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .bind(request.months)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    if updated.rows_affected() != 1 {
        return Err(ApiError::Unauthorized);
    }
    Ok(Json(json!({ "months": request.months })))
}

/// `POST /v1/accounts/inactivity/checkin`: one-tap "I am still here" resets
/// the timer on any device. SG:ACC-18
pub async fn inactivity_checkin(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:inactivity_checkin:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        60,
        3_600,
    )
    .await?;
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let updated = sqlx::query(
        "UPDATE accounts SET last_seen_at = to_timestamp($2::double precision), \
         inactivity_reminder_stage = 0 WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    if updated.rows_affected() != 1 {
        return Err(ApiError::Unauthorized);
    }
    Ok(Json(json!({ "checked_in": true, "last_seen_at": now })))
}

/// Purges accounts whose deletion undo window has expired. SG:ACC-05
pub async fn purge_due_deletions(state: &GatewayState) -> Result<u64, ApiError> {
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let due: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM accounts \
         WHERE deleted_at IS NULL AND purge_after IS NOT NULL AND purge_after <= to_timestamp($1::double precision)",
    )
    .bind(now as f64)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut purged = 0_u64;
    for account_id in due {
        match purge_account_data(state, &account_id).await {
            Ok(()) => purged = purged.saturating_add(1),
            Err(error) => tracing::warn!(error = ?error, "due account deletion purge failed"),
        }
    }
    Ok(purged)
}

/// Queues one content-free alert push to every active device of an account.
/// Best effort: callers log and continue when this fails. SG:ALR-03 SG:ALR-07
pub async fn queue_device_alert(
    state: &GatewayState,
    account_id: &str,
    alert: &Value,
) -> Result<(), ApiError> {
    let devices: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM devices \
         WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL \
         ORDER BY created_at, id",
    )
    .bind(account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    if devices.is_empty() {
        return Ok(());
    }
    let bytes = serde_json::to_vec(alert).map_err(|_| ApiError::Internal)?;
    for device_id in &devices {
        state.redis().append(device_id, &bytes).await?;
    }
    crate::relay::schedule_wake_ups(state, devices);
    Ok(())
}

/// Purges accounts whose inactivity timer has expired. Accounts with a pending
/// manual deletion keep their own 7-day undo window. SG:ACC-18
pub async fn purge_inactive_accounts(state: &GatewayState) -> Result<u64, ApiError> {
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let due: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM accounts \
         WHERE deleted_at IS NULL AND inactivity_months IS NOT NULL \
           AND deletion_requested_at IS NULL \
           AND COALESCE(last_seen_at, created_at) + make_interval(months => inactivity_months) \
               <= to_timestamp($1::double precision)",
    )
    .bind(now as f64)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut purged = 0_u64;
    for account_id in due {
        match purge_account_data(state, &account_id).await {
            Ok(()) => purged = purged.saturating_add(1),
            Err(error) => tracing::warn!(error = ?error, "inactive account purge failed"),
        }
    }
    Ok(purged)
}

/// Sends the gentle 30/7/1-day reminder when a stage becomes due: push wake to
/// every device and a security email to the saved alert address. SG:ACC-18
pub async fn send_inactivity_reminders(state: &GatewayState) -> Result<u64, ApiError> {
    let now = i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX);
    let rows = sqlx::query(
        "SELECT id::text AS id, alert_email, inactivity_reminder_stage, \
                EXTRACT(EPOCH FROM (COALESCE(last_seen_at, created_at) + make_interval(months => inactivity_months)))::bigint AS deadline_at \
         FROM accounts \
         WHERE deleted_at IS NULL AND inactivity_months IS NOT NULL AND deletion_requested_at IS NULL",
    )
    .fetch_all(state.postgres().pool())
    .await?;
    let mut notified = 0_u64;
    for row in rows {
        let deadline_at: i64 = row.try_get("deadline_at")?;
        let previous: i32 = row.try_get("inactivity_reminder_stage")?;
        let days_left = (deadline_at.saturating_sub(now) / 86_400).max(0);
        let stage = reminder_stage(Some(days_left));
        if stage <= previous {
            continue;
        }
        let account_id: String = row.try_get("id")?;
        let alert_email: Option<String> = row.try_get("alert_email")?;
        let days_label = match stage {
            1 => "30 days",
            2 => "7 days",
            _ => "1 day",
        };
        if let Some(address) = alert_email
            && let Err(error) = state
                .otp_sender()
                .send_security_email(
                    &address,
                    "Sargoshi account will be deleted soon",
                    &format!(
                        "Your Sargoshi account has no activity. It will be deleted in {days_label} unless you open Sargoshi and tap I am still here."
                    ),
                )
                .await
        {
            tracing::warn!(error = ?error, "inactivity email failed");
        }
        let devices: Vec<(String, String, String)> = sqlx::query_as(
            "SELECT d.id::text, p.platform, p.token FROM devices d \
             JOIN push_tokens p ON p.device_id = d.id \
             WHERE d.account_id = $1::uuid AND d.revoked_at IS NULL",
        )
        .bind(&account_id)
        .fetch_all(state.postgres().pool())
        .await?;
        for (device_id, platform, token) in devices {
            if let Err(error) = state.push().send_wake(&device_id, &platform, &token).await {
                tracing::warn!(error = ?error, "inactivity push failed");
            }
        }
        sqlx::query("UPDATE accounts SET inactivity_reminder_stage = $2 WHERE id = $1::uuid")
            .bind(&account_id)
            .bind(stage)
            .execute(state.postgres().pool())
            .await?;
        notified = notified.saturating_add(1);
    }
    Ok(notified)
}

/// Runs one lifecycle sweep: manual due deletions, expired inactive accounts
/// and inactivity reminders. SG:ACC-05 SG:ACC-18
pub async fn run_account_lifecycle_sweep(state: &GatewayState) -> Result<(u64, u64), ApiError> {
    let purged = purge_due_deletions(state)
        .await?
        .saturating_add(purge_inactive_accounts(state).await?);
    let notified = send_inactivity_reminders(state).await?;
    Ok((purged, notified))
}

/// Spawns the periodic account lifecycle worker. SG:ACC-05 SG:ACC-18
pub fn spawn_account_lifecycle_worker(state: GatewayState) -> tokio::task::JoinHandle<()> {
    tokio::spawn(async move {
        loop {
            if let Err(error) = run_account_lifecycle_sweep(&state).await {
                tracing::warn!(error = ?error, "account lifecycle sweep failed");
            }
            // SG-ALLOW: lifecycle sweep interval, not an artificial delay.
            tokio::time::sleep(std::time::Duration::from_secs(ACCOUNT_LIFECYCLE_SWEEP_SECS)).await;
        }
    })
}
