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
                assert!(
                    !content.to_ascii_lowercase().contains("-- no-transaction"),
                    "migrations must run in a transaction so a failure rolls back: {name}"
                );
                assert!(
                    !content.to_ascii_lowercase().contains("drop table")
                        && !content.to_ascii_lowercase().contains("drop column"),
                    "forward-only migrations must not drop existing schema: {name}"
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
        for table in ["registration_tokens", "access_tokens", "rate_limit_events"] {
            let exists: bool = sqlx::query_scalar(
                "SELECT EXISTS (SELECT 1 FROM information_schema.tables \
                 WHERE table_schema = 'public' AND table_name = $1)",
            )
            .bind(table)
            .fetch_one(store.pool())
            .await?;
            assert!(exists, "expected migration table {table}");
        }
        for column in [
            "identifier_hmac",
            "lookup_handle_hash",
            "registration_lock_salt",
            "registration_lock_hash",
        ] {
            let exists: bool = sqlx::query_scalar(
                "SELECT EXISTS (SELECT 1 FROM information_schema.columns \
                 WHERE table_schema = 'public' AND table_name = 'accounts' AND column_name = $1)",
            )
            .bind(column)
            .fetch_one(store.pool())
            .await?;
            assert!(exists, "expected accounts column {column}");
        }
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
        assert_eq!(applied_before, 3, "three forward migration rows expected");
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

async fn failed_migration_rolls_back_case(admin_url: &str) -> Result<(), Box<dyn Error>> {
    let suffix = SystemTime::now().duration_since(UNIX_EPOCH)?.as_nanos();
    let scratch = format!("sargoshi_rollback_{}_{}", std::process::id(), suffix);
    let admin_pool = sqlx::postgres::PgPoolOptions::new()
        .max_connections(1)
        .connect(admin_url)
        .await?;
    let create = format!("CREATE DATABASE \"{scratch}\"");
    sqlx::query(sqlx::AssertSqlSafe(create))
        .execute(&admin_pool)
        .await?;
    let migrations_dir = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../migrations");
    let source_dir = std::env::temp_dir().join(format!(
        "sargoshi_mig_src_{}_{}",
        std::process::id(),
        suffix
    ));
    let outcome = async {
        std::fs::create_dir_all(&source_dir)?;
        for entry in std::fs::read_dir(&migrations_dir)? {
            let entry = entry?;
            let path = entry.path();
            if path.extension().and_then(|ext| ext.to_str()) == Some("sql") {
                let Some(name) = path.file_name() else {
                    continue;
                };
                std::fs::copy(&path, source_dir.join(name))?;
            }
        }
        std::fs::write(
            source_dir.join("9999_broken_rollback_probe.sql"),
            "-- @summary Deliberately failing migration for the rollback test.\nCREATE TABLE rollback_probe (id integer PRIMARY KEY);\nINSERT INTO rollback_probe (id) VALUES (1);\nSELECT * FROM table_that_does_not_exist;\n",
        )?;
        let Some(scratch_url) = replace_database(admin_url, &scratch) else {
            return Ok::<(), Box<dyn Error>>(());
        };
        let store = PgStore::connect(&scratch_url, 2).await?;
        let migrator = sqlx::migrate::Migrator::new(source_dir.as_path()).await?;
        let result = migrator.run(store.pool()).await;
        assert!(result.is_err(), "the broken migration must fail");
        let probe_exists: bool = sqlx::query_scalar(
            "SELECT to_regclass('public.rollback_probe') IS NOT NULL",
        )
        .fetch_one(store.pool())
        .await?;
        assert!(
            !probe_exists,
            "objects created by a failed migration must roll back"
        );
        let applied: i64 = sqlx::query_scalar("SELECT count(*)::bigint FROM _sqlx_migrations")
            .fetch_one(store.pool())
            .await?;
        assert_eq!(applied, 3, "the three good migrations must stay applied");
        let all_success: bool =
            sqlx::query_scalar("SELECT bool_and(success) FROM _sqlx_migrations")
                .fetch_one(store.pool())
                .await?;
        assert!(all_success, "recorded migrations must be successful");
        drop(store);
        Ok(())
    }
    .await;
    let drop = format!("DROP DATABASE IF EXISTS \"{scratch}\" WITH (FORCE)");
    let _ = sqlx::query(sqlx::AssertSqlSafe(drop))
        .execute(&admin_pool)
        .await;
    let _ = std::fs::remove_dir_all(&source_dir);
    outcome
}

#[tokio::test]
async fn failed_migration_rolls_back_without_partial_schema() {
    let Some(admin_url) = std::env::var("SG_TEST_DATABASE_URL")
        .ok()
        .filter(|value| !value.trim().is_empty())
    else {
        eprintln!("migration rollback test skipped: SG_TEST_DATABASE_URL is not set");
        return;
    };
    let result = failed_migration_rolls_back_case(&admin_url).await;
    assert!(result.is_ok(), "migration rollback case failed: {result:?}");
}
