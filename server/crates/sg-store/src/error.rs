//! @summary Store error types with generic messages and redacted Debug output (SG:ENG-17).
use std::fmt;

use thiserror::Error;

/// Errors returned by the gateway store layer.
///
/// Messages and `Debug` output never contain connection strings, credentials
/// or object contents. Backend errors stay available through their source for
/// callers that need to inspect them without logging.
#[derive(Error)]
#[non_exhaustive]
pub enum StoreError {
    /// A required environment variable is missing or empty.
    #[error("missing required environment variable {0}")]
    MissingConfig(&'static str),
    /// An environment variable has an invalid value.
    #[error("invalid configuration value for {0}")]
    InvalidConfig(&'static str),
    /// PostgreSQL returned an error.
    #[error("postgres operation failed")]
    Database(#[from] sqlx::Error),
    /// Embedded migrations failed to apply.
    #[error("migration failed")]
    Migration(#[from] sqlx::migrate::MigrateError),
    /// Redis returned an error.
    #[error("redis operation failed")]
    Redis(#[from] redis::RedisError),
    /// The object store returned an error.
    #[error("object store operation failed")]
    ObjectStore(#[from] object_store::Error),
    /// An object key is empty or outside the allowed key shape.
    #[error("invalid object key")]
    InvalidKey,
    /// A device identifier is empty or contains forbidden characters.
    #[error("invalid device identifier")]
    InvalidDeviceId,
    /// The requested object does not exist.
    #[error("object not found")]
    NotFound,
    /// Backend returned an unexpected result.
    #[error("unexpected backend result: {0}")]
    InvalidData(&'static str),
}

impl fmt::Debug for StoreError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let name = match self {
            Self::MissingConfig(_) => "MissingConfig",
            Self::InvalidConfig(_) => "InvalidConfig",
            Self::Database(_) => "Database",
            Self::Migration(_) => "Migration",
            Self::Redis(_) => "Redis",
            Self::ObjectStore(_) => "ObjectStore",
            Self::InvalidKey => "InvalidKey",
            Self::InvalidDeviceId => "InvalidDeviceId",
            Self::NotFound => "NotFound",
            Self::InvalidData(_) => "InvalidData",
        };
        formatter.debug_tuple("StoreError").field(&name).finish()
    }
}
