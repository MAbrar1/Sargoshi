//! @summary Environment-only hardening configuration: per-route body limits and token-bucket settings by IP, account and device (SG:ENG-21).
use std::fmt;

use sg_store::StoreError;

/// Default maximum request body size for the message relay route (2 MiB).
pub const DEFAULT_MAX_BODY_BYTES: usize = 2 * 1024 * 1024;
/// Upper bound accepted for `SG_MAX_BODY_BYTES`.
pub const MAX_CONFIGURED_BODY_BYTES: usize = 16 * 1024 * 1024;
/// Body limit for authentication and token endpoints.
pub const AUTH_ROUTE_BODY_LIMIT: usize = 8 * 1024;
/// Body limit for account registration and key upload endpoints.
pub const ACCOUNT_ROUTE_BODY_LIMIT: usize = 64 * 1024;
/// Body limit for small account setting endpoints.
pub const SMALL_ROUTE_BODY_LIMIT: usize = 1024;

/// Token-bucket shape: maximum burst capacity and refill rate in tokens per second.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct TokenBucketConfig {
    /// Maximum tokens held by an idle bucket.
    pub capacity: f64,
    /// Tokens added every second.
    pub refill_per_sec: f64,
}

impl TokenBucketConfig {
    /// Builds a token-bucket shape for tests or configuration.
    #[must_use]
    pub fn new(capacity: f64, refill_per_sec: f64) -> Self {
        Self {
            capacity,
            refill_per_sec,
        }
    }
}

/// Gateway hardening limits read only from environment variables.
///
/// Variables:
/// - `SG_MAX_BODY_BYTES` (default 2097152, range 256 to 16777216)
/// - `SG_RATE_IP_CAPACITY`, `SG_RATE_IP_REFILL_PER_SEC` (default 1000, 100)
/// - `SG_RATE_ACCOUNT_CAPACITY`, `SG_RATE_ACCOUNT_REFILL_PER_SEC` (default 600, 100)
/// - `SG_RATE_DEVICE_CAPACITY`, `SG_RATE_DEVICE_REFILL_PER_SEC` (default 600, 100)
#[derive(Debug, Clone, PartialEq)]
pub struct HardeningConfig {
    max_body_bytes: usize,
    ip: TokenBucketConfig,
    account: TokenBucketConfig,
    device: TokenBucketConfig,
}

impl Default for HardeningConfig {
    fn default() -> Self {
        Self {
            max_body_bytes: DEFAULT_MAX_BODY_BYTES,
            ip: TokenBucketConfig::new(1000.0, 100.0),
            account: TokenBucketConfig::new(600.0, 100.0),
            device: TokenBucketConfig::new(600.0, 100.0),
        }
    }
}

impl HardeningConfig {
    /// Reads all hardening limits from the process environment.
    pub fn from_env() -> Result<Self, StoreError> {
        let max_body = env_u64("SG_MAX_BODY_BYTES", DEFAULT_MAX_BODY_BYTES as u64)?;
        if !(256..=MAX_CONFIGURED_BODY_BYTES as u64).contains(&max_body) {
            return Err(StoreError::InvalidConfig("SG_MAX_BODY_BYTES"));
        }
        let max_body_bytes = usize::try_from(max_body)
            .map_err(|_| StoreError::InvalidConfig("SG_MAX_BODY_BYTES"))?;
        Ok(Self {
            max_body_bytes,
            ip: TokenBucketConfig::new(
                env_positive_f64("SG_RATE_IP_CAPACITY", 1000.0)?,
                env_positive_f64("SG_RATE_IP_REFILL_PER_SEC", 100.0)?,
            ),
            account: TokenBucketConfig::new(
                env_positive_f64("SG_RATE_ACCOUNT_CAPACITY", 600.0)?,
                env_positive_f64("SG_RATE_ACCOUNT_REFILL_PER_SEC", 100.0)?,
            ),
            device: TokenBucketConfig::new(
                env_positive_f64("SG_RATE_DEVICE_CAPACITY", 600.0)?,
                env_positive_f64("SG_RATE_DEVICE_REFILL_PER_SEC", 100.0)?,
            ),
        })
    }

    /// Replaces the maximum request body size (used by tests and configuration).
    #[must_use]
    pub fn with_max_body_bytes(mut self, max_body_bytes: usize) -> Self {
        self.max_body_bytes = max_body_bytes;
        self
    }

    /// Replaces the IP, account and device token-bucket shapes.
    #[must_use]
    pub fn with_buckets(
        mut self,
        ip: TokenBucketConfig,
        account: TokenBucketConfig,
        device: TokenBucketConfig,
    ) -> Self {
        self.ip = ip;
        self.account = account;
        self.device = device;
        self
    }

    /// Returns the configured global maximum request body size.
    #[must_use]
    pub fn max_body_bytes(&self) -> usize {
        self.max_body_bytes
    }

    /// Returns the IP token-bucket configuration.
    #[must_use]
    pub fn ip_bucket(&self) -> TokenBucketConfig {
        self.ip
    }

    /// Returns the account token-bucket configuration.
    #[must_use]
    pub fn account_bucket(&self) -> TokenBucketConfig {
        self.account
    }

    /// Returns the device token-bucket configuration.
    #[must_use]
    pub fn device_bucket(&self) -> TokenBucketConfig {
        self.device
    }

    /// Effective body limit for the authentication routes.
    #[must_use]
    pub fn auth_body_limit(&self) -> usize {
        AUTH_ROUTE_BODY_LIMIT.min(self.max_body_bytes)
    }

    /// Effective body limit for account registration and key upload routes.
    #[must_use]
    pub fn account_body_limit(&self) -> usize {
        ACCOUNT_ROUTE_BODY_LIMIT.min(self.max_body_bytes)
    }

    /// Effective body limit for small account setting routes.
    #[must_use]
    pub fn small_body_limit(&self) -> usize {
        SMALL_ROUTE_BODY_LIMIT.min(self.max_body_bytes)
    }

    /// Effective body limit for the message relay route.
    #[must_use]
    pub fn relay_body_limit(&self) -> usize {
        self.max_body_bytes
    }
}

impl fmt::Display for TokenBucketConfig {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(
            formatter,
            "capacity={} refill_per_sec={}",
            self.capacity, self.refill_per_sec
        )
    }
}

fn env_u64(name: &'static str, default: u64) -> Result<u64, StoreError> {
    match std::env::var(name) {
        Ok(value) if value.trim().is_empty() => Ok(default),
        Ok(value) => value
            .trim()
            .parse::<u64>()
            .map_err(|_| StoreError::InvalidConfig(name)),
        Err(std::env::VarError::NotPresent) => Ok(default),
        Err(_) => Err(StoreError::InvalidConfig(name)),
    }
}

fn env_positive_f64(name: &'static str, default: f64) -> Result<f64, StoreError> {
    match std::env::var(name) {
        Ok(value) if value.trim().is_empty() => Ok(default),
        Ok(value) => {
            let parsed = value
                .trim()
                .parse::<f64>()
                .map_err(|_| StoreError::InvalidConfig(name))?;
            if !parsed.is_finite() || parsed <= 0.0 || parsed > 1_000_000.0 {
                return Err(StoreError::InvalidConfig(name));
            }
            Ok(parsed)
        }
        Err(std::env::VarError::NotPresent) => Ok(default),
        Err(_) => Err(StoreError::InvalidConfig(name)),
    }
}
