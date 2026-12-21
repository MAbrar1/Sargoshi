//! @summary Message padding buckets: zero fill and a big-endian length suffix to a 160-byte multiple (SG:ENG-14).

use sg_proto::SgError;

use crate::{PADDING_BLOCK, SgResult};

/// Returns the padded length for a plaintext length.
///
/// # Errors
/// Returns [`SgError::InvalidParameters`] when the length does not fit in the
/// 32-bit suffix or the padded length overflows.
pub fn padded_length(plaintext_len: usize) -> SgResult<usize> {
    let _ = u32::try_from(plaintext_len).map_err(|_| SgError::InvalidParameters)?;
    let minimum = plaintext_len
        .checked_add(4)
        .ok_or(SgError::InvalidParameters)?;
    let rounded = minimum
        .checked_add(PADDING_BLOCK - 1)
        .ok_or(SgError::InvalidParameters)?;
    rounded
        .checked_div(PADDING_BLOCK)
        .and_then(|blocks| blocks.checked_mul(PADDING_BLOCK))
        .ok_or(SgError::InvalidParameters)
}

/// Pads plaintext with zero bytes and a big-endian 32-bit length suffix to the
/// next multiple of [`PADDING_BLOCK`] bytes (160).
///
/// # Errors
/// Returns [`SgError::InvalidParameters`] when the plaintext cannot fit in the
/// 32-bit suffix or the padded length overflows.
pub fn pad_message(plaintext: &[u8]) -> SgResult<Vec<u8>> {
    let padded_len = padded_length(plaintext.len())?;
    let length = u32::try_from(plaintext.len()).map_err(|_| SgError::InvalidParameters)?;
    let mut out = vec![0_u8; padded_len];
    let destination = out
        .get_mut(..plaintext.len())
        .ok_or(SgError::InvalidParameters)?;
    destination.copy_from_slice(plaintext);
    let suffix_start = padded_len
        .checked_sub(4)
        .ok_or(SgError::InvalidParameters)?;
    let suffix = out
        .get_mut(suffix_start..)
        .ok_or(SgError::InvalidParameters)?;
    suffix.copy_from_slice(&length.to_be_bytes());
    Ok(out)
}

/// Removes the padding added by [`pad_message`] and checks every pad byte.
///
/// # Errors
/// Returns [`SgError::DecryptionFailed`] for a malformed padded block or an
/// out-of-range length suffix.
pub fn unpad_message(padded: &[u8]) -> SgResult<Vec<u8>> {
    if padded.len() < 4 || !padded.len().is_multiple_of(PADDING_BLOCK) {
        return Err(SgError::DecryptionFailed);
    }
    let mut length_bytes = [0_u8; 4];
    let suffix = padded
        .get(padded.len() - 4..)
        .ok_or(SgError::DecryptionFailed)?;
    length_bytes.copy_from_slice(suffix);
    let length =
        usize::try_from(u32::from_be_bytes(length_bytes)).map_err(|_| SgError::DecryptionFailed)?;
    let padding_end = padded
        .len()
        .checked_sub(4)
        .ok_or(SgError::DecryptionFailed)?;
    if length > padding_end {
        return Err(SgError::DecryptionFailed);
    }
    if padded_length(length).map_err(|_| SgError::DecryptionFailed)? != padded.len() {
        return Err(SgError::DecryptionFailed);
    }
    let pad = padded
        .get(length..padding_end)
        .ok_or(SgError::DecryptionFailed)?;
    if pad.iter().any(|byte| *byte != 0) {
        return Err(SgError::DecryptionFailed);
    }
    let plaintext = padded.get(..length).ok_or(SgError::DecryptionFailed)?;
    Ok(plaintext.to_vec())
}
