//! @summary Sargoshi protocol version, version validation and stable numeric error codes (SG:ENG-09).
#![forbid(unsafe_code)]

/// Current Sargoshi wire protocol version.
pub const PROTOCOL_VERSION: u8 = 1;

/// Stable error codes exposed to the FFI boundary and the Dart error mapper.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[non_exhaustive]
pub enum SgError {
    /// The peer sent a protocol version this build does not support.
    UnsupportedVersion,
    /// A key or key share has the wrong length.
    InvalidKeyLength,
    /// A nonce has the wrong length.
    InvalidNonceLength,
    /// An authentication tag has the wrong length.
    InvalidTagLength,
    /// Authenticated decryption failed.
    DecryptionFailed,
}

impl SgError {
    /// Returns the stable numeric code for this error.
    #[must_use]
    pub const fn code(self) -> u32 {
        match self {
            Self::UnsupportedVersion => 1,
            Self::InvalidKeyLength => 2,
            Self::InvalidNonceLength => 3,
            Self::InvalidTagLength => 4,
            Self::DecryptionFailed => 5,
        }
    }
}

/// Checks that a received protocol version is supported.
///
/// # Errors
/// Returns [`SgError::UnsupportedVersion`] when `version` is not [`PROTOCOL_VERSION`].
pub const fn validate_version(version: u8) -> Result<(), SgError> {
    if version == PROTOCOL_VERSION {
        Ok(())
    } else {
        Err(SgError::UnsupportedVersion)
    }
}
