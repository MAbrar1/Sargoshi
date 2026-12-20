//! @summary Crypto size constants and result alias for the Sargoshi core (SG:ENG-09).
#![forbid(unsafe_code)]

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
