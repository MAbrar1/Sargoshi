//! The key hierarchy: from recovery phrases, PINs and the Vault master key to the keys that
//! encrypt backups and Vault data. Every derivation is HKDF-SHA256 with its own versioned label,
//! so no two keys of different purposes can collide.
//!
//! ```text
//! backup master key  = HKDF(salt = empty, ikm = entropy(32) [|| Argon2id(passphrase)(32)], "Sargoshi/Backup/v1")
//! vault recovery key = HKDF(salt = empty, ikm = entropy(32),                              "Sargoshi/Vault/recovery/v1")
//! vault unlock key   = HKDF(salt,         ikm = pin_key(32) || hardware_key(32),          "Sargoshi/Vault/unlock/v1")
//! vault database key = HKDF(salt = empty, ikm = vmk, "Sargoshi/Vault/db/v1")      (also .../wrap/v1, .../idx/v1)
//! ```

use sg_common::constants::{
    INFO_BACKUP, INFO_VAULT_DB, INFO_VAULT_INDEX, INFO_VAULT_RECOVERY, INFO_VAULT_UNLOCK,
    INFO_VAULT_WRAP,
};
use zeroize::Zeroizing;

use crate::argon::{KdfBlob, check_passphrase_strength, stretch};
use crate::error::CryptoError;
use crate::kdf::hkdf_sha256_secret;
use crate::recovery::RecoveryEntropy;
use crate::secret::SecretBytes;

/// The backup master key. Without a passphrase it depends only on the recovery phrase; with one
/// it also depends on Argon2id of the passphrase under the stored `kdf` blob, so both are needed
/// to restore. The passphrase must have at least 8 characters.
///
/// # Errors
/// [`CryptoError::WeakSecret`] or [`CryptoError::InvalidKdfParameters`] for a bad passphrase or
/// parameters.
pub fn derive_backup_master_key(
    phrase: &RecoveryEntropy,
    passphrase: Option<(&str, &KdfBlob)>,
) -> Result<SecretBytes<32>, CryptoError> {
    let mut ikm = Zeroizing::new(Vec::with_capacity(64));
    ikm.extend_from_slice(phrase.expose());
    if let Some((passphrase, kdf)) = passphrase {
        check_passphrase_strength(passphrase)?;
        ikm.extend_from_slice(stretch(passphrase, kdf)?.expose());
    }
    hkdf_sha256_secret(&[], &ikm, INFO_BACKUP)
}

/// The key that wraps the Vault master key for recovery, from the 24-word Vault recovery phrase.
///
/// # Errors
/// Only if HKDF fails (it does not for these sizes).
pub fn derive_vault_recovery_key(phrase: &RecoveryEntropy) -> Result<SecretBytes<32>, CryptoError> {
    hkdf_sha256_secret(&[], phrase.expose(), INFO_VAULT_RECOVERY)
}

/// The key that wraps the Vault master key for PIN unlock: HKDF over the PIN key and the
/// hardware-entangled key, with a stored random `salt`.
///
/// # Errors
/// Only if HKDF fails (it does not for these sizes).
pub fn derive_vault_unlock_key(
    pin_key: &SecretBytes<32>,
    hardware_key: &SecretBytes<32>,
    salt: &[u8],
) -> Result<SecretBytes<32>, CryptoError> {
    let mut ikm = Zeroizing::new(Vec::with_capacity(64));
    ikm.extend_from_slice(pin_key.expose());
    ikm.extend_from_slice(hardware_key.expose());
    hkdf_sha256_secret(salt, &ikm, INFO_VAULT_UNLOCK)
}

/// The three keys derived from the Vault master key. Held in memory only while unlocked.
#[derive(Debug)]
pub struct VaultSubkeys {
    /// The Vault database (SQLCipher) key.
    pub database: SecretBytes<32>,
    /// The key that wraps per-object file keys.
    pub file_wrap: SecretBytes<32>,
    /// The search index key.
    pub index: SecretBytes<32>,
}

/// Derive the Vault database, file-wrap and index keys from the Vault master key.
///
/// # Errors
/// Only if HKDF fails (it does not for these sizes).
pub fn derive_vault_subkeys(vmk: &SecretBytes<32>) -> Result<VaultSubkeys, CryptoError> {
    Ok(VaultSubkeys {
        database: hkdf_sha256_secret(&[], vmk.expose(), INFO_VAULT_DB)?,
        file_wrap: hkdf_sha256_secret(&[], vmk.expose(), INFO_VAULT_WRAP)?,
        index: hkdf_sha256_secret(&[], vmk.expose(), INFO_VAULT_INDEX)?,
    })
}
