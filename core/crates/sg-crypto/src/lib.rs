//! @summary Sargoshi crypto wrappers: secret keys, HKDF, X25519, Ed25519, ChaCha20-Poly1305, Argon2id and STREAM (SG:ENG-10).
#![forbid(unsafe_code)]

pub mod aead;
pub mod argon2id;
pub mod asymmetric;
pub mod kdf;
pub mod secret;
pub mod stream;

use sg_proto::SgError;

/// Length of a symmetric key in bytes (256-bit).
pub const KEY_LEN: usize = 32;
/// Length of an AEAD nonce in bytes (96-bit).
pub const NONCE_LEN: usize = 12;
/// Length of an AEAD authentication tag in bytes (128-bit).
pub const TAG_LEN: usize = 16;
/// Padding block size in bytes.
pub const PADDING_BLOCK: usize = 160;

/// Result alias for Sargoshi crypto operations.
pub type SgResult<T> = Result<T, SgError>;
