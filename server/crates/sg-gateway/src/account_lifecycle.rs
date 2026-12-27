//! @summary Account lifecycle: 7-day delete undo, data export, inactive account manager with reminders and account security alerts (SG:ACC-05, SG:ACC-15, SG:ACC-18, SG:ALR-01, SG:ALR-03, SG:ALR-07).
use axum::Json;
use axum::extract::{Path, State};
use axum::http::StatusCode;
use axum::http::request::Parts;
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::Deserialize;
use serde_json::{Value, json};
use sqlx::Row;

use crate::GatewayState;
use crate::error::ApiError;
use crate::safety::backup_object_key;
use crate::security::{AuthConfig, authenticate, enforce_rate_limit, hex_encode, is_uuid};

/// Days between a delete request and the final purge. SG:ACC-05
pub const DELETION_UNDO_DAYS: i64 = 7;
/// Inactivity reminder thresholds in days before the purge. SG:ACC-18
pub const INACTIVITY_REMINDER_DAYS: [i32; 3] = [30, 7, 1];
/// Inactivity options: 0 means off. SG:STC-13
pub const INACTIVITY_MONTH_OPTIONS: [i32; 4] = [0, 6, 12, 24];
/// Cap for backup ciphertext bytes copied into one export response. SG:ACC-15
pub const MAX_EXPORT_CIPHERTEXT_BYTES: usize = 16 * 1024 * 1024;
/// Sweep interval for deletion purges and inactivity reminders.
pub const ACCOUNT_LIFECYCLE_INTERVAL_SECS: u64 = 60;

fn now_i64(state: &GatewayState) -> i64 {
    i64::try_from(state.clock().now_unix()).unwrap_or(i64::MAX)
}

/// Request body for `POST /v1/accounts/deletion`. SG:ACC-05
#[derive(Deserialize)]
pub struct DeleteRequest {
    /// Must be true; confirms the person saw the deletion wizard.
    #[serde(default)]
    pub confirm: bool,
}

/// Request body for `PUT /v1/accounts/inactive`. SG:ACC-18
#[derive(Deserialize)]
pub struct InactiveRequest {
    /// 0 (off), 6, 12 or 24 months.
    pub months: i32,
}

/// Picks the next inactivity reminder stage for the given days left. The stage
/// never decreases: 30, then 7, then 1 day before the purge. SG:ACC-18
#[must_use]
pub fn next_inactivity_stage(stage: i32, days_left: i64) -> Option<i32> {
    let days_left = i32::try_from(days_left).unwrap_or(i32::MAX);
    if days_left < 1 {
        return None;
    }
    // Most urgent threshold reached: 1, then 7, then 30 days.
    let threshold = [1_i32, 7, 30]
        .into_iter()
        .find(|candidate| days_left <= *candidate)?;
    if stage == 0 || threshold < stage {
        Some(threshold)
    } else {
        None
    }
}

/// Records activity from a token refresh so the inactivity timer restarts.
/// SG:ACC-18
pub(crate) async fn touch_account_activity(
    state: &GatewayState,
    account_id: &str,
) -> Result<(), ApiError> {
    let now = now_i64(state);
    sqlx::query(
        "UPDATE accounts SET last_active_at = to_timestamp($2::double precision), \
         inactivity_reminder_stage = 0 WHERE id = $1::uuid",
    )
    .bind(account_id)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    Ok(())
}

/// Summary of one inactivity sweep. SG:ACC-18
#[derive(Debug, Clone, PartialEq, Eq, Default)]
pub struct InactivityReport {
    /// Accounts that received a reminder in this sweep.
    pub reminded: usize,
    /// Reminder email deliveries.
    pub emails_sent: usize,
    /// Accounts purged because their timer expired.
    pub purged: usize,
}

/// Stores one account alert, appends a content-free event to each active device
/// queue and schedules a wake-up. SG:ALR-01 SG:ALR-03 SG:ALR-07 SG:ACC-18
pub async fn record_account_alert(
    state: &GatewayState,
    account_id: &str,
    alert_id: &str,
    payload: &Value,
    exclude_device: Option<&str>,
) -> Result<usize, ApiError> {
    let alert_row: String = sqlx::query_scalar(
        "INSERT INTO account_alerts (account_id, alert_id, payload, created_at) \
         VALUES ($1::uuid, $2, $3, to_timestamp($4::double precision)) RETURNING id::text",
    )
    .bind(account_id)
    .bind(alert_id)
    .bind(payload)
    .bind(now_i64(state) as f64)
    .fetch_one(state.postgres().pool())
    .await?;
    let devices: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM devices \
         WHERE account_id = $1::uuid AND approved_at IS NOT NULL AND revoked_at IS NULL \
         ORDER BY created_at, id",
    )
    .bind(account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let event = serde_json::to_vec(&json!({
        "type": "security_alert",
        "id": alert_row,
        "alert_id": alert_id,
        "payload": payload,
    }))
    .map_err(|_| ApiError::Internal)?;
    let mut alerted = Vec::new();
    for device_id in devices {
        if Some(device_id.as_str()) == exclude_device {
            continue;
        }
        state.redis().append(&device_id, &event).await?;
        alerted.push(device_id);
    }
    let count = alerted.len();
    crate::relay::schedule_wake_ups(state, alerted);
    Ok(count)
}

/// `GET /v1/accounts/alerts`: unacknowledged server alerts for this account.
/// SG:ALR-01 SG:ALR-03 SG:ALR-07 SG:ACC-18
pub async fn list_account_alerts(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let rows = sqlx::query(
        "SELECT id::text, alert_id, payload, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at \
         FROM account_alerts \
         WHERE account_id = $1::uuid AND acknowledged_at IS NULL \
         ORDER BY created_at DESC, id LIMIT 100",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut alerts = Vec::with_capacity(rows.len());
    for row in rows {
        let id: String = row.try_get("id")?;
        let alert_id: String = row.try_get("alert_id")?;
        let payload: Value = row.try_get("payload")?;
        let created_at: i64 = row.try_get("created_at")?;
        alerts.push(json!({
            "id": id,
            "alert_id": alert_id,
            "payload": payload,
            "created_at": created_at,
        }));
    }
    Ok(Json(json!({ "alerts": alerts })))
}

/// `POST /v1/accounts/alerts/{id}/ack`: marks one alert as delivered to the app.
/// SG:ALR-01 SG:ALR-03 SG:ALR-07 SG:ACC-18
pub async fn ack_account_alert(
    State(state): State<GatewayState>,
    parts: Parts,
    Path(id): Path<String>,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    if !is_uuid(&id) {
        return Err(ApiError::BadRequest("invalid_alert_id"));
    }
    let done = sqlx::query(
        "UPDATE account_alerts SET acknowledged_at = COALESCE(acknowledged_at, now()) \
         WHERE id = $1::uuid AND account_id = $2::uuid",
    )
    .bind(&id)
    .bind(&auth.account_id)
    .execute(state.postgres().pool())
    .await?;
    if done.rows_affected() == 0 {
        return Err(ApiError::NotFound);
    }
    Ok(StatusCode::NO_CONTENT)
}

/// Removes every row, queue item and object that belongs to one account.
/// SG:ACC-05 — used by immediate deletion, the undo-window purge and inactivity purge.
pub(crate) async fn purge_account_data(
    state: &GatewayState,
    account_id: &str,
) -> Result<(), ApiError> {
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
        return Err(ApiError::NotFound);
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

/// `POST /v1/accounts/deletion`: schedules full deletion after a 7-day undo
/// window. Repeating the request returns the same schedule. SG:ACC-05
pub async fn request_account_deletion(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<DeleteRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:delreq:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        5,
        3_600,
    )
    .await?;
    if !request.confirm {
        return Err(ApiError::BadRequest("confirmation_required"));
    }
    let now = now_i64(&state);
    let mut tx = state.postgres().pool().begin().await?;
    let row = sqlx::query(
        "SELECT EXTRACT(EPOCH FROM deletion_requested_at)::bigint AS requested_at, \
                EXTRACT(EPOCH FROM deletion_purge_at)::bigint AS purge_at \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL FOR UPDATE",
    )
    .bind(&auth.account_id)
    .fetch_optional(&mut *tx)
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let existing_requested: Option<i64> = row.try_get("requested_at")?;
    let existing_purge: Option<i64> = row.try_get("purge_at")?;
    let (requested_at, purge_at) = match (existing_requested, existing_purge) {
        (Some(requested), Some(purge)) => (requested, purge),
        _ => {
            let purge = now + DELETION_UNDO_DAYS * 86_400;
            sqlx::query(
                "UPDATE accounts SET deletion_requested_at = to_timestamp($2::double precision), \
                 deletion_purge_at = to_timestamp($3::double precision) WHERE id = $1::uuid",
            )
            .bind(&auth.account_id)
            .bind(now as f64)
            .bind(purge as f64)
            .execute(&mut *tx)
            .await?;
            (now, purge)
        }
    };
    tx.commit().await?;
    Ok(Json(json!({
        "scheduled": true,
        "requested_at": requested_at,
        "purge_at": purge_at,
        "undo_days": DELETION_UNDO_DAYS,
    })))
}

/// `DELETE /v1/accounts/deletion`: cancels a scheduled deletion. Idempotent.
/// SG:ACC-05
pub async fn cancel_account_deletion(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<StatusCode, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    sqlx::query(
        "UPDATE accounts SET deletion_requested_at = NULL, deletion_purge_at = NULL \
         WHERE id = $1::uuid",
    )
    .bind(&auth.account_id)
    .execute(state.postgres().pool())
    .await?;
    Ok(StatusCode::NO_CONTENT)
}

/// `GET /v1/accounts/deletion`: current scheduled deletion state. SG:ACC-05
pub async fn get_account_deletion(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let row = sqlx::query(
        "SELECT EXTRACT(EPOCH FROM deletion_requested_at)::bigint AS requested_at, \
                EXTRACT(EPOCH FROM deletion_purge_at)::bigint AS purge_at \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let requested_at: Option<i64> = row.try_get("requested_at")?;
    let purge_at: Option<i64> = row.try_get("purge_at")?;
    Ok(Json(json!({
        "scheduled": purge_at.is_some(),
        "requested_at": requested_at,
        "purge_at": purge_at,
        "undo_days": DELETION_UNDO_DAYS,
    })))
}

/// Purges accounts whose 7-day deletion window has ended. SG:ACC-05
pub async fn run_due_account_deletions(state: &GatewayState, now: i64) -> Result<usize, ApiError> {
    let due: Vec<String> = sqlx::query_scalar(
        "SELECT id::text FROM accounts \
         WHERE deleted_at IS NULL AND deletion_purge_at IS NOT NULL \
           AND deletion_purge_at <= to_timestamp($1::double precision) \
         ORDER BY deletion_purge_at LIMIT 100",
    )
    .bind(now as f64)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut purged = 0;
    for account_id in due {
        match purge_account_data(state, &account_id).await {
            Ok(()) => purged += 1,
            Err(ApiError::NotFound) => {}
            Err(error) => return Err(error),
        }
    }
    Ok(purged)
}

async fn inactive_status(state: &GatewayState, account_id: &str) -> Result<Value, ApiError> {
    let row = sqlx::query(
        "SELECT inactive_after_months, inactivity_reminder_stage, \
                EXTRACT(EPOCH FROM last_active_at)::bigint AS last_active_at \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(account_id)
    .fetch_optional(state.postgres().pool())
    .await?
    .ok_or(ApiError::Unauthorized)?;
    let months: i32 = row.try_get("inactive_after_months")?;
    let stage: i32 = row.try_get("inactivity_reminder_stage")?;
    let last_active_at: i64 = row.try_get("last_active_at")?;
    let next_deletion_at = if months > 0 {
        Some(last_active_at + i64::from(months) * 30 * 86_400)
    } else {
        None
    };
    Ok(json!({
        "months": months,
        "last_active_at": last_active_at,
        "next_deletion_at": next_deletion_at,
        "reminder_stage": stage,
        "reminder_days": INACTIVITY_REMINDER_DAYS,
    }))
}

/// `GET /v1/accounts/inactive`: current inactivity timer state. SG:ACC-18
pub async fn get_inactive_settings(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    Ok(Json(inactive_status(&state, &auth.account_id).await?))
}

/// `PUT /v1/accounts/inactive`: sets Off, 6, 12 or 24 months and restarts the
/// timer from now. SG:ACC-18 SG:STC-13
pub async fn set_inactive_settings(
    State(state): State<GatewayState>,
    parts: Parts,
    Json(request): Json<InactiveRequest>,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    enforce_rate_limit(
        &state,
        &format!(
            "rl:account:inactive:acct:{}",
            hex_encode(&AuthConfig::hash_token(&auth.account_id))
        ),
        20,
        3_600,
    )
    .await?;
    if !INACTIVITY_MONTH_OPTIONS.contains(&request.months) {
        return Err(ApiError::BadRequest("invalid_inactive_months"));
    }
    let now = now_i64(&state);
    sqlx::query(
        "UPDATE accounts SET inactive_after_months = $2, last_active_at = to_timestamp($3::double precision), \
         inactivity_reminder_stage = 0 WHERE id = $1::uuid",
    )
    .bind(&auth.account_id)
    .bind(request.months)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    Ok(Json(inactive_status(&state, &auth.account_id).await?))
}

/// `POST /v1/accounts/inactive/keep-alive`: one-tap "I am still here" resets
/// the timer and reminder stage. SG:ACC-18
pub async fn inactive_keep_alive(
    State(state): State<GatewayState>,
    parts: Parts,
) -> Result<Json<Value>, ApiError> {
    let auth = authenticate(&state, &parts).await?;
    let now = now_i64(&state);
    sqlx::query(
        "UPDATE accounts SET last_active_at = to_timestamp($2::double precision), \
         inactivity_reminder_stage = 0 WHERE id = $1::uuid",
    )
    .bind(&auth.account_id)
    .bind(now as f64)
    .execute(state.postgres().pool())
    .await?;
    Ok(Json(inactive_status(&state, &auth.account_id).await?))
}

async fn send_inactivity_email(state: &GatewayState, account_id: &str, days_left: i32) -> bool {
    let row: Option<(Option<String>, String)> = sqlx::query_as(
        "SELECT alert_email, username::text FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(account_id)
    .fetch_optional(state.postgres().pool())
    .await
    .ok()
    .flatten();
    let Some((Some(address), username)) = row else {
        return false;
    };
    let subject = "Sargoshi account inactivity reminder";
    let body = format!(
        "Your Sargoshi account {username} will be deleted in {days_left} day(s) because it has been inactive. \
         Open Sargoshi and tap \"I am still here\" to keep it."
    );
    match state
        .otp_sender()
        .send_security_email(&address, subject, &body)
        .await
    {
        Ok(()) => true,
        Err(error) => {
            tracing::warn!(error = ?error, "inactivity reminder email failed");
            false
        }
    }
}

/// Runs one inactivity sweep: purges expired accounts and sends the 30, 7 and
/// 1-day reminders to devices and verified email. SG:ACC-18
pub async fn run_inactivity_sweep(
    state: &GatewayState,
    now: i64,
) -> Result<InactivityReport, ApiError> {
    let rows = sqlx::query(
        "SELECT id::text, inactive_after_months, inactivity_reminder_stage, \
                EXTRACT(EPOCH FROM last_active_at)::bigint AS last_active_at \
         FROM accounts \
         WHERE deleted_at IS NULL AND deletion_purge_at IS NULL AND inactive_after_months > 0",
    )
    .fetch_all(state.postgres().pool())
    .await?;
    let mut report = InactivityReport::default();
    for row in rows {
        let account_id: String = row.try_get("id")?;
        let months: i32 = row.try_get("inactive_after_months")?;
        let stage: i32 = row.try_get("inactivity_reminder_stage")?;
        let last_active_at: i64 = row.try_get("last_active_at")?;
        let due = last_active_at + i64::from(months) * 30 * 86_400;
        if due <= now {
            match purge_account_data(state, &account_id).await {
                Ok(()) => report.purged += 1,
                Err(ApiError::NotFound) => {}
                Err(error) => return Err(error),
            }
            continue;
        }
        let days_left = (due - now + 86_399) / 86_400;
        let Some(next_stage) = next_inactivity_stage(stage, days_left) else {
            continue;
        };
        let payload = json!({ "days_left": next_stage });
        if let Err(error) =
            record_account_alert(state, &account_id, "inactivity_reminder", &payload, None).await
        {
            tracing::warn!(error = ?error, "inactivity device reminder failed");
            continue;
        }
        sqlx::query("UPDATE accounts SET inactivity_reminder_stage = $2 WHERE id = $1::uuid")
            .bind(&account_id)
            .bind(next_stage)
            .execute(state.postgres().pool())
            .await?;
        report.reminded += 1;
        if send_inactivity_email(state, &account_id, next_stage).await {
            report.emails_sent += 1;
        }
    }
    Ok(report)
}

/// Spawns the periodic purge and inactivity reminder task. SG:ACC-05 SG:ACC-18
pub fn spawn_account_lifecycle_job(state: GatewayState) -> tokio::task::JoinHandle<()> {
    tokio::spawn(async move {
        loop {
            let now = now_i64(&state);
            match run_due_account_deletions(&state, now).await {
                Ok(count) if count > 0 => {
                    tracing::info!(accounts = count, "scheduled account deletions purged");
                }
                Ok(_) => {}
                Err(error) => tracing::warn!(error = ?error, "account deletion sweep failed"),
            }
            match run_inactivity_sweep(&state, now).await {
                Ok(report) if report.reminded > 0 || report.purged > 0 => {
                    tracing::info!(
                        reminded = report.reminded,
                        emails = report.emails_sent,
                        purged = report.purged,
                        "inactive account sweep finished"
                    );
                }
                Ok(_) => {}
                Err(error) => tracing::warn!(error = ?error, "inactivity sweep failed"),
            }
            // SG-ALLOW: one-minute account lifecycle sweep interval, not an artificial delay.
            tokio::time::sleep(std::time::Duration::from_secs(
                ACCOUNT_LIFECYCLE_INTERVAL_SECS,
            ))
            .await;
        }
    })
}

/// `GET /v1/accounts/export`: returns all durable server data for the account
/// as JSON. The app encrypts the archive with the recovery key. SG:ACC-15
pub async fn export_account(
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
        6,
        3_600,
    )
    .await?;
    let now = now_i64(&state);
    let account = sqlx::query(
        "SELECT username::text AS username, display_name, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at, alert_email, age_band, \
                backup_tier, inactive_after_months, \
                EXTRACT(EPOCH FROM last_active_at)::bigint AS last_active_at \
         FROM accounts WHERE id = $1::uuid AND deleted_at IS NULL",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?
    .ok_or(ApiError::Unauthorized)?;

    let device_rows = sqlx::query(
        "SELECT id::text, name, platform, app_version, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM approved_at)::bigint AS approved_at, \
                EXTRACT(EPOCH FROM revoked_at)::bigint AS revoked_at, \
                location_class, last_ip_class \
         FROM devices WHERE account_id = $1::uuid ORDER BY created_at, id",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut devices = Vec::with_capacity(device_rows.len());
    for row in device_rows {
        let device_id: String = row.try_get("id")?;
        let key_row =
            sqlx::query("SELECT signing_pub, dh_pub FROM identity_keys WHERE device_id = $1::uuid")
                .bind(&device_id)
                .fetch_optional(state.postgres().pool())
                .await?;
        let (signing_pub, dh_pub) = match key_row {
            Some(keys) => {
                let signing: Vec<u8> = keys.try_get("signing_pub")?;
                let dh: Vec<u8> = keys.try_get("dh_pub")?;
                (Some(STANDARD.encode(signing)), Some(STANDARD.encode(dh)))
            }
            None => (None, None),
        };
        let opk_count: i64 = sqlx::query_scalar(
            "SELECT COUNT(*)::bigint FROM one_time_prekeys \
             WHERE device_id = $1::uuid AND consumed_at IS NULL",
        )
        .bind(&device_id)
        .fetch_one(state.postgres().pool())
        .await?;
        devices.push(json!({
            "id": device_id,
            "name": row.try_get::<String, _>("name")?,
            "platform": row.try_get::<String, _>("platform")?,
            "app_version": row.try_get::<String, _>("app_version")?,
            "created_at": row.try_get::<i64, _>("created_at")?,
            "approved_at": row.try_get::<Option<i64>, _>("approved_at")?,
            "revoked_at": row.try_get::<Option<i64>, _>("revoked_at")?,
            "location_class": row.try_get::<String, _>("location_class")?,
            "last_ip_class": row.try_get::<String, _>("last_ip_class")?,
            "signing_public_key": signing_pub,
            "dh_public_key": dh_pub,
            "one_time_prekeys_remaining": opk_count,
        }));
    }

    let blob_rows = sqlx::query(
        "SELECT id, size, EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM last_ref_at)::bigint AS last_ref_at \
         FROM backup_blobs WHERE account_id = $1::uuid ORDER BY id",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut backup_blobs = Vec::with_capacity(blob_rows.len());
    let mut exported_bytes = 0_usize;
    let mut truncated = false;
    for row in blob_rows {
        let blob_id: String = row.try_get("id")?;
        let size: i64 = row.try_get("size")?;
        let bytes = state
            .blobs()
            .get(&backup_object_key(&auth.account_id, &blob_id))
            .await?;
        let include = exported_bytes + bytes.len() <= MAX_EXPORT_CIPHERTEXT_BYTES;
        if include {
            exported_bytes += bytes.len();
        } else {
            truncated = true;
        }
        backup_blobs.push(json!({
            "id": blob_id,
            "size": size,
            "created_at": row.try_get::<i64, _>("created_at")?,
            "last_ref_at": row.try_get::<i64, _>("last_ref_at")?,
            "included": include,
            "ciphertext_base64": if include { Some(STANDARD.encode(bytes)) } else { None },
        }));
    }

    let contact_link = sqlx::query(
        "SELECT schedule, generation, \
                EXTRACT(EPOCH FROM rotated_at)::bigint AS rotated_at, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at, \
                EXTRACT(EPOCH FROM revoked_at)::bigint AS revoked_at \
         FROM contact_links WHERE account_id = $1::uuid",
    )
    .bind(&auth.account_id)
    .fetch_optional(state.postgres().pool())
    .await?
    .map(|row| {
        Ok::<Value, sqlx::Error>(json!({
            "schedule": row.try_get::<String, _>("schedule").unwrap_or_default(),
            "generation": row.try_get::<i64, _>("generation").unwrap_or_default(),
            "rotated_at": row.try_get::<Option<i64>, _>("rotated_at").unwrap_or_default(),
            "expires_at": row.try_get::<Option<i64>, _>("expires_at").unwrap_or_default(),
            "revoked_at": row.try_get::<Option<i64>, _>("revoked_at").unwrap_or_default(),
        }))
    })
    .transpose()?;

    let burner_rows = sqlx::query(
        "SELECT username::text AS username, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at, \
                EXTRACT(EPOCH FROM expires_at)::bigint AS expires_at, \
                EXTRACT(EPOCH FROM revoked_at)::bigint AS revoked_at \
         FROM burner_usernames WHERE account_id = $1::uuid ORDER BY created_at, id",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut burners = Vec::with_capacity(burner_rows.len());
    for row in burner_rows {
        burners.push(json!({
            "username": row.try_get::<String, _>("username")?,
            "created_at": row.try_get::<Option<i64>, _>("created_at")?,
            "expires_at": row.try_get::<Option<i64>, _>("expires_at")?,
            "revoked_at": row.try_get::<Option<i64>, _>("revoked_at")?,
        }));
    }

    let report_rows = sqlx::query(
        "SELECT r.id::text, a.username::text AS reported_username, r.reason, r.status, \
                EXTRACT(EPOCH FROM r.created_at)::bigint AS created_at \
         FROM reports r LEFT JOIN accounts a ON a.id = r.reported \
         WHERE r.reporter = $1::uuid ORDER BY r.created_at, r.id",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut reports = Vec::with_capacity(report_rows.len());
    for row in report_rows {
        reports.push(json!({
            "id": row.try_get::<String, _>("id")?,
            "reported_username": row.try_get::<Option<String>, _>("reported_username")?,
            "reason": row.try_get::<String, _>("reason")?,
            "status": row.try_get::<String, _>("status")?,
            "created_at": row.try_get::<Option<i64>, _>("created_at")?,
        }));
    }

    let appeal_rows = sqlx::query(
        "SELECT p.id::text, p.report_id::text, p.\"text\", p.status, \
                EXTRACT(EPOCH FROM p.created_at)::bigint AS created_at \
         FROM appeals p JOIN reports r ON r.id = p.report_id \
         WHERE r.reported = $1::uuid ORDER BY p.created_at, p.id",
    )
    .bind(&auth.account_id)
    .fetch_all(state.postgres().pool())
    .await?;
    let mut appeals = Vec::with_capacity(appeal_rows.len());
    for row in appeal_rows {
        appeals.push(json!({
            "id": row.try_get::<String, _>("id")?,
            "report_id": row.try_get::<String, _>("report_id")?,
            "text": row.try_get::<String, _>("text")?,
            "status": row.try_get::<String, _>("status")?,
            "created_at": row.try_get::<Option<i64>, _>("created_at")?,
        }));
    }

    Ok(Json(json!({
        "format": "sargoshi-server-export-v1",
        "exported_at": now,
        "account": {
            "id": auth.account_id,
            "username": account.try_get::<String, _>("username")?,
            "display_name": account.try_get::<String, _>("display_name")?,
            "created_at": account.try_get::<i64, _>("created_at")?,
            "alert_email": account.try_get::<Option<String>, _>("alert_email")?,
            "age_band": account.try_get::<Option<String>, _>("age_band")?,
            "backup_tier": account.try_get::<String, _>("backup_tier")?,
            "inactive_after_months": account.try_get::<i32, _>("inactive_after_months")?,
            "last_active_at": account.try_get::<i64, _>("last_active_at")?,
        },
        "devices": devices,
        "backup_blobs": backup_blobs,
        "backup_truncated": truncated,
        "contact_link": contact_link,
        "burner_usernames": burners,
        "reports_submitted": reports,
        "appeals": appeals,
    })))
}
