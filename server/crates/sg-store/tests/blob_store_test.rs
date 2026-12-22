//! @summary Integration tests for the MinIO/S3 blob store against real object storage (SG:ENG-17).
use std::error::Error;
use std::time::{SystemTime, UNIX_EPOCH};

use bytes::Bytes;
use sg_store::{BlobStore, MinioBlobStore, S3Config, StoreError};

async fn blob_case(config: &S3Config) -> Result<(), Box<dyn Error>> {
    let store = MinioBlobStore::new(config)?;
    store.health().await?;
    let suffix = SystemTime::now().duration_since(UNIX_EPOCH)?.as_nanos();
    let key = format!("tests/{}-{suffix}.bin", std::process::id());
    let payload = Bytes::from_static(b"opaque-ciphertext-bytes");
    store.put(&key, payload.clone()).await?;
    let meta = store.head(&key).await?;
    assert_eq!(meta.key, key);
    assert_eq!(meta.size, payload.len() as u64);
    let downloaded = store.get(&key).await?;
    assert_eq!(downloaded, payload);
    let partial = store.get_range(&key, 7, 17).await?;
    assert_eq!(partial.as_ref(), b"ciphertext");
    let listed = store.list_prefix("tests/").await?;
    assert!(listed.iter().any(|item| item.key == key));
    store.delete(&key).await?;
    let missing = store.get(&key).await;
    assert!(
        matches!(missing, Err(StoreError::NotFound)),
        "deleted key must be absent"
    );
    store.delete(&key).await?;
    Ok(())
}

#[tokio::test]
async fn object_store_put_head_get_list_delete_against_real_s3() {
    let endpoint = std::env::var("SG_TEST_S3_ENDPOINT").ok();
    let access_key = std::env::var("SG_TEST_S3_ACCESS_KEY").ok();
    let secret_key = std::env::var("SG_TEST_S3_SECRET_KEY").ok();
    let bucket = std::env::var("SG_TEST_S3_BUCKET").ok();
    let (Some(endpoint), Some(access_key), Some(secret_key), Some(bucket)) =
        (endpoint, access_key, secret_key, bucket)
    else {
        eprintln!("object store integration test skipped: SG_TEST_S3_* is not set");
        return;
    };
    let region = std::env::var("SG_TEST_S3_REGION").unwrap_or_else(|_| "us-east-1".to_owned());
    let config = S3Config::new(endpoint, region, access_key, secret_key, bucket, true);
    let result = blob_case(&config).await;
    assert!(result.is_ok(), "blob store case failed: {result:?}");
}
