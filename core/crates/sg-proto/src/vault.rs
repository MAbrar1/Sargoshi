//! @summary Vault key derivation blob (v1) with stored Argon2id parameters (SG:ENG-14).

use crate::SgError;

/// Magic bytes of a Vault key derivation blob.
pub const VAULT_KDF_MAGIC: [u8; 4] = *b"SGVK";
/// Current Vault key derivation blob format version.
pub const VAULT_KDF_VERSION: u8 = 1;
/// Fixed salt length in the Vault key derivation blob.
pub const VAULT_KDF_SALT_LEN: usize = 16;
/// Fixed encoded size: magic 4 + version 1 + salt 16 + four u32 fields.
pub const VAULT_KDF_BLOB_LEN: usize = 4 + 1 + VAULT_KDF_SALT_LEN + 16;

/// Stored Argon2id parameters and salt for Vault PIN key derivation.
///
/// The blob is public metadata. It holds no key material, so it can be stored
/// beside the wrapped Vault key and parsed again on another device.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct VaultKdfBlob {
    salt: [u8; VAULT_KDF_SALT_LEN],
    m_cost_kib: u32,
    t_cost: u32,
    p_cost: u32,
    output_len: u32,
}

impl VaultKdfBlob {
    /// Builds a Vault key derivation blob from its fields.
    #[must_use]
    pub const fn new(
        salt: [u8; VAULT_KDF_SALT_LEN],
        m_cost_kib: u32,
        t_cost: u32,
        p_cost: u32,
        output_len: u32,
    ) -> Self {
        Self {
            salt,
            m_cost_kib,
            t_cost,
            p_cost,
            output_len,
        }
    }

    /// Returns the 16-byte Argon2id salt.
    #[must_use]
    pub const fn salt(&self) -> &[u8; VAULT_KDF_SALT_LEN] {
        &self.salt
    }

    /// Returns the Argon2id memory cost in KiB.
    #[must_use]
    pub const fn m_cost_kib(&self) -> u32 {
        self.m_cost_kib
    }

    /// Returns the Argon2id time cost.
    #[must_use]
    pub const fn t_cost(&self) -> u32 {
        self.t_cost
    }

    /// Returns the Argon2id parallelism.
    #[must_use]
    pub const fn p_cost(&self) -> u32 {
        self.p_cost
    }

    /// Returns the derived output length in bytes.
    #[must_use]
    pub const fn output_len(&self) -> u32 {
        self.output_len
    }

    /// Encodes the blob in its fixed 37-byte big-endian layout.
    #[must_use]
    pub fn encode(&self) -> Vec<u8> {
        let mut out = Vec::with_capacity(VAULT_KDF_BLOB_LEN);
        out.extend_from_slice(&VAULT_KDF_MAGIC);
        out.push(VAULT_KDF_VERSION);
        out.extend_from_slice(&self.salt);
        out.extend_from_slice(&self.m_cost_kib.to_be_bytes());
        out.extend_from_slice(&self.t_cost.to_be_bytes());
        out.extend_from_slice(&self.p_cost.to_be_bytes());
        out.extend_from_slice(&self.output_len.to_be_bytes());
        out
    }

    /// Parses a Vault key derivation blob with strict magic, version, length
    /// and trailing-byte checks.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedVaultBlob`] for any framing mismatch.
    pub fn decode(bytes: &[u8]) -> Result<Self, SgError> {
        if bytes.len() != VAULT_KDF_BLOB_LEN {
            return Err(SgError::MalformedVaultBlob);
        }
        let magic: [u8; 4] = bytes
            .get(..4)
            .ok_or(SgError::MalformedVaultBlob)?
            .try_into()
            .map_err(|_| SgError::MalformedVaultBlob)?;
        if magic != VAULT_KDF_MAGIC {
            return Err(SgError::MalformedVaultBlob);
        }
        let version = *bytes.get(4).ok_or(SgError::MalformedVaultBlob)?;
        if version != VAULT_KDF_VERSION {
            return Err(SgError::MalformedVaultBlob);
        }
        let salt: [u8; VAULT_KDF_SALT_LEN] = bytes
            .get(5..5 + VAULT_KDF_SALT_LEN)
            .ok_or(SgError::MalformedVaultBlob)?
            .try_into()
            .map_err(|_| SgError::MalformedVaultBlob)?;
        let m_cost_kib = read_u32(bytes, 21)?;
        let t_cost = read_u32(bytes, 25)?;
        let p_cost = read_u32(bytes, 29)?;
        let output_len = read_u32(bytes, 33)?;
        Ok(Self {
            salt,
            m_cost_kib,
            t_cost,
            p_cost,
            output_len,
        })
    }
}

fn read_u32(bytes: &[u8], start: usize) -> Result<u32, SgError> {
    let end = start.checked_add(4).ok_or(SgError::MalformedVaultBlob)?;
    let slice = bytes.get(start..end).ok_or(SgError::MalformedVaultBlob)?;
    let array: [u8; 4] = slice.try_into().map_err(|_| SgError::MalformedVaultBlob)?;
    Ok(u32::from_be_bytes(array))
}
