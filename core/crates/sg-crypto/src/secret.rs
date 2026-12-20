//! @summary SecretKey: 32-byte secret with zeroization on drop and no Debug or Display (SG:ENG-10).

use zeroize::{Zeroize, ZeroizeOnDrop};

use crate::{KEY_LEN, SgResult};
use sg_proto::SgError;

/// A 32-byte secret key. It clears its bytes when dropped or zeroized and
/// deliberately has no `Debug`, `Display`, `Clone`, `Copy` or `PartialEq`.
#[derive(Zeroize, ZeroizeOnDrop)]
pub struct SecretKey([u8; KEY_LEN]);

impl SecretKey {
    /// Wraps an existing 32-byte key.
    #[must_use]
    pub const fn from_bytes(bytes: [u8; KEY_LEN]) -> Self {
        Self(bytes)
    }

    /// Copies a 32-byte key from a slice.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidKeyLength`] when `bytes` is not 32 bytes long.
    pub fn from_slice(bytes: &[u8]) -> SgResult<Self> {
        let array: [u8; KEY_LEN] = bytes.try_into().map_err(|_| SgError::InvalidKeyLength)?;
        Ok(Self(array))
    }

    /// Returns the raw key bytes. Use only at the boundary of a primitive wrapper.
    #[must_use]
    pub const fn expose_secret(&self) -> &[u8; KEY_LEN] {
        &self.0
    }

    /// Clears the key bytes in place.
    pub fn zeroize(&mut self) {
        self.0.zeroize();
    }
}
