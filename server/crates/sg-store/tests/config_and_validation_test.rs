//! @summary Unit tests for store configuration redaction and object key validation (SG:ENG-17).
use bytes::Bytes;
use sg_store::{BlobStore, MinioBlobStore, S3Config, StoreConfig, StoreError};

#[test]
fn debug_output_redacts_connection_and_s3_secrets() {
    let s3 = S3Config::new(
        "http://127.0.0.1:9000",
        "us-east-1",
        "access-key-id-secret",
        "s3-secret-key-value",
        "sargoshi-test",
        true,
    );
    let config = StoreConfig::new(
        "postgres://sargoshi:database-password@127.0.0.1:5432/sargoshi",
        "redis://:redis-password@127.0.0.1:6379",
        s3.clone(),
    );
    let rendered = format!("{config:?}");
    assert!(
        rendered.contains("redacted"),
        "debug output must mark secrets"
    );
    assert!(rendered.contains("sargoshi-test"));
    for secret in [
        "database-password",
        "redis-password",
        "access-key-id-secret",
        "s3-secret-key-value",
    ] {
        assert!(!rendered.contains(secret), "debug output leaked {secret}");
    }
    let store = MinioBlobStore::new(&s3);
    assert!(store.is_ok());
    if let Ok(store) = store {
        let debug = format!("{store:?}");
        assert!(!debug.contains("access-key-id-secret"));
        assert!(!debug.contains("s3-secret-key-value"));
        assert!(debug.contains("sargoshi-test"));
    }
}

#[tokio::test]
async fn object_keys_reject_escape_empty_and_control_paths() {
    let s3 = S3Config::new(
        "http://127.0.0.1:9000",
        "us-east-1",
        "access",
        "secret",
        "sargoshi-test",
        true,
    );
    let store = MinioBlobStore::new(&s3);
    assert!(store.is_ok());
    if let Ok(store) = store {
        for key in [
            "",
            "/leading",
            "a//b",
            "../escape",
            "a/../b",
            "./a",
            "bad\0key",
        ] {
            let put = store.put(key, Bytes::new()).await;
            assert!(matches!(put, Err(StoreError::InvalidKey)), "key {key:?}");
            let get = store.get(key).await;
            assert!(matches!(get, Err(StoreError::InvalidKey)), "key {key:?}");
            let head = store.head(key).await;
            assert!(matches!(head, Err(StoreError::InvalidKey)), "key {key:?}");
            let delete = store.delete(key).await;
            assert!(matches!(delete, Err(StoreError::InvalidKey)), "key {key:?}");
        }
        let listed = store.list_prefix("/leading").await;
        assert!(matches!(listed, Err(StoreError::InvalidKey)));
    }
}
