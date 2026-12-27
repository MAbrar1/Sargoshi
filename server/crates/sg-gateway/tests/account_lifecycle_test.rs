//! @summary Account lifecycle integration tests: 7-day delete undo and purge, data export, inactive account reminders and security alerts (SG:ACC-05, SG:ACC-15, SG:ACC-18, SG:ALR-01, SG:ALR-03, SG:ALR-07).
mod common;

use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};

use axum::Router;
use axum::http::{Method, StatusCode};
use serde_json::{Value, json};
use sqlx::Row;

use sg_gateway::{GatewayClock, build_router, run_due_account_deletions, run_inactivity_sweep};

use common::{TestEnv, register_account, request, request_on, request_raw_on, unique_ip};

struct ManualClock {
    now: AtomicU64,
}

impl ManualClock {
    fn new(now: u64) -> Self {
        Self {
            now: AtomicU64::new(now),
        }
    }

    fn set(&self, now: u64) {
        self.now.store(now, Ordering::SeqCst);
    }
}

impl GatewayClock for ManualClock {
    fn now_unix(&self) -> u64 {
        self.now.load(Ordering::SeqCst)
    }
}

fn text_field(value: &Value, field: &str) -> Result<String, String> {
    value
        .get(field)
        .and_then(Value::as_str)
        .map(str::to_owned)
        .ok_or_else(|| format!("missing {field} in {value}"))
}

fn int_field(value: &Value, field: &str) -> Result<i64, String> {
    value
        .get(field)
        .and_then(Value::as_i64)
        .ok_or_else(|| format!("missing {field} in {value}"))
}

fn clocked(env: &TestEnv, clock: Arc<ManualClock>) -> (sg_gateway::GatewayState, Router) {
    let state = env.state.clone().with_clock(clock);
    let router = build_router(state.clone());
    (state, router)
}

#[tokio::test]
async fn deletion_schedules_undo_and_purge_removes_everything() {
    let Some(env) = common::test_env().await else {
        eprintln!("account lifecycle test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = deletion_case(&env).await;
    assert!(result.is_ok(), "deletion case failed: {result:?}");
}

async fn deletion_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "deluser").await?;
    let ip = unique_ip("acctdel");
    let now = 1_800_000_000_u64;
    let clock = Arc::new(ManualClock::new(now));
    let (state, router) = clocked(env, clock.clone());

    let blob_id = format!("deleteblob{}", account.account_id.replace('-', ""));
    let blob_id = &blob_id[..24];
    let (status, _, _) = request_raw_on(
        &router,
        Method::PUT,
        &format!("/v1/backup/blobs/{blob_id}"),
        Some(&account.access_token),
        ip,
        Some(b"ciphertext-for-deletion"),
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("backup blob put returned {status}"));
    }

    // Unconfirmed delete request is rejected.
    let (status, body) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        Some(json!({ "confirm": false })),
        None,
    )
    .await;
    if status != StatusCode::BAD_REQUEST {
        return Err(format!("unconfirmed delete returned {status}: {body}"));
    }

    let (status, scheduled) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        Some(json!({ "confirm": true })),
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("delete request returned {status}: {scheduled}"));
    }
    if int_field(&scheduled, "purge_at")? != now as i64 + 7 * 86_400 {
        return Err(format!("unexpected purge time: {scheduled}"));
    }

    // Repeating the request keeps the same schedule.
    let (_, repeat) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        Some(json!({ "confirm": true })),
        None,
    )
    .await;
    if int_field(&repeat, "purge_at")? != int_field(&scheduled, "purge_at")? {
        return Err("repeated delete request moved the purge time".to_owned());
    }

    // Undo within seven days cancels the schedule.
    let (status, _) = request_on(
        &router,
        Method::DELETE,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::NO_CONTENT {
        return Err(format!("cancel delete returned {status}"));
    }
    let (_, state_after_cancel) = request_on(
        &router,
        Method::GET,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if state_after_cancel.get("scheduled").and_then(Value::as_bool) != Some(false) {
        return Err(format!("delete not cancelled: {state_after_cancel}"));
    }

    // Schedule again and pass the seven-day window.
    let (status, _) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        Some(json!({ "confirm": true })),
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("second delete request returned {status}"));
    }
    let due = now + 7 * 86_400 + 1;
    clock.set(due);
    let purged = run_due_account_deletions(&state, due as i64)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if purged != 1 {
        return Err(format!("expected one purge, got {purged}"));
    }

    // Rows, equipment, blobs and tokens are gone.
    let accounts_left: i64 =
        sqlx::query_scalar("SELECT COUNT(*)::bigint FROM accounts WHERE id = $1::uuid")
            .bind(&account.account_id)
            .fetch_one(state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    if accounts_left != 0 {
        return Err("account row survived purge".to_owned());
    }
    let blobs_left: i64 =
        sqlx::query_scalar("SELECT COUNT(*)::bigint FROM backup_blobs WHERE account_id = $1::uuid")
            .bind(&account.account_id)
            .fetch_one(state.postgres().pool())
            .await
            .map_err(|error| error.to_string())?;
    if blobs_left != 0 {
        return Err("backup blob rows survived purge".to_owned());
    }
    let stored = state
        .blobs()
        .list_prefix(&format!("backup/{}/", account.account_id))
        .await
        .map_err(|error| error.to_string())?;
    if !stored.is_empty() {
        return Err("backup objects survived purge".to_owned());
    }
    let (status, _) = request_on(
        &router,
        Method::GET,
        "/v1/accounts/deletion",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::UNAUTHORIZED {
        return Err(format!("token still valid after purge: {status}"));
    }
    Ok(())
}

#[tokio::test]
async fn export_contains_account_devices_and_encrypted_backup_bytes() {
    let Some(env) = common::test_env().await else {
        eprintln!("account lifecycle test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = export_case(&env).await;
    assert!(result.is_ok(), "export case failed: {result:?}");
}

async fn export_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "expuser").await?;
    let ip = unique_ip("acctexp");
    let blob_id = format!("exportblob{}", account.account_id.replace('-', ""));
    let blob_id = &blob_id[..24];
    let payload = b"opaque-encrypted-backup-bytes";
    let (status, _, _) = request_raw_on(
        &env.router,
        Method::PUT,
        &format!("/v1/backup/blobs/{blob_id}"),
        Some(&account.access_token),
        ip,
        Some(payload),
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("backup put returned {status}"));
    }
    let (status, export) = request_on(
        &env.router,
        Method::GET,
        "/v1/accounts/export",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("export returned {status}: {export}"));
    }
    if text_field(&export, "format")? != "sargoshi-server-export-v1" {
        return Err("export format mismatch".to_owned());
    }
    let account_obj = export
        .get("account")
        .ok_or_else(|| "missing account in export".to_owned())?;
    if text_field(account_obj, "username")? != account.username {
        return Err("export username mismatch".to_owned());
    }
    if text_field(account_obj, "id")? != account.account_id {
        return Err("export account id mismatch".to_owned());
    }
    let devices = export
        .get("devices")
        .and_then(Value::as_array)
        .ok_or_else(|| "missing devices in export".to_owned())?;
    if devices.len() != 1 {
        return Err(format!("expected one device, got {}", devices.len()));
    }
    if text_field(&devices[0], "id")? != account.device_id {
        return Err("export device id mismatch".to_owned());
    }
    let blobs = export
        .get("backup_blobs")
        .and_then(Value::as_array)
        .ok_or_else(|| "missing backup_blobs in export".to_owned())?;
    let blob = blobs
        .iter()
        .find(|item| item.get("id").and_then(Value::as_str) == Some(blob_id))
        .ok_or_else(|| "export missing backup blob".to_owned())?;
    if text_field(blob, "ciphertext_base64")?
        != base64::Engine::encode(&base64::engine::general_purpose::STANDARD, payload)
    {
        return Err("export ciphertext bytes differ".to_owned());
    }
    if export.to_string().contains(&account.access_token) {
        return Err("export must never include bearer tokens".to_owned());
    }
    Ok(())
}

#[tokio::test]
async fn inactive_manager_reminds_at_30_7_1_days_and_purges() {
    let Some(env) = common::test_env().await else {
        eprintln!("account lifecycle test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = inactive_case(&env).await;
    assert!(result.is_ok(), "inactive case failed: {result:?}");
}

async fn inactive_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "idleuser").await?;
    let ip = unique_ip("acctidle");
    let now = 1_800_000_000_u64;
    let clock = Arc::new(ManualClock::new(now));
    let (state, router) = clocked(env, clock.clone());

    let (status, initial) = request_on(
        &router,
        Method::GET,
        "/v1/accounts/inactive",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("inactive GET returned {status}: {initial}"));
    }
    if int_field(&initial, "months")? != 12 {
        return Err(format!("default inactivity months must be 12: {initial}"));
    }

    let (status, off) = request_on(
        &router,
        Method::PUT,
        "/v1/accounts/inactive",
        Some(&account.access_token),
        ip,
        Some(json!({ "months": 0 })),
        None,
    )
    .await;
    if status != StatusCode::OK
        || off
            .get("next_deletion_at")
            .is_some_and(|value| !value.is_null())
    {
        return Err(format!("off must clear next deletion: {status} {off}"));
    }
    let (status, _) = request_on(
        &router,
        Method::PUT,
        "/v1/accounts/inactive",
        Some(&account.access_token),
        ip,
        Some(json!({ "months": 5 })),
        None,
    )
    .await;
    if status != StatusCode::BAD_REQUEST {
        return Err(format!("invalid months accepted: {status}"));
    }

    let (_, enabled) = request_on(
        &router,
        Method::PUT,
        "/v1/accounts/inactive",
        Some(&account.access_token),
        ip,
        Some(json!({ "months": 6 })),
        None,
    )
    .await;
    let due = now as i64 + 6 * 30 * 86_400;
    if int_field(&enabled, "next_deletion_at")? != due {
        return Err(format!("unexpected next deletion: {enabled}"));
    }

    // Keep-alive restarts the timer from the new activity time.
    let angry = now + 10 * 86_400;
    clock.set(angry);
    let (status, kept) = request_on(
        &router,
        Method::POST,
        "/v1/accounts/inactive/keep-alive",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::OK || int_field(&kept, "last_active_at")? != angry as i64 {
        return Err(format!("keep-alive failed: {status} {kept}"));
    }

    let due = int_field(&kept, "next_deletion_at")? as u64;

    // 30 days left -> first reminder, saved alert and email.
    clock.set(due - 30 * 86_400 + 1);
    let report = run_inactivity_sweep(&state, clock.now.load(Ordering::SeqCst) as i64)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if report.reminded != 1 || report.emails_sent != 1 {
        return Err(format!("30-day reminder failed: {report:?}"));
    }
    let alert_row = sqlx::query(
        "SELECT alert_id, payload, \
                EXTRACT(EPOCH FROM created_at)::bigint AS created_at \
         FROM account_alerts WHERE account_id = $1::uuid ORDER BY created_at DESC LIMIT 1",
    )
    .bind(&account.account_id)
    .fetch_one(state.postgres().pool())
    .await
    .map_err(|error| error.to_string())?;
    let alert_id: String = alert_row.try_get("alert_id").map_err(|e| e.to_string())?;
    let payload: Value = alert_row.try_get("payload").map_err(|e| e.to_string())?;
    if alert_id != "inactivity_reminder"
        || payload.get("days_left").and_then(Value::as_i64) != Some(30)
    {
        return Err(format!("unexpected reminder alert: {alert_id} {payload}"));
    }

    // 7 days left -> second reminder; the stage does not reset last activity.
    clock.set(due - 7 * 86_400 + 1);
    let report = run_inactivity_sweep(&state, clock.now.load(Ordering::SeqCst) as i64)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if report.reminded != 1 {
        return Err(format!("7-day reminder failed: {report:?}"));
    }
    clock.set(due - 86_400 + 1);
    let report = run_inactivity_sweep(&state, clock.now.load(Ordering::SeqCst) as i64)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if report.reminded != 1 {
        return Err(format!("1-day reminder failed: {report:?}"));
    }

    // Past the deadline the account and its data are purged.
    clock.set(due + 1);
    let report = run_inactivity_sweep(&state, clock.now.load(Ordering::SeqCst) as i64)
        .await
        .map_err(|error| format!("{error:?}"))?;
    if report.purged != 1 {
        return Err(format!("inactivity purge failed: {report:?}"));
    }
    let left: i64 = sqlx::query_scalar("SELECT COUNT(*)::bigint FROM accounts WHERE id = $1::uuid")
        .bind(&account.account_id)
        .fetch_one(state.postgres().pool())
        .await
        .map_err(|error| error.to_string())?;
    if left != 0 {
        return Err("inactive account survived purge".to_owned());
    }
    Ok(())
}

#[tokio::test]
async fn security_alerts_record_list_and_ack() {
    let Some(env) = common::test_env().await else {
        eprintln!("account lifecycle test skipped: SG_TEST_* and mailpit are not set");
        return;
    };
    let result = alerts_case(&env).await;
    assert!(result.is_ok(), "alerts case failed: {result:?}");
}

async fn alerts_case(env: &TestEnv) -> Result<(), String> {
    let account = register_account(env, "alrtuser").await?;
    let ip = unique_ip("acctalrt");

    // ALR-03: requesting a new sign-in code for an existing account.
    common::send_otp_and_read_code(env, &account.identifier).await?;
    // ALR-07: changing the registration lock.
    let (status, body) = request(
        env,
        Method::PUT,
        "/v1/accounts/registration-lock",
        Some(&account.access_token),
        ip,
        Some(json!({ "secret": "482915" })),
        None,
    )
    .await;
    if status != StatusCode::NO_CONTENT {
        return Err(format!("registration lock set returned {status}: {body}"));
    }

    let (status, listed) = request(
        env,
        Method::GET,
        "/v1/accounts/alerts",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::OK {
        return Err(format!("alert list returned {status}: {listed}"));
    }
    let alerts = listed
        .get("alerts")
        .and_then(Value::as_array)
        .ok_or_else(|| "missing alerts array".to_owned())?;
    let ids: Vec<String> = alerts
        .iter()
        .filter_map(|item| item.get("alert_id").and_then(Value::as_str))
        .map(str::to_owned)
        .collect();
    if !ids.iter().any(|id| id == "ALR-03") || !ids.iter().any(|id| id == "ALR-07") {
        return Err(format!("expected ALR-03 and ALR-07, got {ids:?}"));
    }
    let first_id = text_field(&alerts[0], "id")?;
    let (status, _) = request(
        env,
        Method::POST,
        &format!("/v1/accounts/alerts/{first_id}/ack"),
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    if status != StatusCode::NO_CONTENT {
        return Err(format!("alert ack returned {status}"));
    }
    let (_, after) = request(
        env,
        Method::GET,
        "/v1/accounts/alerts",
        Some(&account.access_token),
        ip,
        None,
        None,
    )
    .await;
    let after_list = after
        .get("alerts")
        .and_then(Value::as_array)
        .cloned()
        .unwrap_or_default();
    if after_list.len() != alerts.len() - 1 {
        return Err(format!("ack did not hide alert: {after}"));
    }
    Ok(())
}
