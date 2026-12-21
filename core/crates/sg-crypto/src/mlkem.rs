//! @summary ML-KEM-768 key encapsulation wrapper over the RustCrypto ml-kem crate (SG:ENG-12).

use ml_kem::ml_kem_768::{
    DecapsulationKey as MlKem768DecapsulationKeyInner,
    EncapsulationKey as MlKem768EncapsulationKeyInner,
};
use ml_kem::{B32, Decapsulate, KeyExport, Seed, TryKeyInit};
use sg_proto::SgError;
use zeroize::{Zeroize, Zeroizing};

use crate::SgResult;
use crate::secret::SecretKey;

/// Length of an ML-KEM-768 encapsulation key in bytes.
pub const ML_KEM_768_ENCAPSULATION_KEY_LEN: usize = 1184;
/// Length of an ML-KEM-768 ciphertext in bytes.
pub const ML_KEM_768_CIPHERTEXT_LEN: usize = 1088;
/// Length of the ML-KEM-768 shared secret in bytes.
pub const ML_KEM_768_SHARED_SECRET_LEN: usize = 32;
/// Length of an ML-KEM-768 decapsulation seed (d || z) in bytes.
pub const ML_KEM_768_SEED_LEN: usize = 64;

fn random_array<const N: usize>() -> SgResult<[u8; N]> {
    let mut bytes = [0_u8; N];
    getrandom::fill(&mut bytes).map_err(|_| SgError::RandomnessUnavailable)?;
    Ok(bytes)
}

/// An ML-KEM-768 decapsulation key. It zeroizes on drop through the `ml-kem`
/// `zeroize` feature and deliberately has no `Debug`.
pub struct MlKem768DecapsulationKey {
    inner: MlKem768DecapsulationKeyInner,
    seed: Zeroizing<[u8; ML_KEM_768_SEED_LEN]>,
}

impl MlKem768DecapsulationKey {
    /// Generates a new ML-KEM-768 key pair from the operating system random
    /// source.
    ///
    /// # Errors
    /// Returns [`SgError::RandomnessUnavailable`] when the random source fails.
    pub fn generate() -> SgResult<Self> {
        let mut seed = random_array::<ML_KEM_768_SEED_LEN>()?;
        let result = Self::from_seed(seed);
        seed.zeroize();
        Ok(result)
    }

    /// Builds a decapsulation key deterministically from a 64-byte FIPS 203
    /// seed (`d || z`). The local seed copy is cleared.
    #[must_use]
    pub fn from_seed(mut seed: [u8; ML_KEM_768_SEED_LEN]) -> Self {
        let seed_array = Seed::from(seed);
        let stored_seed = Zeroizing::new(seed);
        seed.zeroize();
        Self {
            inner: MlKem768DecapsulationKeyInner::from_seed(seed_array),
            seed: stored_seed,
        }
    }

    /// Exports the 64-byte FIPS 203 seed (`d || z`) for encrypted persistence.
    /// The returned buffer zeroizes on drop.
    #[must_use]
    pub fn to_seed(&self) -> Zeroizing<[u8; ML_KEM_768_SEED_LEN]> {
        Zeroizing::new(*self.seed)
    }

    /// Returns the matching ML-KEM-768 encapsulation key bytes.
    #[must_use]
    pub fn encapsulation_key_bytes(&self) -> [u8; ML_KEM_768_ENCAPSULATION_KEY_LEN] {
        let bytes = self.inner.encapsulation_key().to_bytes();
        let mut out = [0_u8; ML_KEM_768_ENCAPSULATION_KEY_LEN];
        out.copy_from_slice(bytes.as_slice());
        out
    }

    /// Decapsulates a ciphertext into a 32-byte shared secret.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when the ciphertext length is
    /// wrong. A tampered ciphertext of the right length is implicitly rejected
    /// by ML-KEM and yields a different secret, not an error.
    pub fn decapsulate(&self, ciphertext: &[u8; ML_KEM_768_CIPHERTEXT_LEN]) -> SgResult<SecretKey> {
        let mut shared = self
            .inner
            .decapsulate_slice(ciphertext)
            .map_err(|_| SgError::InvalidParameters)?;
        let mut bytes = [0_u8; ML_KEM_768_SHARED_SECRET_LEN];
        bytes.copy_from_slice(shared.as_slice());
        shared.as_mut_slice().zeroize();
        let secret = SecretKey::from_bytes(bytes);
        bytes.zeroize();
        Ok(secret)
    }
}

/// Validates an ML-KEM-768 encapsulation key encoding (FIPS 203 modulus and
/// length checks) without encapsulating.
///
/// # Errors
/// Returns [`SgError::InvalidPublicKey`] when the encoding is not a valid
/// encapsulation key.
pub fn ml_kem768_validate_encapsulation_key(
    encapsulation_key: &[u8; ML_KEM_768_ENCAPSULATION_KEY_LEN],
) -> SgResult<()> {
    MlKem768EncapsulationKeyInner::new_from_slice(&encapsulation_key[..])
        .map(|_| ())
        .map_err(|_| SgError::InvalidPublicKey)
}

/// Encapsulates a fresh secret to an ML-KEM-768 encapsulation key.
///
/// The 32-byte encapsulation randomness comes from the operating system random
/// source through the pinned `getrandom` crate, and is cleared after use.
///
/// # Errors
/// Returns [`SgError::InvalidPublicKey`] when the encapsulation key fails the
/// FIPS 203 encoding check, or [`SgError::RandomnessUnavailable`] when the
/// random source fails.
pub fn ml_kem768_encapsulate(
    encapsulation_key: &[u8; ML_KEM_768_ENCAPSULATION_KEY_LEN],
) -> SgResult<([u8; ML_KEM_768_CIPHERTEXT_LEN], SecretKey)> {
    let key = MlKem768EncapsulationKeyInner::new_from_slice(&encapsulation_key[..])
        .map_err(|_| SgError::InvalidPublicKey)?;
    let mut randomness = random_array::<32>()?;
    let mut m_array = B32::from(randomness);
    randomness.zeroize();
    let (ciphertext_array, mut shared_array) = key.encapsulate_deterministic(&m_array);
    m_array.as_mut_slice().zeroize();

    let mut ciphertext = [0_u8; ML_KEM_768_CIPHERTEXT_LEN];
    ciphertext.copy_from_slice(ciphertext_array.as_slice());
    let mut shared_bytes = [0_u8; ML_KEM_768_SHARED_SECRET_LEN];
    shared_bytes.copy_from_slice(shared_array.as_slice());
    shared_array.as_mut_slice().zeroize();
    let secret = SecretKey::from_bytes(shared_bytes);
    shared_bytes.zeroize();
    Ok((ciphertext, secret))
}
