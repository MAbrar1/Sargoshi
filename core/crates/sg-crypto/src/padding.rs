//! Message padding (Prompt B): the plaintext is followed by zero bytes and a 4-byte big-endian
//! length, and the total is the next multiple of 160 bytes. Padding hides the exact length of
//! short messages from anyone who sees the ciphertext size.
//!
//! The format is canonical: [`unpad`] rejects any input that [`pad`] could not have produced
//! (a longer total than necessary, non-zero padding bytes, a length that does not fit), so each
//! plaintext has exactly one padded form. Padding is applied before encryption and removed
//! after authenticated decryption.

use sg_common::constants::{MAX_PADDED_PLAINTEXT_BYTES, PADDING_BLOCK_BYTES, PADDING_SUFFIX_LEN};
use zeroize::Zeroizing;

use crate::error::CryptoError;

/// The padded length for a plaintext of `plaintext_len` bytes: the length plus the 4-byte
/// suffix, rounded up to a multiple of 160. Returns `None` on arithmetic overflow.
#[must_use]
pub fn padded_len(plaintext_len: usize) -> Option<usize> {
    let with_suffix = plaintext_len.checked_add(PADDING_SUFFIX_LEN)?;
    with_suffix
        .div_ceil(PADDING_BLOCK_BYTES)
        .checked_mul(PADDING_BLOCK_BYTES)
}

/// Pad a plaintext. The result is zeroized when dropped.
///
/// # Errors
/// [`CryptoError::InvalidLength`] if the plaintext is longer than the largest envelope.
pub fn pad(plaintext: &[u8]) -> Result<Zeroizing<Vec<u8>>, CryptoError> {
    if plaintext.len() > MAX_PADDED_PLAINTEXT_BYTES {
        return Err(CryptoError::InvalidLength);
    }
    let total = padded_len(plaintext.len()).ok_or(CryptoError::InvalidLength)?;
    let length = u32::try_from(plaintext.len()).map_err(|_| CryptoError::InvalidLength)?;
    let mut out = Zeroizing::new(Vec::with_capacity(total));
    out.extend_from_slice(plaintext);
    out.resize(total - PADDING_SUFFIX_LEN, 0);
    out.extend_from_slice(&length.to_be_bytes());
    Ok(out)
}

/// Remove the padding and return the plaintext (a slice of `padded`).
///
/// # Errors
/// [`CryptoError::InvalidPadding`] unless `padded` is exactly what [`pad`] produces for some
/// plaintext.
pub fn unpad(padded: &[u8]) -> Result<&[u8], CryptoError> {
    if padded.is_empty() || !padded.len().is_multiple_of(PADDING_BLOCK_BYTES) {
        return Err(CryptoError::InvalidPadding);
    }
    let (body, suffix) = padded
        .split_last_chunk::<PADDING_SUFFIX_LEN>()
        .ok_or(CryptoError::InvalidPadding)?;
    let length =
        usize::try_from(u32::from_be_bytes(*suffix)).map_err(|_| CryptoError::InvalidPadding)?;
    if length > MAX_PADDED_PLAINTEXT_BYTES || padded_len(length) != Some(padded.len()) {
        return Err(CryptoError::InvalidPadding);
    }
    let (plaintext, zeros) = body
        .split_at_checked(length)
        .ok_or(CryptoError::InvalidPadding)?;
    if zeros.iter().any(|b| *b != 0) {
        return Err(CryptoError::InvalidPadding);
    }
    Ok(plaintext)
}
