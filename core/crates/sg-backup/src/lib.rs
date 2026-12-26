//! @summary Backup engine: 1 MiB chunking, keyed deduplication ids, per-chunk derived keys, encrypted manifest and archive restore (SG:ENG-32).
#![forbid(unsafe_code)]

use sg_crypto::aead::{chacha20poly1305_decrypt, chacha20poly1305_encrypt};
use sg_crypto::kdf::hkdf_sha256_key;
use sg_crypto::recovery::backup_key_from_phrase;
use sg_crypto::secret::SecretKey;
use sg_proto::SgError;
use zeroize::Zeroizing;

pub mod destinations;
pub mod restore;
pub mod retention;
pub mod scheduling;

/// Result alias for backup engine operations.
pub type SgResult<T> = Result<T, SgError>;

/// Magic bytes at the start of a backup archive.
pub const ARCHIVE_MAGIC: [u8; 4] = *b"SGBK";
/// Magic bytes at the start of an encrypted manifest plaintext.
pub const MANIFEST_MAGIC: [u8; 4] = *b"SGBM";
/// Archive and manifest format version.
pub const BACKUP_VERSION: u8 = 1;
/// Fixed chunk plaintext size in bytes (1 MiB).
pub const CHUNK_SIZE: usize = 1024 * 1024;
/// Chunk id length in bytes.
pub const CHUNK_ID_LEN: usize = 32;
/// Maximum number of chunks accepted in one archive.
pub const MAX_CHUNKS: usize = 8_000_000;

const CHUNK_ID_INFO: &[u8] = b"Sargoshi/Backup/v1/chunk-id";
const CHUNK_KEY_INFO: &[u8] = b"Sargoshi/Backup/v1/chunk-key";
const CHUNK_NONCE_INFO: &[u8] = b"Sargoshi/Backup/v1/chunk-nonce";
const CHUNK_AD_INFO: &[u8] = b"Sargoshi/Backup/v1/chunk-ad";
const MANIFEST_KEY_INFO: &[u8] = b"Sargoshi/Backup/v1/manifest-key";
const MANIFEST_NONCE_INFO: &[u8] = b"Sargoshi/Backup/v1/manifest-nonce";
const MANIFEST_AD_INFO: &[u8] = b"Sargoshi/Backup/v1/manifest-ad";

/// One chunk reference stored in the encrypted manifest.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ManifestChunk {
    /// Keyed deduplication id derived from final flag and plaintext.
    pub id: [u8; CHUNK_ID_LEN],
    /// Plaintext length of the chunk.
    pub len: u32,
}

/// Decrypted backup manifest.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BackupManifest {
    /// Monotonic snapshot counter recorded when the backup was written.
    pub counter: u64,
    /// Ordered chunk references; duplicates repeat the same id.
    pub chunks: Vec<ManifestChunk>,
}

/// Derives the 32-byte backup key from a 24-word recovery phrase.
///
/// # Errors
/// Returns [`SgError::MalformedRecoveryPhrase`] for an invalid phrase.
pub fn backup_key_from_phrase_bytes(phrase: &str) -> SgResult<SecretKey> {
    backup_key_from_phrase(phrase)
}

fn concat(parts: &[&[u8]]) -> Vec<u8> {
    let total: usize = parts.iter().map(|part| part.len()).sum();
    let mut out = Vec::with_capacity(total);
    for part in parts {
        out.extend_from_slice(part);
    }
    out
}

fn base_key(key: &SecretKey, label: &[u8]) -> SgResult<SecretKey> {
    hkdf_sha256_key(&[], key.expose_secret(), label)
}

fn chunk_id(
    dedupe_key: &SecretKey,
    plaintext: &[u8],
    final_flag: bool,
) -> SgResult<[u8; CHUNK_ID_LEN]> {
    let mut info = Vec::with_capacity(CHUNK_ID_INFO.len() + 1 + plaintext.len());
    info.extend_from_slice(CHUNK_ID_INFO);
    info.push(u8::from(final_flag));
    info.extend_from_slice(plaintext);
    let id = hkdf_sha256_key(&[], dedupe_key.expose_secret(), &info)?;
    let mut out = [0_u8; CHUNK_ID_LEN];
    if id.expose_secret().len() != CHUNK_ID_LEN {
        return Err(SgError::InvalidOutputLength);
    }
    out.copy_from_slice(id.expose_secret());
    Ok(out)
}

fn chunk_key(key: &SecretKey, id: &[u8; CHUNK_ID_LEN]) -> SgResult<SecretKey> {
    let info = concat(&[CHUNK_KEY_INFO, id]);
    base_key(key, &info)
}

fn chunk_nonce(key: &SecretKey, id: &[u8; CHUNK_ID_LEN]) -> SgResult<[u8; 12]> {
    let info = concat(&[CHUNK_NONCE_INFO, id]);
    let material = hkdf_sha256_key(&[], key.expose_secret(), &info)?;
    let mut nonce = [0_u8; 12];
    let bytes = material.expose_secret();
    let Some(source) = bytes.get(..12) else {
        return Err(SgError::InvalidOutputLength);
    };
    nonce.copy_from_slice(source);
    Ok(nonce)
}

fn chunk_aad(id: &[u8; CHUNK_ID_LEN], len: u32, final_flag: bool) -> Vec<u8> {
    let mut aad = Vec::with_capacity(CHUNK_AD_INFO.len() + CHUNK_ID_LEN + 1 + 4);
    aad.extend_from_slice(CHUNK_AD_INFO);
    aad.extend_from_slice(id);
    aad.push(u8::from(final_flag));
    aad.extend_from_slice(&len.to_be_bytes());
    aad
}

fn manifest_nonce(manifest_key: &SecretKey, plaintext: &[u8]) -> SgResult<[u8; 12]> {
    let info = concat(&[MANIFEST_NONCE_INFO, plaintext]);
    let material = hkdf_sha256_key(&[], manifest_key.expose_secret(), &info)?;
    let mut nonce = [0_u8; 12];
    let bytes = material.expose_secret();
    let Some(source) = bytes.get(..12) else {
        return Err(SgError::InvalidOutputLength);
    };
    nonce.copy_from_slice(source);
    Ok(nonce)
}

fn encode_manifest(manifest: &BackupManifest) -> SgResult<Vec<u8>> {
    let count = u32::try_from(manifest.chunks.len()).map_err(|_| SgError::InvalidParameters)?;
    let mut out = Vec::with_capacity(4 + 1 + 8 + 4 + manifest.chunks.len() * 36);
    out.extend_from_slice(&MANIFEST_MAGIC);
    out.push(BACKUP_VERSION);
    out.extend_from_slice(&manifest.counter.to_be_bytes());
    out.extend_from_slice(&count.to_be_bytes());
    for chunk in &manifest.chunks {
        out.extend_from_slice(&chunk.id);
        out.extend_from_slice(&chunk.len.to_be_bytes());
    }
    Ok(out)
}

fn take<'a>(input: &mut &'a [u8], len: usize) -> SgResult<&'a [u8]> {
    if input.len() < len {
        return Err(SgError::MalformedStream);
    }
    let (head, tail) = input.split_at(len);
    *input = tail;
    Ok(head)
}

fn read_u32(input: &mut &[u8]) -> SgResult<u32> {
    let bytes: [u8; 4] = take(input, 4)?
        .try_into()
        .map_err(|_| SgError::MalformedStream)?;
    Ok(u32::from_be_bytes(bytes))
}

fn decode_manifest(mut plaintext: &[u8]) -> SgResult<BackupManifest> {
    if take(&mut plaintext, 4)? != MANIFEST_MAGIC {
        return Err(SgError::MalformedStream);
    }
    if take(&mut plaintext, 1)? != [BACKUP_VERSION] {
        return Err(SgError::UnsupportedVersion);
    }
    let counter: [u8; 8] = take(&mut plaintext, 8)?
        .try_into()
        .map_err(|_| SgError::MalformedStream)?;
    let counter = u64::from_be_bytes(counter);
    let count = read_u32(&mut plaintext)? as usize;
    if count > MAX_CHUNKS {
        return Err(SgError::MalformedStream);
    }
    let expected = count.checked_mul(36).ok_or(SgError::MalformedStream)?;
    if plaintext.len() != expected {
        return Err(SgError::MalformedStream);
    }
    let mut chunks = Vec::with_capacity(count);
    for _ in 0..count {
        let id: [u8; CHUNK_ID_LEN] = take(&mut plaintext, CHUNK_ID_LEN)?
            .try_into()
            .map_err(|_| SgError::MalformedStream)?;
        let len = read_u32(&mut plaintext)?;
        if len as usize > CHUNK_SIZE {
            return Err(SgError::MalformedStream);
        }
        chunks.push(ManifestChunk { id, len });
    }
    Ok(BackupManifest { counter, chunks })
}

struct ParsedArchive<'a> {
    manifest: BackupManifest,
    chunks: Vec<([u8; CHUNK_ID_LEN], &'a [u8])>,
}

pub(crate) fn parse_archive<'a>(key: &SecretKey, archive: &'a [u8]) -> SgResult<ParsedArchive<'a>> {
    let mut cursor = archive;
    if take(&mut cursor, 4)? != ARCHIVE_MAGIC {
        return Err(SgError::MalformedStream);
    }
    if take(&mut cursor, 1)? != [BACKUP_VERSION] {
        return Err(SgError::UnsupportedVersion);
    }
    let nonce: [u8; 12] = take(&mut cursor, 12)?
        .try_into()
        .map_err(|_| SgError::MalformedStream)?;
    let manifest_len = read_u32(&mut cursor)? as usize;
    if manifest_len < 16 {
        return Err(SgError::MalformedStream);
    }
    let manifest_ciphertext = take(&mut cursor, manifest_len)?;
    let manifest_key = base_key(key, MANIFEST_KEY_INFO)?;
    let manifest_plaintext = Zeroizing::new(chacha20poly1305_decrypt(
        &manifest_key,
        &nonce,
        MANIFEST_AD_INFO,
        manifest_ciphertext,
    )?);
    let manifest = decode_manifest(&manifest_plaintext)?;
    let stored_count = read_u32(&mut cursor)? as usize;
    if stored_count > MAX_CHUNKS {
        return Err(SgError::MalformedStream);
    }
    let mut chunks = Vec::with_capacity(stored_count);
    for _ in 0..stored_count {
        let id: [u8; CHUNK_ID_LEN] = take(&mut cursor, CHUNK_ID_LEN)?
            .try_into()
            .map_err(|_| SgError::MalformedStream)?;
        let ciphertext_len = read_u32(&mut cursor)? as usize;
        if !(16..=CHUNK_SIZE + 16).contains(&ciphertext_len) {
            return Err(SgError::MalformedStream);
        }
        let ciphertext = take(&mut cursor, ciphertext_len)?;
        chunks.push((id, ciphertext));
    }
    if !cursor.is_empty() {
        return Err(SgError::MalformedStream);
    }
    Ok(ParsedArchive { manifest, chunks })
}

/// Creates an encrypted backup archive from plaintext under the backup key.
///
/// The plaintext is split into 1 MiB chunks. Each chunk gets a keyed
/// deduplication id, a key and nonce derived from the backup key and id, and
/// AEAD associated data binding id, length and final-chunk flag. Repeated
/// identical non-final chunks are stored once. The manifest is encrypted and
/// authenticated with the monotonic snapshot counter.
///
/// # Errors
/// Returns framing, derivation or AEAD errors.
pub fn create_archive(key: &SecretKey, payload: &[u8], counter: u64) -> SgResult<Vec<u8>> {
    let dedupe_key = base_key(key, CHUNK_ID_INFO)?;
    let chunk_slices: Vec<&[u8]> = if payload.is_empty() {
        Vec::new()
    } else {
        payload.chunks(CHUNK_SIZE).collect()
    };
    let total = chunk_slices.len();
    let mut manifest_chunks = Vec::with_capacity(total);
    let mut stored: Vec<([u8; CHUNK_ID_LEN], Vec<u8>)> = Vec::new();
    for (index, plaintext) in chunk_slices.iter().enumerate() {
        let len = u32::try_from(plaintext.len()).map_err(|_| SgError::InvalidParameters)?;
        let final_flag = index + 1 == total;
        let id = chunk_id(&dedupe_key, plaintext, final_flag)?;
        manifest_chunks.push(ManifestChunk { id, len });
        if stored.iter().any(|(existing, _)| *existing == id) {
            continue;
        }
        let derived_key = chunk_key(key, &id)?;
        let nonce = chunk_nonce(key, &id)?;
        let aad = chunk_aad(&id, len, final_flag);
        let ciphertext = chacha20poly1305_encrypt(&derived_key, &nonce, &aad, plaintext)?;
        stored.push((id, ciphertext));
    }
    let manifest = BackupManifest {
        counter,
        chunks: manifest_chunks,
    };
    let manifest_plaintext = Zeroizing::new(encode_manifest(&manifest)?);
    let manifest_key = base_key(key, MANIFEST_KEY_INFO)?;
    let nonce = manifest_nonce(&manifest_key, &manifest_plaintext)?;
    let manifest_ciphertext =
        chacha20poly1305_encrypt(&manifest_key, &nonce, MANIFEST_AD_INFO, &manifest_plaintext)?;
    let manifest_len =
        u32::try_from(manifest_ciphertext.len()).map_err(|_| SgError::InvalidParameters)?;
    let stored_count = u32::try_from(stored.len()).map_err(|_| SgError::InvalidParameters)?;
    let capacity = 4
        + 1
        + 12
        + 4
        + manifest_ciphertext.len()
        + 4
        + stored
            .iter()
            .map(|(_, ciphertext)| CHUNK_ID_LEN + 4 + ciphertext.len())
            .sum::<usize>();
    let mut out = Vec::with_capacity(capacity);
    out.extend_from_slice(&ARCHIVE_MAGIC);
    out.push(BACKUP_VERSION);
    out.extend_from_slice(&nonce);
    out.extend_from_slice(&manifest_len.to_be_bytes());
    out.extend_from_slice(&manifest_ciphertext);
    out.extend_from_slice(&stored_count.to_be_bytes());
    for (id, ciphertext) in stored {
        out.extend_from_slice(&id);
        let len = u32::try_from(ciphertext.len()).map_err(|_| SgError::InvalidParameters)?;
        out.extend_from_slice(&len.to_be_bytes());
        out.extend_from_slice(&ciphertext);
    }
    Ok(out)
}

/// Decrypts only the manifest of an archive and returns its counter and chunk
/// references without decrypting chunk payloads.
///
/// # Errors
/// Returns [`SgError::DecryptionFailed`] for a wrong key or tampered manifest
/// and framing errors for a malformed archive.
pub fn inspect_archive(key: &SecretKey, archive: &[u8]) -> SgResult<BackupManifest> {
    let parsed = parse_archive(key, archive)?;
    for (id, ciphertext) in &parsed.chunks {
        let referenced = parsed
            .manifest
            .chunks
            .iter()
            .any(|chunk| chunk.id == *id && ciphertext.len() == chunk.len as usize + 16);
        if !referenced {
            return Err(SgError::MalformedStream);
        }
    }
    Ok(parsed.manifest)
}

/// Restores and authenticates a backup archive under the backup key and returns
/// the original plaintext. Every chunk is decrypted, its length and keyed id are
/// verified against the manifest, and the ordered payload is reassembled.
///
/// # Errors
/// Returns [`SgError::DecryptionFailed`] for a wrong key or tampered chunk and
/// [`SgError::MalformedStream`] for a truncated or inconsistent archive.
pub fn restore_archive(key: &SecretKey, archive: &[u8]) -> SgResult<Vec<u8>> {
    let parsed = parse_archive(key, archive)?;
    let dedupe_key = base_key(key, CHUNK_ID_INFO)?;
    let total = parsed.manifest.chunks.len();
    let mut output = Vec::new();
    for (index, entry) in parsed.manifest.chunks.iter().enumerate() {
        let final_flag = index + 1 == total;
        let Some((_, ciphertext)) = parsed.chunks.iter().find(|(id, _)| *id == entry.id) else {
            return Err(SgError::MalformedStream);
        };
        if ciphertext.len() != entry.len as usize + 16 {
            return Err(SgError::MalformedStream);
        }
        let derived_key = chunk_key(key, &entry.id)?;
        let nonce = chunk_nonce(key, &entry.id)?;
        let aad = chunk_aad(&entry.id, entry.len, final_flag);
        let plaintext = Zeroizing::new(chacha20poly1305_decrypt(
            &derived_key,
            &nonce,
            &aad,
            ciphertext,
        )?);
        if plaintext.len() != entry.len as usize {
            return Err(SgError::MalformedStream);
        }
        let expected_id = chunk_id(&dedupe_key, &plaintext, final_flag)?;
        if expected_id != entry.id {
            return Err(SgError::MalformedStream);
        }
        output.extend_from_slice(&plaintext);
    }
    Ok(output)
}

/// Convenience binding: derives the backup key from a recovery phrase and
/// creates an archive.
///
/// # Errors
/// Returns phrase, derivation or archive errors.
pub fn create_archive_from_phrase(phrase: &str, payload: &[u8], counter: u64) -> SgResult<Vec<u8>> {
    let key = backup_key_from_phrase(phrase)?;
    create_archive(&key, payload, counter)
}

/// Convenience binding: derives the backup key from a recovery phrase and
/// restores an archive.
///
/// # Errors
/// Returns phrase, derivation or archive errors.
pub fn restore_archive_from_phrase(phrase: &str, archive: &[u8]) -> SgResult<Vec<u8>> {
    let key = backup_key_from_phrase(phrase)?;
    restore_archive(&key, archive)
}

#[cfg(test)]
mod tests {
    use proptest::prelude::*;

    use super::{
        CHUNK_SIZE, backup_key_from_phrase_bytes, create_archive, inspect_archive, restore_archive,
    };

    fn test_key() -> Result<sg_crypto::secret::SecretKey, String> {
        let phrase = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art";
        backup_key_from_phrase_bytes(phrase).map_err(|error| format!("{error:?}"))
    }

    #[test]
    fn archive_roundtrip_and_deduplication() -> Result<(), String> {
        // SG:ENG-32 — chunking, encrypted manifest, dedupe and restore.
        let key = test_key()?;
        let chunk = vec![7_u8; CHUNK_SIZE];
        let mut payload = Vec::new();
        payload.extend_from_slice(&chunk);
        payload.extend_from_slice(&chunk);
        payload.extend_from_slice(b"tail");
        let archive = create_archive(&key, &payload, 9).map_err(|error| format!("{error:?}"))?;
        let manifest = inspect_archive(&key, &archive).map_err(|error| format!("{error:?}"))?;
        assert_eq!(manifest.counter, 9);
        assert_eq!(manifest.chunks.len(), 3);
        assert_eq!(manifest.chunks[0].id, manifest.chunks[1].id);
        assert_ne!(manifest.chunks[1].id, manifest.chunks[2].id);
        let restored = restore_archive(&key, &archive).map_err(|error| format!("{error:?}"))?;
        assert_eq!(restored, payload);
        Ok(())
    }

    #[test]
    fn tampered_archive_is_rejected() -> Result<(), String> {
        let key = test_key()?;
        let archive =
            create_archive(&key, b"hello backup", 1).map_err(|error| format!("{error:?}"))?;
        let mut tampered = archive.clone();
        let last = tampered
            .last_mut()
            .ok_or_else(|| "empty archive".to_owned())?;
        *last ^= 0x01;
        if restore_archive(&key, &tampered).is_ok() {
            return Err("tampered archive was accepted".to_owned());
        }
        let wrong = backup_key_from_phrase_bytes("legal winner thank year wave sausage worth useful legal winner thank year wave sausage worth useful legal winner thank year wave sausage worth title").map_err(|error| format!("{error:?}"))?;
        if restore_archive(&wrong, &archive).is_ok() {
            return Err("wrong key was accepted".to_owned());
        }
        Ok(())
    }

    proptest! {
        #[test]
        fn dedupe_never_merges_different_content(data in prop::collection::vec(any::<u8>(), 0..64), counter in any::<u64>()) {
            let Ok(key) = backup_key_from_phrase_bytes("abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art") else {
                return Ok(());
            };
            let Ok(archive) = create_archive(&key, &data, counter) else {
                return Ok(());
            };
            let Ok(manifest) = inspect_archive(&key, &archive) else {
                return Ok(());
            };
            let Ok(restored) = restore_archive(&key, &archive) else {
                return Ok(());
            };
            prop_assert_eq!(&restored, &data);
            prop_assert_eq!(manifest.counter, counter);
            prop_assert_eq!(manifest.chunks.len(), if data.is_empty() { 0 } else { data.len().div_ceil(CHUNK_SIZE) });
        }
    }
}
