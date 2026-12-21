//! @summary Integration tests for Redis Streams per-device queues against real Redis (SG:ENG-17).
use std::error::Error;
use std::time::{SystemTime, UNIX_EPOCH};

use sg_store::{RedisQueues, StoreError};

async fn queue_case(redis_url: &str) -> Result<(), Box<dyn Error>> {
    let queues = RedisQueues::connect(redis_url).await?;
    queues.ping().await?;
    let suffix = SystemTime::now().duration_since(UNIX_EPOCH)?.as_nanos();
    let device_id = format!("test-{}-{suffix}", std::process::id());
    let invalid = queues.append("bad:device", b"x").await;
    assert!(matches!(invalid, Err(StoreError::InvalidDeviceId)));
    let first_id = queues.append(&device_id, b"first-ciphertext").await?;
    let second_id = queues.append(&device_id, b"second-ciphertext").await?;
    assert!(!first_id.is_empty() && first_id != second_id);
    let pending = queues.pending(&device_id).await?;
    assert_eq!(pending.len(), 2);
    assert_eq!(pending[0].entry_id, first_id);
    assert_eq!(pending[0].envelope, b"first-ciphertext");
    assert_eq!(pending[1].entry_id, second_id);
    assert_eq!(pending[1].envelope, b"second-ciphertext");
    let replayed = queues.read_new(&device_id, "0-0", 10).await?;
    assert_eq!(replayed.len(), 2);
    assert_eq!(replayed[0].entry_id, first_id);
    assert!(queues.ack(&device_id, &first_id).await?);
    assert!(!queues.ack(&device_id, &first_id).await?);
    let remaining = queues.pending(&device_id).await?;
    assert_eq!(remaining.len(), 1);
    assert_eq!(remaining[0].entry_id, second_id);
    assert!(queues.ack(&device_id, &second_id).await?);
    assert!(queues.pending(&device_id).await?.is_empty());
    Ok(())
}

#[tokio::test]
async fn redis_stream_append_pending_read_ack_against_real_redis() {
    let Some(redis_url) = std::env::var("SG_TEST_REDIS_URL")
        .ok()
        .filter(|value| !value.trim().is_empty())
    else {
        eprintln!("redis integration test skipped: SG_TEST_REDIS_URL is not set");
        return;
    };
    let result = queue_case(&redis_url).await;
    assert!(result.is_ok(), "redis queue case failed: {result:?}");
}
