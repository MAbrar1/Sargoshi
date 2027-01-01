//! @summary Migration tests: forward-only files and applying migrations to a fresh PostgreSQL database copy (SG:ENG-17).
use std::error::Error;
use std::path::Path;
use std::time::{SystemTime, UNIX_EPOCH};

use sg_store::PgStore;

#[test]
fn migrations_are_numbered_forward_only_sql_files() {
    let dir = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let entries = std::fs::read_dir(&dir);
    assert!(entries.is_ok(), "migrations directory must be readable");
    let Ok(entries) = entries else { return };
    let mut names = Vec::new();
    for entry in entries.flatten() {
        let path = entry.path();
        if path.extension().and_then(|ext| ext.to_str()) == Some("sql") {
            let Some(name) = path.file_name().and_then(|name| name.to_str()) else {
                continue;
            };
            names.push(name.to_owned());
            assert!(
                !name.contains(".down.") && !name.ends_with(".down.sql"),
                "forward-only migrations must not have down scripts: {name}"
            );
            assert!(
                name.chars().next().is_some_and(|ch| ch.is_ascii_digit()),
                "migration name must start with a version number: {name}"
            );
            let content = std::fs::read_to_string(&path);
            assert!(content.is_ok(), "migration must be readable: {name}");
            if let Ok(content) = content {
                assert!(
                    content.starts_with("-- @summary"),
                    "migration must start with @summary: {name}"
                );
            }
        } else {
            assert!(
                !path
                    .file_name()
                    .and_then(|name| name.to_str())
                    .is_some_and(|name| name.contains("down")),
                "unexpected non-sql migration file in {dir:?}"
            );
        }
    }
    names.sort();
    assert!(!names.is_empty(), "at least one migration must exist");
    assert_eq!(names[0], "0001_initial_schema.sql");
}

fn replace_database(url: &str, database: &str) -> Option<String> {
    let (base, query) = match url.split_once('?') {
        Some((base, query)) => (base, Some(query)),
        None => (url, None),
    };
    let index = base.rfind('/')?;
    let current = &base[index + 1..];
    if current.is_empty() {
        return None;
    }
    let prefix = &base[..=index];
    Some(match query {
        Some(query) => format!("{prefix}{database}?{query}"),
        None => format!("{prefix}{database}"),
    })
}

async fn migration_case(admin_url: &str) -> Result<(), Box<dyn Error>> {
    let suffix = SystemTime::now().duration_since(UNIX_EPOCH)?.as_nanos();
    let scratch = format!("sargoshi_mig_{}_{}", std::process::id(), suffix);
    let admin_pool = sqlx::postgres::PgPoolOptions::new()
        .max_connections(1)
        .connect(admin_url)
        .await?;
    let create = format!("CREATE DATABASE \"{scratch}\"");
    sqlx::query(sqlx::AssertSqlSafe(create))
        .execute(&admin_pool)
        .await?;
    let scratch_url = replace_database(admin_url, &scratch);
    assert!(
        scratch_url.is_some(),
        "test database URL must include a database name"
    );
    let Some(scratch_url) = scratch_url else {
        let drop = format!("DROP DATABASE IF EXISTS \"{scratch}\" WITH (FORCE)");
        let _ = sqlx::query(sqlx::AssertSqlSafe(drop))
            .execute(&admin_pool)
            .await;
        return Ok(());
    };
    let outcome = async {
        let store = PgStore::connect(&scratch_url, 2).await?;
        store.migrate().await?;
        let table_count: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM information_schema.tables WHERE table_schema = 'public'",
        )
        .fetch_one(store.pool())
        .await?;
        assert!(
            table_count >= 12,
            "expected gateway tables, got {table_count}"
        );
        let citext: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM pg_extension WHERE extname = 'citext'",
        )
        .fetch_one(store.pool())
        .await?;
        assert_eq!(citext, 1, "citext extension must be installed");
        let first =
            sqlx::query("INSERT INTO accounts (username, display_name) VALUES ('Alice', 'A')")
                .execute(store.pool())
                .await;
        assert!(first.is_ok(), "first account insert must succeed");
        let duplicate =
            sqlx::query("INSERT INTO accounts (username, display_name) VALUES ('alice', 'B')")
                .execute(store.pool())
                .await;
        assert!(
            duplicate.is_err(),
            "citext username must be case-insensitive unique"
        );
        let applied_before: i64 =
            sqlx::query_scalar("SELECT count(*)::bigint FROM _sqlx_migrations")
                .fetch_one(store.pool())
                .await?;
        assert_eq!(applied_before, 13, "thirteen migration rows expected");
        let media_chunks: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM information_schema.tables \
             WHERE table_schema = 'public' AND table_name = 'media_chunks'",
        )
        .fetch_one(store.pool())
        .await?;
        assert_eq!(media_chunks, 1, "media_chunks table must exist");
        let cleanup_queue: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM information_schema.tables \
             WHERE table_schema = 'public' AND table_name = 'media_delete_queue'",
        )
        .fetch_one(store.pool())
        .await?;
        assert_eq!(cleanup_queue, 1, "media_delete_queue table must exist");
        for table in [
            "device_link_requests",
            "passkey_credentials",
            "passkey_challenges",
            "contact_links",
            "burner_usernames",
            "device_wipes",
            "backup_blobs",
            "scheduled_envelopes",
            "checkins",
            "update_manifest_state",
            "reserved_usernames",
        ] {
            let exists: i64 = sqlx::query_scalar(
                "SELECT count(*)::bigint FROM information_schema.tables \
                 WHERE table_schema = 'public' AND table_name = $1",
            )
            .bind(table)
            .fetch_one(store.pool())
            .await?;
            assert_eq!(exists, 1, "{table} table must exist");
        }
        let approved_column: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM information_schema.columns \
             WHERE table_schema = 'public' AND table_name = 'devices' \
               AND column_name = 'approved_at'",
        )
        .fetch_one(store.pool())
        .await?;
        assert_eq!(approved_column, 1, "devices.approved_at must exist");
        for (table, column) in [
            ("accounts", "alert_email"),
            ("accounts", "age_band"),
            ("accounts", "age_band_set_at"),
            ("accounts", "backup_tier"),
            ("accounts", "username_changed_at"),
            ("accounts", "recovery_key_hash"),
            ("accounts", "deletion_requested_at"),
            ("accounts", "purge_after"),
            ("accounts", "inactivity_months"),
            ("accounts", "inactivity_reminder_stage"),
            ("accounts", "data_export_requested_at"),
            ("accounts", "last_seen_at"),
            ("devices", "platform"),
            ("devices", "app_version"),
            ("devices", "location_class"),
            ("devices", "last_ip_class"),
            ("passkey_credentials", "credential_id"),
            ("passkey_credentials", "passkey_json"),
            ("passkey_challenges", "state_json"),
            ("device_wipes", "command_signature"),
            ("registration_tokens", "alert_email"),
        ] {
            let exists: i64 = sqlx::query_scalar(
                "SELECT count(*)::bigint FROM information_schema.columns \
                 WHERE table_schema = 'public' AND table_name = $1 AND column_name = $2",
            )
            .bind(table)
            .bind(column)
            .fetch_one(store.pool())
            .await?;
            assert_eq!(exists, 1, "{table}.{column} must exist");
        }
        let expected_size = sqlx::query(
            "INSERT INTO media_blobs (id, owner_account, size, sha256) \
             SELECT 'probe', id, 0, decode(repeat('00', 32), 'hex') FROM accounts LIMIT 1",
        )
        .execute(store.pool())
        .await;
        assert!(expected_size.is_ok(), "media blob insert must succeed");
        let too_large = sqlx::query(
            "INSERT INTO media_blobs (id, owner_account, size, sha256) \
             SELECT 'too-large', id, 2147483649, decode(repeat('00', 32), 'hex') FROM accounts LIMIT 1",
        )
        .execute(store.pool())
        .await;
        assert!(too_large.is_err(), "media blob 2 GB cap must reject larger size");
        // A media row removed by an account cascade must leave a cleanup queue row.
        sqlx::query(
            "DELETE FROM media_blobs WHERE id = 'probe' AND owner_account = \
             (SELECT id FROM accounts WHERE username = 'Alice')",
        )
        .execute(store.pool())
        .await?;
        let queued: i64 = sqlx::query_scalar(
            "SELECT count(*)::bigint FROM media_delete_queue WHERE media_id = 'probe'",
        )
        .fetch_one(store.pool())
        .await?;
        assert_eq!(queued, 1, "media delete trigger must queue removed blobs");
        store.migrate().await?;
        let applied_after: i64 =
            sqlx::query_scalar("SELECT count(*)::bigint FROM _sqlx_migrations")
                .fetch_one(store.pool())
                .await?;
        assert_eq!(applied_after, applied_before, "rerun must be a no-op");
        let success: bool = sqlx::query_scalar("SELECT success FROM _sqlx_migrations LIMIT 1")
            .fetch_one(store.pool())
            .await?;
        assert!(success, "migration must be recorded as successful");
        drop(store);
        Ok(())
    }
    .await;
    let drop = format!("DROP DATABASE IF EXISTS \"{scratch}\" WITH (FORCE)");
    let _ = sqlx::query(sqlx::AssertSqlSafe(drop))
        .execute(&admin_pool)
        .await;
    outcome
}

#[tokio::test]
async fn migrations_apply_to_a_fresh_database_copy_and_rerun_is_a_noop() {
    let Some(admin_url) = std::env::var("SG_TEST_DATABASE_URL")
        .ok()
        .filter(|value| !value.trim().is_empty())
    else {
        eprintln!("migrations integration test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    };
    let result = migration_case(&admin_url).await;
    assert!(result.is_ok(), "migration case failed: {result:?}");
}
