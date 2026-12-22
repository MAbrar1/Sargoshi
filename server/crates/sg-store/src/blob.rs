//! @summary S3-compatible object store trait and MinIO/Silo implementation for encrypted blobs with byte-range reads (SG:ENG-17, SG:ENG-22).
use std::fmt;
use std::pin::Pin;

use bytes::Bytes;
use futures_util::StreamExt;
use futures_util::future::BoxFuture;
use object_store::aws::AmazonS3Builder;
use object_store::path::Path as ObjectPath;
use object_store::{ObjectStore, ObjectStoreExt};

use crate::config::S3Config;
use crate::error::StoreError;

/// Object metadata returned by [`BlobStore::head`] and [`BlobStore::list_prefix`].
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct BlobMeta {
    /// Object key inside the bucket.
    pub key: String,
    /// Object size in bytes.
    pub size: u64,
}

/// Minimal object store interface used by media and backup services.
///
/// Keys are opaque paths; values are ciphertext bytes only.
pub trait BlobStore: Send + Sync {
    /// Stores bytes under a key, replacing any existing object.
    fn put<'a>(
        &'a self,
        key: &'a str,
        bytes: Bytes,
    ) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>>;

    /// Reads an object's full bytes.
    fn get<'a>(
        &'a self,
        key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<Bytes, StoreError>> + Send + 'a>>;

    /// Reads a byte range `[start, end)` of an object without downloading the rest.
    fn get_range<'a>(
        &'a self,
        key: &'a str,
        start: u64,
        end: u64,
    ) -> Pin<Box<dyn Future<Output = Result<Bytes, StoreError>> + Send + 'a>>;

    /// Reads object metadata without downloading the body.
    fn head<'a>(
        &'a self,
        key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<BlobMeta, StoreError>> + Send + 'a>>;

    /// Deletes an object; deleting a missing key succeeds.
    fn delete<'a>(
        &'a self,
        key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>>;

    /// Lists keys and sizes under a prefix in lexicographic order.
    fn list_prefix<'a>(
        &'a self,
        prefix: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<Vec<BlobMeta>, StoreError>> + Send + 'a>>;

    /// Checks that the bucket is reachable.
    fn health<'a>(&'a self) -> BoxFuture<'a, Result<(), StoreError>>;
}

/// MinIO/S3-compatible blob store backed by `object_store`.
pub struct MinioBlobStore {
    store: object_store::aws::AmazonS3,
    bucket: String,
}

impl MinioBlobStore {
    /// Builds a path-style S3 client from explicit settings.
    pub fn new(config: &S3Config) -> Result<Self, StoreError> {
        let store = AmazonS3Builder::new()
            .with_bucket_name(config.bucket())
            .with_region(config.region())
            .with_endpoint(config.endpoint())
            .with_access_key_id(config.access_key())
            .with_secret_access_key(config.secret_key())
            .with_allow_http(config.allow_http())
            .with_virtual_hosted_style_request(false)
            .build()?;
        Ok(Self {
            store,
            bucket: config.bucket().to_owned(),
        })
    }

    fn parse_key(key: &str) -> Result<ObjectPath, StoreError> {
        if key.is_empty()
            || key.starts_with('/')
            || key.contains("//")
            || key.bytes().any(|byte| byte == 0)
            || key.split('/').any(|part| part == "." || part == "..")
        {
            return Err(StoreError::InvalidKey);
        }
        ObjectPath::parse(key).map_err(|_| StoreError::InvalidKey)
    }
}

impl BlobStore for MinioBlobStore {
    fn put<'a>(
        &'a self,
        key: &'a str,
        bytes: Bytes,
    ) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>> {
        Box::pin(async move {
            let path = Self::parse_key(key)?;
            self.store
                .put(&path, bytes.into())
                .await
                .map_err(map_object_error)?;
            Ok(())
        })
    }

    fn get<'a>(
        &'a self,
        key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<Bytes, StoreError>> + Send + 'a>> {
        Box::pin(async move {
            let path = Self::parse_key(key)?;
            let result = self.store.get(&path).await.map_err(map_object_error)?;
            result.bytes().await.map_err(map_object_error)
        })
    }

    fn get_range<'a>(
        &'a self,
        key: &'a str,
        start: u64,
        end: u64,
    ) -> Pin<Box<dyn Future<Output = Result<Bytes, StoreError>> + Send + 'a>> {
        Box::pin(async move {
            if start >= end {
                return Err(StoreError::InvalidData("invalid byte range"));
            }
            let path = Self::parse_key(key)?;
            self.store
                .get_range(&path, start..end)
                .await
                .map_err(map_object_error)
        })
    }

    fn head<'a>(
        &'a self,
        key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<BlobMeta, StoreError>> + Send + 'a>> {
        Box::pin(async move {
            let path = Self::parse_key(key)?;
            let meta = self.store.head(&path).await.map_err(map_object_error)?;
            Ok(BlobMeta {
                key: key.to_owned(),
                size: meta.size,
            })
        })
    }

    fn delete<'a>(
        &'a self,
        key: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<(), StoreError>> + Send + 'a>> {
        Box::pin(async move {
            let path = Self::parse_key(key)?;
            match self.store.delete(&path).await {
                Ok(()) | Err(object_store::Error::NotFound { .. }) => Ok(()),
                Err(error) => Err(map_object_error(error)),
            }
        })
    }

    fn list_prefix<'a>(
        &'a self,
        prefix: &'a str,
    ) -> Pin<Box<dyn Future<Output = Result<Vec<BlobMeta>, StoreError>> + Send + 'a>> {
        Box::pin(async move {
            if prefix.starts_with('/') || prefix.bytes().any(|byte| byte == 0) {
                return Err(StoreError::InvalidKey);
            }
            let path = if prefix.is_empty() {
                ObjectPath::default()
            } else {
                ObjectPath::parse(prefix).map_err(|_| StoreError::InvalidKey)?
            };
            let mut stream = self.store.list(Some(&path));
            let mut output = Vec::new();
            while let Some(item) = stream.next().await {
                let meta = item.map_err(map_object_error)?;
                output.push(BlobMeta {
                    key: meta.location.as_ref().to_owned(),
                    size: meta.size,
                });
            }
            output.sort_by(|left, right| left.key.cmp(&right.key));
            Ok(output)
        })
    }

    fn health<'a>(&'a self) -> BoxFuture<'a, Result<(), StoreError>> {
        Box::pin(async move {
            self.store
                .list_with_delimiter(None)
                .await
                .map_err(map_object_error)?;
            Ok(())
        })
    }
}

impl fmt::Debug for MinioBlobStore {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("MinioBlobStore")
            .field("bucket", &self.bucket)
            .finish_non_exhaustive()
    }
}

fn map_object_error(error: object_store::Error) -> StoreError {
    match error {
        object_store::Error::NotFound { .. } => StoreError::NotFound,
        other => StoreError::ObjectStore(other),
    }
}
