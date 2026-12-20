//! @summary Vault PIN, unlock and subkey derivation with stored Argon2id parameters (SG:ENG-14).

use sg_proto::SgError;
use sg_proto::vault::{VAULT_KDF_SALT_LEN, VaultKdfBlob};
use zeroize::{Zeroize, Zeroizing};

use crate::argon2id::{Argon2idParams, argon2id_derive};
use crate::kdf::hkdf_sha256_key;
use crate::secret::SecretKey;
use crate::{KEY_LEN, SgResult};

/// HKDF info label for the Vault unlock key.
pub const VAULT_UNLOCK_INFO: &[u8] = b"Sargoshi/Vault/unlock/v1";
/// HKDF info label for the Vault database key (Vault SQLCipher key).
pub const VAULT_DB_INFO: &[u8] = b"Sargoshi/Vault/db/v1";
/// HKDF info label for the Vault file wrapping key.
pub const VAULT_WRAP_INFO: &[u8] = b"Sargoshi/Vault/wrap/v1";
/// HKDF info label for the Vault search index key.
pub const VAULT_INDEX_INFO: &[u8] = b"Sargoshi/Vault/index/v1";

/// Vault key purpose derived from the Vault master key.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum VaultSubkey {
    /// Database key (SQLCipher).
    Database,
    /// File wrapping key.
    Wrap,
    /// Search index key.
    Index,
}

impl VaultSubkey {
    /// Returns the HKDF info label for this purpose.
    #[must_use]
    pub const fn info(self) -> &'static [u8] {
        match self {
            Self::Database => VAULT_DB_INFO,
            Self::Wrap => VAULT_WRAP_INFO,
            Self::Index => VAULT_INDEX_INFO,
        }
    }
}

/// Generates a Vault key derivation blob with a random 16-byte salt and the
/// given Argon2id parameters (which must meet the OWASP minimum and ask for a
/// 32-byte output).
///
/// # Errors
/// Returns [`SgError::InvalidParameters`] for weak Argon2id parameters,
/// [`SgError::InvalidOutputLength`] when the output is not 32 bytes, or
/// [`SgError::RandomnessUnavailable`] when the salt cannot be read.
pub fn generate_vault_kdf_blob(params: Argon2idParams) -> SgResult<VaultKdfBlob> {
    params.validate()?;
    if params.output_len() != KEY_LEN {
        return Err(SgError::InvalidOutputLength);
    }
    let output_len =
        u32::try_from(params.output_len()).map_err(|_| SgError::InvalidOutputLength)?;
    let mut salt = [0_u8; VAULT_KDF_SALT_LEN];
    getrandom::fill(&mut salt).map_err(|_| SgError::RandomnessUnavailable)?;
    Ok(VaultKdfBlob::new(
        salt,
        params.m_cost_kib(),
        params.t_cost(),
        params.p_cost(),
        output_len,
    ))
}

/// Derives the 32-byte Vault PIN key with Argon2id using the salt and
/// parameters stored in the blob.
///
/// # Errors
/// Returns [`SgError::InvalidOutputLength`] when the blob asks for a non-32-byte
/// key, [`SgError::InvalidParameters`] for weak parameters, or
/// [`SgError::InvalidSaltLength`] for a short salt.
pub fn vault_pin_key(pin: &[u8], blob: &VaultKdfBlob) -> SgResult<SecretKey> {
    let output_len =
        usize::try_from(blob.output_len()).map_err(|_| SgError::InvalidOutputLength)?;
    if output_len != KEY_LEN {
        return Err(SgError::InvalidOutputLength);
    }
    let params = Argon2idParams::new(blob.m_cost_kib(), blob.t_cost(), blob.p_cost(), output_len);
    let mut out = [0_u8; KEY_LEN];
    argon2id_derive(pin, blob.salt(), params, &mut out)?;
    let key = SecretKey::from_bytes(out);
    out.zeroize();
    Ok(key)
}

/// Derives the Vault unlock key:
/// `HKDF-SHA256(salt = blob salt, ikm = K_pin || K_hw, info = "Sargoshi/Vault/unlock/v1")`.
///
/// # Errors
/// Returns [`SgError::InvalidKeyLength`] when `hw_key` is empty, or an HKDF
/// error.
pub fn vault_unlock_key(
    pin_key: &SecretKey,
    hw_key: &[u8],
    blob: &VaultKdfBlob,
) -> SgResult<SecretKey> {
    if hw_key.is_empty() {
        return Err(SgError::InvalidKeyLength);
    }
    let mut ikm = Zeroizing::new(Vec::with_capacity(KEY_LEN.saturating_add(hw_key.len())));
    ikm.extend_from_slice(pin_key.expose_secret());
    ikm.extend_from_slice(hw_key);
    hkdf_sha256_key(blob.salt(), ikm.as_slice(), VAULT_UNLOCK_INFO)
}

/// Runs PIN stretching and unlock-key derivation in one call.
///
/// # Errors
/// Returns the same errors as [`vault_pin_key`] and [`vault_unlock_key`].
pub fn vault_unlock_key_from_pin(
    pin: &[u8],
    hw_key: &[u8],
    blob: &VaultKdfBlob,
) -> SgResult<SecretKey> {
    let pin_key = vault_pin_key(pin, blob)?;
    vault_unlock_key(&pin_key, hw_key, blob)
}

/// Derives a purpose-specific Vault subkey from the Vault master key:
/// `HKDF-SHA256(salt = empty, ikm = vmk, info = purpose label)`.
///
/// # Errors
/// Returns an HKDF error if the fixed 32-byte output cannot be produced.
pub fn derive_vault_subkey(vmk: &SecretKey, purpose: VaultSubkey) -> SgResult<SecretKey> {
    hkdf_sha256_key(&[], vmk.expose_secret(), purpose.info())
}
