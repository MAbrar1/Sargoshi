//! @summary Safe FFI facade for the Sargoshi core; the only crate allowed to use unsafe code (SG:ENG-09).
#![deny(unsafe_op_in_unsafe_fn)]

use sg_crypto::KEY_LEN;
use sg_proto::{PROTOCOL_VERSION, validate_version};

/// Error code returned when a call succeeds.
pub const SG_OK: u32 = 0;

/// Returns the protocol version supported by this build.
#[must_use]
pub const fn sg_protocol_version() -> u8 {
    PROTOCOL_VERSION
}

/// Returns the required symmetric key length in bytes.
#[must_use]
pub const fn sg_key_length() -> usize {
    KEY_LEN
}

/// Validates a protocol version and returns a stable numeric code.
///
/// Returns [`SG_OK`] when the version is supported, otherwise the stable numeric
/// code of the unsupported-version error.
#[must_use]
pub const fn sg_validate_version(version: u8) -> u32 {
    match validate_version(version) {
        Ok(()) => SG_OK,
        Err(error) => error.code(),
    }
}
