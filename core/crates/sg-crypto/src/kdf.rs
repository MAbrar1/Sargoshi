//! @summary HKDF-SHA256 wrapper (RFC 5869) for Sargoshi key derivation (SG:ENG-10).

use hkdf::Hkdf;
use sg_proto::SgError;
use sha2::Sha256;
use zeroize::Zeroize;

use crate::secret::SecretKey;
use crate::{KEY_LEN, SgResult};

/// Maximum HKDF-SHA256 output length in bytes (255 blocks of 32 bytes).
pub const HKDF_SHA256_MAX_OUTPUT: usize = 255 * 32;

/// Derives output key material with HKDF-SHA256 (RFC 5869).
///
/// An empty salt uses the RFC default of 32 zero bytes.
///
/// # Errors
/// Returns [`SgError::InvalidOutputLength`] when `out` is longer than
/// [`HKDF_SHA256_MAX_OUTPUT`].
pub fn hkdf_sha256(salt: &[u8], ikm: &[u8], info: &[u8], out: &mut [u8]) -> SgResult<()> {
    if out.len() > HKDF_SHA256_MAX_OUTPUT {
        return Err(SgError::InvalidOutputLength);
    }
    let hkdf = if salt.is_empty() {
        Hkdf::<Sha256>::new(None, ikm)
    } else {
        Hkdf::<Sha256>::new(Some(salt), ikm)
    };
    hkdf.expand(info, out)
        .map_err(|_| SgError::InvalidOutputLength)
}

/// Derives a 32-byte [`SecretKey`] with HKDF-SHA256.
///
/// # Errors
/// Propagates [`SgError::InvalidOutputLength`] from [`hkdf_sha256`].
pub fn hkdf_sha256_key(salt: &[u8], ikm: &[u8], info: &[u8]) -> SgResult<SecretKey> {
    let mut out = [0_u8; KEY_LEN];
    hkdf_sha256(salt, ikm, info, &mut out)?;
    let key = SecretKey::from_bytes(out);
    out.zeroize();
    Ok(key)
}
