//! Argon2id for PINs and passphrases, with parameters that are validated on every use and
//! stored in the blob next to the salt, so they can be raised later without a format change.
//!
//! Policy (Prompt B, Prompt C): never below the OWASP minimum (19 MiB, 2 iterations, 1 lane),
//! never above a ceiling that stops a corrupted blob from making a phone allocate without
//! bound; a PIN has at least 6 digits and a passphrase at least 8 characters. Secrets are
//! normalized to Unicode NFKD before hashing so that the same typed text derives the same key on
//! every phone and keyboard.

use argon2::{Algorithm, Argon2, Params, Version};
use sg_common::constants::{
    ARGON2_MAX_ITERATIONS, ARGON2_MAX_MEMORY_KIB, ARGON2_MAX_PARALLELISM, ARGON2_MIN_ITERATIONS,
    ARGON2_MIN_MEMORY_KIB, ARGON2_MIN_PARALLELISM, ARGON2_OUTPUT_LEN, ARGON2_SALT_LEN,
    KDF_BLOB_LEN, MIN_PASSPHRASE_CHARS, MIN_PIN_DIGITS,
};
use sg_common::{PROTOCOL_VERSION, check_version};
use unicode_normalization::UnicodeNormalization;
use zeroize::{Zeroize, Zeroizing};

use crate::error::CryptoError;
use crate::rng::random_array;
use crate::secret::SecretBytes;

/// Argon2id cost parameters, always within the allowed range.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Argon2Params {
    memory_kib: u32,
    iterations: u32,
    parallelism: u32,
}

impl Argon2Params {
    /// The lowest configuration Sargoshi accepts (OWASP: 19 MiB, 2 iterations, 1 lane). Real
    /// parameters must be benchmarked on a mid-range phone for 250 to 500 ms and are never lower.
    pub const OWASP_MINIMUM: Self = Self {
        memory_kib: ARGON2_MIN_MEMORY_KIB,
        iterations: ARGON2_MIN_ITERATIONS,
        parallelism: ARGON2_MIN_PARALLELISM,
    };

    /// Validate and build parameters.
    ///
    /// # Errors
    /// [`CryptoError::InvalidKdfParameters`] if any value is below the OWASP minimum or above the
    /// ceiling (256 MiB, 16 iterations, 4 lanes).
    pub fn new(memory_kib: u32, iterations: u32, parallelism: u32) -> Result<Self, CryptoError> {
        let ok = (ARGON2_MIN_MEMORY_KIB..=ARGON2_MAX_MEMORY_KIB).contains(&memory_kib)
            && (ARGON2_MIN_ITERATIONS..=ARGON2_MAX_ITERATIONS).contains(&iterations)
            && (ARGON2_MIN_PARALLELISM..=ARGON2_MAX_PARALLELISM).contains(&parallelism);
        if ok {
            Ok(Self {
                memory_kib,
                iterations,
                parallelism,
            })
        } else {
            Err(CryptoError::InvalidKdfParameters)
        }
    }

    /// Memory cost in KiB.
    #[must_use]
    pub const fn memory_kib(&self) -> u32 {
        self.memory_kib
    }

    /// Number of iterations.
    #[must_use]
    pub const fn iterations(&self) -> u32 {
        self.iterations
    }

    /// Number of lanes.
    #[must_use]
    pub const fn parallelism(&self) -> u32 {
        self.parallelism
    }
}

/// The stored side of a password-derived key: parameters and salt. Not secret.
/// Serialized as `version || memory_kib(u32) || iterations(u32) || parallelism(u32) || salt(16)`.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct KdfBlob {
    params: Argon2Params,
    salt: [u8; ARGON2_SALT_LEN],
}

impl KdfBlob {
    /// A fresh blob with a random 16-byte salt.
    ///
    /// # Errors
    /// [`CryptoError::RandomFailure`] if randomness is unavailable.
    pub fn generate(params: Argon2Params) -> Result<Self, CryptoError> {
        Ok(Self {
            params,
            salt: random_array()?,
        })
    }

    /// A blob with a caller-supplied salt.
    #[must_use]
    pub const fn new(params: Argon2Params, salt: [u8; ARGON2_SALT_LEN]) -> Self {
        Self { params, salt }
    }

    /// The parameters.
    #[must_use]
    pub const fn params(&self) -> &Argon2Params {
        &self.params
    }

    /// The salt.
    #[must_use]
    pub const fn salt(&self) -> &[u8; ARGON2_SALT_LEN] {
        &self.salt
    }

    /// Serialize to 29 bytes.
    #[must_use]
    pub fn to_bytes(&self) -> [u8; KDF_BLOB_LEN] {
        let mut out = [0u8; KDF_BLOB_LEN];
        out.iter_mut()
            .zip(
                core::iter::once(&PROTOCOL_VERSION)
                    .chain(&self.params.memory_kib.to_be_bytes())
                    .chain(&self.params.iterations.to_be_bytes())
                    .chain(&self.params.parallelism.to_be_bytes())
                    .chain(&self.salt),
            )
            .for_each(|(o, b)| *o = *b);
        out
    }

    /// Parse and validate a stored blob.
    ///
    /// # Errors
    /// [`CryptoError::UnsupportedVersion`] for an unknown version and
    /// [`CryptoError::InvalidKdfParameters`] for a wrong length or out-of-range parameters.
    pub fn from_bytes(bytes: &[u8]) -> Result<Self, CryptoError> {
        if bytes.len() != KDF_BLOB_LEN {
            return Err(CryptoError::InvalidKdfParameters);
        }
        let (version, rest) = bytes
            .split_first()
            .ok_or(CryptoError::InvalidKdfParameters)?;
        check_version(*version).map_err(|_| CryptoError::UnsupportedVersion)?;
        let (m, rest) = rest
            .split_first_chunk::<4>()
            .ok_or(CryptoError::InvalidKdfParameters)?;
        let (t, rest) = rest
            .split_first_chunk::<4>()
            .ok_or(CryptoError::InvalidKdfParameters)?;
        let (p, salt) = rest
            .split_first_chunk::<4>()
            .ok_or(CryptoError::InvalidKdfParameters)?;
        let salt = <[u8; ARGON2_SALT_LEN]>::try_from(salt)
            .map_err(|_| CryptoError::InvalidKdfParameters)?;
        let params = Argon2Params::new(
            u32::from_be_bytes(*m),
            u32::from_be_bytes(*t),
            u32::from_be_bytes(*p),
        )?;
        Ok(Self { params, salt })
    }
}

/// What kind of secret a person chose.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SecretKind {
    /// Digits only, at least 6.
    Pin,
    /// Anything else, at least 8 characters.
    Passphrase,
}

/// Enforce the Vault secret policy: a PIN (digits only) needs at least 6 digits and a
/// passphrase at least 8 characters.
///
/// # Errors
/// [`CryptoError::WeakSecret`] if the secret is too short for its kind.
pub fn check_secret_strength(secret: &str) -> Result<SecretKind, CryptoError> {
    if secret.chars().all(|c| c.is_ascii_digit()) {
        if secret.len() >= MIN_PIN_DIGITS {
            Ok(SecretKind::Pin)
        } else {
            Err(CryptoError::WeakSecret)
        }
    } else if secret.chars().count() >= MIN_PASSPHRASE_CHARS {
        Ok(SecretKind::Passphrase)
    } else {
        Err(CryptoError::WeakSecret)
    }
}

/// Enforce the policy for a recovery passphrase: at least 8 characters, digits or not.
///
/// # Errors
/// [`CryptoError::WeakSecret`] if it is shorter.
pub fn check_passphrase_strength(passphrase: &str) -> Result<(), CryptoError> {
    if passphrase.chars().count() >= MIN_PASSPHRASE_CHARS {
        Ok(())
    } else {
        Err(CryptoError::WeakSecret)
    }
}

fn normalize(secret: &str) -> Zeroizing<String> {
    Zeroizing::new(secret.nfkd().collect())
}

fn derive(
    password: &[u8],
    salt: &[u8],
    memory_kib: u32,
    iterations: u32,
    parallelism: u32,
) -> Result<SecretBytes<ARGON2_OUTPUT_LEN>, CryptoError> {
    let params = Params::new(memory_kib, iterations, parallelism, Some(ARGON2_OUTPUT_LEN))
        .map_err(|_| CryptoError::InvalidKdfParameters)?;
    let mut out = [0u8; ARGON2_OUTPUT_LEN];
    let result = Argon2::new(Algorithm::Argon2id, Version::V0x13, params)
        .hash_password_into(password, salt, &mut out)
        .map_err(|_| CryptoError::InvalidKdfParameters);
    let secret = SecretBytes::new(out);
    out.zeroize();
    result.map(|()| secret)
}

/// Derive a 32-byte key from a PIN or passphrase with Argon2id under the stored parameters.
/// The secret must satisfy [`check_secret_strength`] and is normalized to NFKD first.
///
/// # Errors
/// [`CryptoError::WeakSecret`] or [`CryptoError::InvalidKdfParameters`].
pub fn derive_pin_key(
    secret: &str,
    kdf: &KdfBlob,
) -> Result<SecretBytes<ARGON2_OUTPUT_LEN>, CryptoError> {
    check_secret_strength(secret)?;
    stretch(secret, kdf)
}

/// Stretch an already policy-checked secret (normalize, then Argon2id).
pub(crate) fn stretch(
    secret: &str,
    kdf: &KdfBlob,
) -> Result<SecretBytes<ARGON2_OUTPUT_LEN>, CryptoError> {
    let normalized = normalize(secret);
    derive(
        normalized.as_bytes(),
        kdf.salt(),
        kdf.params().memory_kib(),
        kdf.params().iterations(),
        kdf.params().parallelism(),
    )
}

/// Argon2id with unchecked parameters and any salt of at least 8 bytes, so published test
/// vectors (which use small memory costs) can be reproduced. Never enable in an app build.
///
/// # Errors
/// [`CryptoError::InvalidKdfParameters`] if the library rejects the inputs.
#[cfg(feature = "deterministic-kat")]
pub fn argon2id_unchecked(
    password: &[u8],
    salt: &[u8],
    memory_kib: u32,
    iterations: u32,
    parallelism: u32,
) -> Result<SecretBytes<ARGON2_OUTPUT_LEN>, CryptoError> {
    derive(password, salt, memory_kib, iterations, parallelism)
}
