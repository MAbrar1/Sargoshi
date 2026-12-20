//! @summary Property tests for STREAM chunk reordering, truncation, tampering and round trips (SG:ENG-10).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::TAG_LEN;
use sg_crypto::aead::{chacha20poly1305_decrypt, chacha20poly1305_encrypt};
use sg_crypto::secret::SecretKey;
use sg_crypto::stream::{
    STREAM_NONCE_PREFIX_LEN, StreamDecryptor, StreamEncryptor, stream_decrypt, stream_encrypt,
};
use sg_proto::SgError;

fn encrypt_bytes(
    key: &SecretKey,
    prefix: &[u8; STREAM_NONCE_PREFIX_LEN],
    chunk_size: usize,
    aad: &[u8],
    plaintext: &[u8],
) -> Vec<u8> {
    let mut reader: &[u8] = plaintext;
    let mut out = Vec::new();
    let result = stream_encrypt(key, prefix, chunk_size, aad, &mut reader, &mut out);
    assert!(result.is_ok(), "encryption must succeed");
    out
}

fn decrypt_bytes(
    key: &SecretKey,
    prefix: &[u8; STREAM_NONCE_PREFIX_LEN],
    chunk_size: usize,
    aad: &[u8],
    ciphertext: &[u8],
) -> Result<Vec<u8>, SgError> {
    let mut reader: &[u8] = ciphertext;
    let mut out = Vec::new();
    stream_decrypt(key, prefix, chunk_size, aad, &mut reader, &mut out)?;
    Ok(out)
}

fn split_chunks(ciphertext: &[u8], chunk_size: usize) -> Vec<Vec<u8>> {
    let full = chunk_size + TAG_LEN;
    let mut chunks = Vec::new();
    let mut rest = ciphertext;
    while rest.len() > full {
        chunks.push(rest[..full].to_vec());
        rest = &rest[full..];
    }
    chunks.push(rest.to_vec());
    chunks
}

fn key_strategy() -> impl Strategy<Value = [u8; 32]> {
    any::<[u8; 32]>()
}

fn prefix_strategy() -> impl Strategy<Value = [u8; STREAM_NONCE_PREFIX_LEN]> {
    any::<[u8; STREAM_NONCE_PREFIX_LEN]>()
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(32))]

    #[test]
    fn stream_round_trips_any_plaintext(
        key in key_strategy(),
        prefix in prefix_strategy(),
        chunk_size in 1_usize..=24,
        aad in prop::collection::vec(any::<u8>(), 0..=24),
        plaintext in prop::collection::vec(any::<u8>(), 0..=160),
    ) {
        let key = SecretKey::from_bytes(key);
        let ciphertext = encrypt_bytes(&key, &prefix, chunk_size, &aad, &plaintext);
        let decrypted = decrypt_bytes(&key, &prefix, chunk_size, &aad, &ciphertext);
        prop_assert_eq!(decrypted, Ok(plaintext));
    }

    #[test]
    fn reordering_chunks_fails_authentication(
        key in key_strategy(),
        prefix in prefix_strategy(),
        chunk_size in 1_usize..=24,
        plaintext in prop::collection::vec(any::<u8>(), 25..=160),
    ) {
        let key = SecretKey::from_bytes(key);
        let ciphertext = encrypt_bytes(&key, &prefix, chunk_size, b"aad", &plaintext);
        let mut chunks = split_chunks(&ciphertext, chunk_size);
        prop_assert!(chunks.len() >= 2, "long plaintext must produce at least two chunks");
        chunks.swap(0, 1);
        let reordered: Vec<u8> = chunks.concat();
        let decrypted = decrypt_bytes(&key, &prefix, chunk_size, b"aad", &reordered);
        prop_assert!(decrypted.is_err());
    }

    #[test]
    fn truncating_ciphertext_anywhere_fails(
        key in key_strategy(),
        prefix in prefix_strategy(),
        chunk_size in 1_usize..=24,
        plaintext in prop::collection::vec(any::<u8>(), 0..=120),
        cut_seed in any::<usize>(),
    ) {
        let key = SecretKey::from_bytes(key);
        let ciphertext = encrypt_bytes(&key, &prefix, chunk_size, b"aad", &plaintext);
        prop_assert!(!ciphertext.is_empty());
        let cut = cut_seed % ciphertext.len();
        let decrypted = decrypt_bytes(&key, &prefix, chunk_size, b"aad", &ciphertext[..cut]);
        prop_assert!(decrypted.is_err());
    }

    #[test]
    fn flipping_any_ciphertext_byte_fails(
        key in key_strategy(),
        prefix in prefix_strategy(),
        chunk_size in 1_usize..=24,
        plaintext in prop::collection::vec(any::<u8>(), 0..=80),
        index_seed in any::<usize>(),
    ) {
        let key = SecretKey::from_bytes(key);
        let mut ciphertext = encrypt_bytes(&key, &prefix, chunk_size, b"aad", &plaintext);
        prop_assert!(!ciphertext.is_empty());
        let index = index_seed % ciphertext.len();
        ciphertext[index] ^= 0x80;
        let decrypted = decrypt_bytes(&key, &prefix, chunk_size, b"aad", &ciphertext);
        prop_assert!(decrypted.is_err());
    }

    #[test]
    fn arbitrary_ciphertext_bytes_are_rejected_without_panicking(
        key in key_strategy(),
        prefix in prefix_strategy(),
        chunk_size in 1_usize..=24,
        bytes in prop::collection::vec(any::<u8>(), 0..=120),
    ) {
        let key = SecretKey::from_bytes(key);
        let decrypted = decrypt_bytes(&key, &prefix, chunk_size, b"aad", &bytes);
        prop_assert!(decrypted.is_err());
    }

    #[test]
    fn chunk_api_round_trips_and_keeps_chunk_boundaries(
        key in key_strategy(),
        prefix in prefix_strategy(),
        chunk_size in 1_usize..=24,
        plaintext in prop::collection::vec(any::<u8>(), 0..=120),
    ) {
        let key = SecretKey::from_bytes(key);
        let encryptor = StreamEncryptor::new(&key, &prefix, chunk_size);
        prop_assert!(encryptor.is_ok());
        if let Ok(mut encryptor) = encryptor {
            prop_assert_eq!(encryptor.chunk_size(), chunk_size);
            let mut ciphertext = Vec::new();
            let mut chunks = 0_usize;
            let mut rest = plaintext.as_slice();
            while rest.len() > chunk_size {
                let encrypted = encryptor.encrypt_next(&rest[..chunk_size], b"aad");
                prop_assert!(encrypted.is_ok());
                if let Ok(encrypted) = encrypted {
                    prop_assert_eq!(encrypted.len(), chunk_size + TAG_LEN);
                    ciphertext.extend_from_slice(&encrypted);
                }
                rest = &rest[chunk_size..];
                chunks += 1;
            }
            let encrypted = encryptor.encrypt_last(rest, b"aad");
            prop_assert!(encrypted.is_ok());
            if let Ok(encrypted) = encrypted {
                ciphertext.extend_from_slice(&encrypted);
            }
            chunks += 1;
            prop_assert_eq!(split_chunks(&ciphertext, chunk_size).len(), chunks);

            let decryptor = StreamDecryptor::new(&key, &prefix, chunk_size);
            prop_assert!(decryptor.is_ok());
            if let Ok(mut decryptor) = decryptor {
                let framed = split_chunks(&ciphertext, chunk_size);
                let mut out = Vec::new();
                for chunk in &framed[..framed.len() - 1] {
                    let decrypted = decryptor.decrypt_next(chunk, b"aad");
                    prop_assert!(decrypted.is_ok());
                    if let Ok(decrypted) = decrypted {
                        out.extend_from_slice(&decrypted);
                    }
                }
                let last = framed.len() - 1;
                let decrypted = decryptor.decrypt_last(&framed[last], b"aad");
                prop_assert!(decrypted.is_ok());
                if let Ok(decrypted) = decrypted {
                    out.extend_from_slice(&decrypted);
                }
                prop_assert_eq!(out, plaintext);
            }
        }
    }

    #[test]
    fn aead_round_trips_and_rejects_tampering(
        key in key_strategy(),
        nonce in any::<[u8; 12]>(),
        aad in prop::collection::vec(any::<u8>(), 0..=16),
        plaintext in prop::collection::vec(any::<u8>(), 0..=96),
    ) {
        let key = SecretKey::from_bytes(key);
        let encrypted = chacha20poly1305_encrypt(&key, &nonce, &aad, &plaintext);
        prop_assert!(encrypted.is_ok());
        if let Ok(mut encrypted) = encrypted {
            prop_assert_eq!(
                chacha20poly1305_decrypt(&key, &nonce, &aad, &encrypted),
                Ok(plaintext.clone())
            );
            let index = if encrypted.is_empty() { 0 } else { plaintext.len().wrapping_mul(7) % encrypted.len() };
            if !encrypted.is_empty() {
                encrypted[index] ^= 1;
                prop_assert!(chacha20poly1305_decrypt(&key, &nonce, &aad, &encrypted).is_err());
            }
        }
    }
}
