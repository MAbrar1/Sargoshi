//! @summary Sargoshi protocol version, wire formats and stable numeric error codes (SG:ENG-09, SG:ENG-10, SG:ENG-11, SG:ENG-12, SG:ENG-13, SG:ENG-14).
#![forbid(unsafe_code)]

pub mod bundle;
pub mod envelope;
pub mod initial;
pub mod safety;
pub mod vault;

/// Current Sargoshi wire protocol version.
pub const PROTOCOL_VERSION: u8 = 1;

/// Product label for sessions with the hybrid post-quantum handshake.
pub const POST_QUANTUM_LABEL: &str = "Post-quantum protected (beta)";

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
    /// An initial handshake message failed its wire framing checks.
    MalformedInitialMessage,
    /// A peer offered a bundle without the required post-quantum prekey.
    DowngradeDetected,
    /// An initial message refers to a prekey this device does not hold.
    PreKeyMismatch,
    /// A message reuses a ratchet header or a message key that was already used.
    ReplayDetected,
    /// A ratchet chain would cache more skipped keys than the protocol limit.
    SkippedKeyLimit,
    /// A ratchet envelope failed its wire framing checks.
    MalformedEnvelope,
    /// A serialised ratchet state failed its framing checks.
    MalformedRatchetState,
    /// A safety number QR payload failed its framing checks.
    MalformedSafetyQr,
    /// A recovery phrase is not a valid 24-word English BIP-39 phrase.
    MalformedRecoveryPhrase,
    /// A Vault key derivation blob failed its framing checks.
    MalformedVaultBlob,
    /// A panic was caught at the FFI boundary before it could cross it.
    InternalPanic,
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
            Self::MalformedInitialMessage => 17,
            Self::DowngradeDetected => 18,
            Self::PreKeyMismatch => 19,
            Self::ReplayDetected => 20,
            Self::SkippedKeyLimit => 21,
            Self::MalformedEnvelope => 22,
            Self::MalformedRatchetState => 23,
            Self::MalformedSafetyQr => 24,
            Self::MalformedRecoveryPhrase => 25,
            Self::MalformedVaultBlob => 26,
            Self::InternalPanic => 27,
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
