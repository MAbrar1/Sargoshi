//! @summary Environment configuration for PostgreSQL, Redis and S3/MinIO with redacted Debug output (SG:ENG-17).
use std::fmt;

use crate::error::StoreError;

/// Object store settings for an S3-compatible service such as MinIO or its
/// maintained Silo fork.
#[derive(Clone)]
pub struct S3Config {
    endpoint: String,
    region: String,
    access_key: String,
    secret_key: String,
    bucket: String,
    allow_http: bool,
}

impl S3Config {
    /// Creates object store settings for local or production endpoints.
    #[must_use]
    pub fn new(
        endpoint: impl Into<String>,
        region: impl Into<String>,
        access_key: impl Into<String>,
        secret_key: impl Into<String>,
        bucket: impl Into<String>,
        allow_http: bool,
    ) -> Self {
        Self {
            endpoint: endpoint.into(),
            region: region.into(),
            access_key: access_key.into(),
            secret_key: secret_key.into(),
            bucket: bucket.into(),
            allow_http,
        }
    }

    /// Returns the S3 endpoint URL.
    #[must_use]
    pub fn endpoint(&self) -> &str {
        &self.endpoint
    }

    /// Returns the signing region.
    #[must_use]
    pub fn region(&self) -> &str {
        &self.region
    }

    /// Returns the access key identifier.
    #[must_use]
    pub fn access_key(&self) -> &str {
        &self.access_key
    }

    /// Returns the secret access key.
    #[must_use]
    pub fn secret_key(&self) -> &str {
        &self.secret_key
    }

    /// Returns the bucket name.
    #[must_use]
    pub fn bucket(&self) -> &str {
        &self.bucket
    }

    /// Returns whether plain HTTP endpoints are allowed (local compose only).
    #[must_use]
    pub fn allow_http(&self) -> bool {
        self.allow_http
    }
}

impl fmt::Debug for S3Config {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("S3Config")
            .field("endpoint", &self.endpoint)
            .field("region", &self.region)
            .field("access_key", &"<redacted>")
            .field("secret_key", &"<redacted>")
            .field("bucket", &self.bucket)
            .field("allow_http", &self.allow_http)
            .finish()
    }
}

/// Complete store configuration read once at gateway startup.
#[derive(Clone)]
pub struct StoreConfig {
    database_url: String,
    redis_url: String,
    s3: S3Config,
}

impl StoreConfig {
    /// Builds configuration from process environment variables.
    ///
    /// Required variables: `DATABASE_URL`, `REDIS_URL`, `S3_ENDPOINT`,
    /// `S3_ACCESS_KEY`, `S3_SECRET_KEY` and `S3_BUCKET`. Optional:
    /// `S3_REGION` (default `us-east-1`) and `S3_ALLOW_HTTP` (default false).
    pub fn from_env() -> Result<Self, StoreError> {
        let database_url = required_env("DATABASE_URL")?;
        let redis_url = required_env("REDIS_URL")?;
        let endpoint = required_env("S3_ENDPOINT")?;
        let region = match std::env::var("S3_REGION") {
            Ok(value) if !value.trim().is_empty() => value,
            _ => "us-east-1".to_owned(),
        };
        let access_key = required_env("S3_ACCESS_KEY")?;
        let secret_key = required_env("S3_SECRET_KEY")?;
        let bucket = required_env("S3_BUCKET")?;
        let allow_http = match std::env::var("S3_ALLOW_HTTP").ok().as_deref() {
            None => false,
            Some("1" | "true" | "TRUE" | "yes") => true,
            Some("0" | "false" | "FALSE" | "no") => false,
            Some(_) => return Err(StoreError::InvalidConfig("S3_ALLOW_HTTP")),
        };
        Ok(Self {
            database_url,
            redis_url,
            s3: S3Config::new(endpoint, region, access_key, secret_key, bucket, allow_http),
        })
    }

    /// Creates configuration from explicit values.
    #[must_use]
    pub fn new(
        database_url: impl Into<String>,
        redis_url: impl Into<String>,
        s3: S3Config,
    ) -> Self {
        Self {
            database_url: database_url.into(),
            redis_url: redis_url.into(),
            s3,
        }
    }

    /// Returns the PostgreSQL connection URL.
    #[must_use]
    pub fn database_url(&self) -> &str {
        &self.database_url
    }

    /// Returns the Redis connection URL.
    #[must_use]
    pub fn redis_url(&self) -> &str {
        &self.redis_url
    }

    /// Returns the object store settings.
    #[must_use]
    pub fn s3(&self) -> &S3Config {
        &self.s3
    }
}

impl fmt::Debug for StoreConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("StoreConfig")
            .field("database_url", &"<redacted>")
            .field("redis_url", &"<redacted>")
            .field("s3", &self.s3)
            .finish()
    }
}

fn required_env(name: &'static str) -> Result<String, StoreError> {
    match std::env::var(name) {
        Ok(value) if !value.trim().is_empty() => Ok(value),
        _ => Err(StoreError::MissingConfig(name)),
    }
}
