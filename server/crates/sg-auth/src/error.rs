//! @summary Auth error types with safe messages and no secret content in Debug output (SG:ENG-18).
use std::fmt;

use thiserror::Error;

/// Errors returned by the authentication service and its adapters.
///
/// Messages and `Debug` output never contain codes, tokens, identifiers,
/// passwords or connection strings.
#[derive(Error)]
#[non_exhaustive]
pub enum AuthError {
    /// A required environment variable is missing or empty.
    #[error("missing required environment variable {0}")]
    MissingConfig(&'static str),
    /// An environment variable has an invalid value.
    #[error("invalid configuration value for {0}")]
    InvalidConfig(&'static str),
    /// The identifier is not a valid email address or E.164 phone number.
    #[error("invalid identifier")]
    InvalidIdentifier,
    /// The device name is empty, too long or contains control characters.
    #[error("invalid device name")]
    InvalidDeviceName,
    /// The username is empty, too long or has an invalid character.
    #[error("invalid username")]
    InvalidUsername,
    /// The username is reserved for the service.
    #[error("reserved username")]
    UsernameReserved,
    /// The display name is empty, too long or contains control characters.
    #[error("invalid display name")]
    InvalidDisplayName,
    /// The supplied verification code does not match the active challenge.
    #[error("invalid verification code")]
    InvalidCode,
    /// The verification challenge has expired.
    #[error("verification code expired")]
    CodeExpired,
    /// The verification challenge was already used.
    #[error("verification code already used")]
    CodeReplay,
    /// The verification challenge reached its five-attempt limit.
    #[error("too many verification attempts")]
    TooManyAttempts,
    /// A rate limit was reached.
    #[error("rate limit exceeded")]
    RateLimited,
    /// The registration token is unknown, expired or already used.
    #[error("invalid registration token")]
    InvalidRegistrationToken,
    /// The username is already taken.
    #[error("username already taken")]
    UsernameTaken,
    /// The refresh token is unknown, expired or revoked.
    #[error("invalid refresh token")]
    InvalidRefreshToken,
    /// A rotated refresh token was presented again; the device is now revoked.
    #[error("refresh token reuse detected")]
    RefreshTokenReused,
    /// The device is revoked.
    #[error("device revoked")]
    DeviceRevoked,
    /// The operating system random source failed.
    #[error("randomness unavailable")]
    RandomnessUnavailable,
    /// The one-time code could not be delivered by the configured adapter.
    #[error("one-time code delivery failed")]
    DeliveryFailed,
    /// The verified identifier already belongs to an account.
    #[error("identifier already registered")]
    IdentifierTaken,
    /// The access token is unknown or malformed.
    #[error("invalid access token")]
    InvalidAccessToken,
    /// The username, lookup handle or key bundle was not found.
    #[error("not found")]
    KeyNotFound,
    /// The key bundle has invalid base64, lengths, ids or count.
    #[error("invalid key bundle")]
    InvalidKeyBundle,
    /// The authenticated device does not match the target device.
    #[error("device forbidden")]
    DeviceForbidden,
    /// The account has a registration lock; a PIN is required to continue.
    #[error("registration lock required")]
    RegistrationLockRequired,
    /// The registration lock PIN was rejected.
    #[error("invalid registration lock pin")]
    InvalidRegistrationLockPin,
    /// The registration lock PIN is not 6 to 12 ASCII digits.
    #[error("invalid registration lock pin shape")]
    InvalidRegistrationLockPinShape,
    /// The account has no registration lock to remove.
    #[error("registration lock not set")]
    RegistrationLockNotSet,
    /// A PostgreSQL operation failed.
    #[error("postgres operation failed")]
    Database(#[from] sqlx::Error),
}

impl fmt::Debug for AuthError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let name = match self {
            Self::MissingConfig(_) => "MissingConfig",
            Self::InvalidConfig(_) => "InvalidConfig",
            Self::InvalidIdentifier => "InvalidIdentifier",
            Self::InvalidDeviceName => "InvalidDeviceName",
            Self::InvalidUsername => "InvalidUsername",
            Self::UsernameReserved => "UsernameReserved",
            Self::InvalidDisplayName => "InvalidDisplayName",
            Self::InvalidCode => "InvalidCode",
            Self::CodeExpired => "CodeExpired",
            Self::CodeReplay => "CodeReplay",
            Self::TooManyAttempts => "TooManyAttempts",
            Self::RateLimited => "RateLimited",
            Self::InvalidRegistrationToken => "InvalidRegistrationToken",
            Self::UsernameTaken => "UsernameTaken",
            Self::InvalidRefreshToken => "InvalidRefreshToken",
            Self::RefreshTokenReused => "RefreshTokenReused",
            Self::DeviceRevoked => "DeviceRevoked",
            Self::RandomnessUnavailable => "RandomnessUnavailable",
            Self::DeliveryFailed => "DeliveryFailed",
            Self::IdentifierTaken => "IdentifierTaken",
            Self::InvalidAccessToken => "InvalidAccessToken",
            Self::KeyNotFound => "KeyNotFound",
            Self::InvalidKeyBundle => "InvalidKeyBundle",
            Self::DeviceForbidden => "DeviceForbidden",
            Self::RegistrationLockRequired => "RegistrationLockRequired",
            Self::InvalidRegistrationLockPin => "InvalidRegistrationLockPin",
            Self::InvalidRegistrationLockPinShape => "InvalidRegistrationLockPinShape",
            Self::RegistrationLockNotSet => "RegistrationLockNotSet",
            Self::Database(_) => "Database",
        };
        formatter.debug_tuple("AuthError").field(&name).finish()
    }
}
