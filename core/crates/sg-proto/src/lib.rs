//! @summary Sargoshi protocol version, bundle wire format and stable numeric error codes (SG:ENG-09, SG:ENG-10, SG:ENG-11).
#![forbid(unsafe_code)]

pub mod bundle;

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
    /// A requested output length is outside the allowed range.
    InvalidOutputLength,
    /// A salt is shorter than the allowed minimum.
    InvalidSaltLength,
    /// A key exchange produced an all-zero shared secret (low-order point).
    WeakPublicKey,
    /// A signature is invalid or failed verification.
    InvalidSignature,
    /// A streaming AEAD framing, order or size check failed.
    MalformedStream,
    /// Parameters are outside the allowed range.
    InvalidParameters,
    /// A public key is not a valid point or encoding.
    InvalidPublicKey,
    /// Signing failed inside the primitive crate.
    SigningFailed,
    /// A reader or writer used by a streaming helper failed.
    Io,
    /// An identity bundle failed its wire framing checks.
    MalformedBundle,
    /// The operating system random source failed.
    RandomnessUnavailable,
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
            Self::InvalidOutputLength => 6,
            Self::InvalidSaltLength => 7,
            Self::WeakPublicKey => 8,
            Self::InvalidSignature => 9,
            Self::MalformedStream => 10,
            Self::InvalidParameters => 11,
            Self::InvalidPublicKey => 12,
            Self::SigningFailed => 13,
            Self::Io => 14,
            Self::MalformedBundle => 15,
            Self::RandomnessUnavailable => 16,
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
