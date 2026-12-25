//! @summary Backup recovery phrase and backup key derivation (BIP-39 English, HKDF-SHA256) (SG:ENG-14).

use bip39::{Language, Mnemonic};
use sg_proto::SgError;
use zeroize::{Zeroize, Zeroizing};

use crate::SgResult;
use crate::kdf::hkdf_sha256_key;
use crate::secret::SecretKey;

/// HKDF info label for the backup key.
pub const BACKUP_KEY_INFO: &[u8] = b"Sargoshi/Backup/v1";
/// Recovery phrase entropy length in bytes (256 bits).
pub const RECOVERY_ENTROPY_LEN: usize = 32;
/// Number of words in a backup recovery phrase.
pub const RECOVERY_WORD_COUNT: usize = 24;

/// Returns the 2048 English BIP-39 words in index order for word autocomplete.
pub fn backup_wordlist() -> Vec<&'static str> {
    Language::English.word_list().to_vec()
}

/// Turns 32 bytes of entropy into a 24-word English BIP-39 recovery phrase.
///
/// # Errors
/// Returns [`SgError::InvalidParameters`] when the word list encoder rejects
/// the entropy (fixed 32-byte entropy is always valid).
pub fn backup_phrase_from_entropy(
    entropy: &[u8; RECOVERY_ENTROPY_LEN],
) -> SgResult<Zeroizing<String>> {
    let mnemonic = Mnemonic::from_entropy_in(Language::English, entropy)
        .map_err(|_| SgError::InvalidParameters)?;
    Ok(Zeroizing::new(mnemonic.to_string()))
}

/// Generates a fresh 24-word English BIP-39 backup recovery phrase from the
/// operating system random source.
///
/// # Errors
/// Returns [`SgError::RandomnessUnavailable`] when random bytes cannot be read.
pub fn backup_phrase_generate() -> SgResult<Zeroizing<String>> {
    let mut entropy = Zeroizing::new([0_u8; RECOVERY_ENTROPY_LEN]);
    getrandom::fill(entropy.as_mut_slice()).map_err(|_| SgError::RandomnessUnavailable)?;
    backup_phrase_from_entropy(&entropy)
}

/// Validates a 24-word English BIP-39 recovery phrase and returns its 32-byte
/// entropy. Checksum and word-count errors are rejected.
///
/// # Errors
/// Returns [`SgError::MalformedRecoveryPhrase`] for a wrong word count,
/// unknown word, wrong language or invalid checksum.
pub fn backup_entropy_from_phrase(phrase: &str) -> SgResult<Zeroizing<[u8; RECOVERY_ENTROPY_LEN]>> {
    let mnemonic = Mnemonic::parse_in_normalized(Language::English, phrase)
        .map_err(|_| SgError::MalformedRecoveryPhrase)?;
    if mnemonic.word_count() != RECOVERY_WORD_COUNT {
        return Err(SgError::MalformedRecoveryPhrase);
    }
    let (mut array, len) = mnemonic.to_entropy_array();
    if len != RECOVERY_ENTROPY_LEN {
        array.zeroize();
        return Err(SgError::MalformedRecoveryPhrase);
    }
    let mut entropy = Zeroizing::new([0_u8; RECOVERY_ENTROPY_LEN]);
    if let (Some(destination), Some(source)) = (entropy.as_mut().get_mut(..len), array.get(..len)) {
        destination.copy_from_slice(source);
    } else {
        array.zeroize();
        return Err(SgError::MalformedRecoveryPhrase);
    }
    array.zeroize();
    Ok(entropy)
}

/// Derives the 32-byte backup key from a validated recovery phrase's entropy:
/// `HKDF-SHA256(salt = empty, ikm = entropy, info = "Sargoshi/Backup/v1")`.
///
/// # Errors
/// Returns [`SgError::MalformedRecoveryPhrase`] for an invalid phrase, or an
/// HKDF error.
pub fn backup_key_from_phrase(phrase: &str) -> SgResult<SecretKey> {
    let entropy = backup_entropy_from_phrase(phrase)?;
    hkdf_sha256_key(&[], entropy.as_slice(), BACKUP_KEY_INFO)
}

/// Derives the backup key directly from 32 bytes of entropy with the same
/// HKDF label as [`backup_key_from_phrase`].
///
/// # Errors
/// Returns an HKDF error if the fixed 32-byte output cannot be produced.
pub fn backup_key_from_entropy(entropy: &[u8; RECOVERY_ENTROPY_LEN]) -> SgResult<SecretKey> {
    hkdf_sha256_key(&[], entropy, BACKUP_KEY_INFO)
}
