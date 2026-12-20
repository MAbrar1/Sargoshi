//! @summary ChaCha20-Poly1305 one-shot AEAD wrapper (RFC 8439) (SG:ENG-10).

use chacha20poly1305::aead::{Aead, Nonce, Payload};
use chacha20poly1305::{ChaCha20Poly1305, KeyInit};
use sg_proto::SgError;

use crate::secret::SecretKey;
use crate::{NONCE_LEN, SgResult, TAG_LEN};

/// Encrypts plaintext with ChaCha20-Poly1305 and returns ciphertext followed by
/// the 16-byte authentication tag.
///
/// # Errors
/// Returns [`SgError::InvalidKeyLength`] if the key cannot be loaded or
/// [`SgError::InvalidParameters`] if the AEAD rejects the input length.
pub fn chacha20poly1305_encrypt(
    key: &SecretKey,
    nonce: &[u8; NONCE_LEN],
    aad: &[u8],
    plaintext: &[u8],
) -> SgResult<Vec<u8>> {
    let cipher = ChaCha20Poly1305::new_from_slice(key.expose_secret())
        .map_err(|_| SgError::InvalidKeyLength)?;
    let nonce_array: Nonce<ChaCha20Poly1305> = (*nonce).into();
    cipher
        .encrypt(
            &nonce_array,
            Payload {
                msg: plaintext,
                aad,
            },
        )
        .map_err(|_| SgError::InvalidParameters)
}

/// Decrypts ciphertext (with its appended 16-byte tag) with
/// ChaCha20-Poly1305.
///
/// # Errors
/// Returns [`SgError::DecryptionFailed`] when authentication fails or the
/// input is shorter than a tag, and [`SgError::InvalidKeyLength`] if the key
/// cannot be loaded.
pub fn chacha20poly1305_decrypt(
    key: &SecretKey,
    nonce: &[u8; NONCE_LEN],
    aad: &[u8],
    ciphertext: &[u8],
) -> SgResult<Vec<u8>> {
    if ciphertext.len() < TAG_LEN {
        return Err(SgError::DecryptionFailed);
    }
    let cipher = ChaCha20Poly1305::new_from_slice(key.expose_secret())
        .map_err(|_| SgError::InvalidKeyLength)?;
    let nonce_array: Nonce<ChaCha20Poly1305> = (*nonce).into();
    cipher
        .decrypt(
            &nonce_array,
            Payload {
                msg: ciphertext,
                aad,
            },
        )
        .map_err(|_| SgError::DecryptionFailed)
}
