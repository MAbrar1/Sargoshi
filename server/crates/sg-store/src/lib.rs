//! @summary Store layer for the gateway: PostgreSQL migrations, Redis Streams queues, rate limits, token buckets and S3/MinIO blobs (SG:ENG-17, SG:ENG-18, SG:ENG-20, SG:ENG-21).
#![forbid(unsafe_code)]

pub mod blob;
pub mod config;
pub mod error;
pub mod postgres;
pub mod redis_queue;

pub use blob::{BlobMeta, BlobStore, MinioBlobStore};
pub use config::{S3Config, StoreConfig};
pub use error::StoreError;
pub use postgres::PgStore;
pub use redis_queue::{
    QueuedEnvelope, RateLimitHit, ReadBatch, RedisQueues, RedisStreamReader, TokenBucketHit,
};
