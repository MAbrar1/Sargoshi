//! Safety numbers: 60 digits in 12 groups of 5 that two people compare (or scan as a QR code)
//! to confirm they talk to each other and not to someone in the middle.
//!
//! Definition (docs/architecture/PROTOCOL.md section 9):
//! ```text
//! half(identity) = first 30 bytes of H_5200, where
//!   H_1 = SHA-512(version || identity_public(32) || len(account_id) as u16 BE || account_id)
//!   H_i = SHA-512(H_{i-1} || identity_public(32))      for i = 2 .. 5200
//! digits(half)   = for each 5-byte chunk: (chunk as a big-endian integer) mod 100,000, as 5 digits
//! safety number  = digits(smaller half) || digits(larger half)     (halves ordered by byte comparison)
//! ```
//! Both people compute the same number because the order of the two halves does not depend on
//! who is "local". `identity_public` is the account's Ed25519 identity key, which certifies the
//! X25519 identity key, so the number changes whenever either key is replaced. Exact Signal
//! compatibility is not a goal (Prompt B).

use sg_common::constants::{
    MAX_ACCOUNT_ID_BYTES, SAFETY_NUMBER_GROUP_DIGITS, SAFETY_NUMBER_HALF_BYTES,
    SAFETY_NUMBER_ITERATIONS, SAFETY_NUMBER_QR_LEN, SAFETY_NUMBER_VERSION,
};
use sha2::{Digest, Sha512};
use subtle::ConstantTimeEq;

use crate::error::CryptoError;

/// One side of a safety number: an account's identity key and stable identifier.
#[derive(Debug, Clone, Copy)]
pub struct SafetyIdentity<'a> {
    /// The Ed25519 identity (signing) public key.
    pub identity_public: &'a [u8; 32],
    /// The stable account identifier (it does not change when the username does).
    pub account_id: &'a [u8],
}

/// A computed safety number. It contains no secrets.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SafetyNumber {
    first: [u8; SAFETY_NUMBER_HALF_BYTES],
    second: [u8; SAFETY_NUMBER_HALF_BYTES],
}

impl SafetyNumber {
    /// Compute the safety number of a conversation between two identities.
    ///
    /// # Errors
    /// [`CryptoError::InvalidLength`] if an account identifier is longer than 512 bytes.
    pub fn compute(
        local: &SafetyIdentity<'_>,
        remote: &SafetyIdentity<'_>,
    ) -> Result<Self, CryptoError> {
        let a = half(local)?;
        let b = half(remote)?;
        Ok(if a <= b {
            Self {
                first: a,
                second: b,
            }
        } else {
            Self {
                first: b,
                second: a,
            }
        })
    }

    /// The 60 digits without separators.
    #[must_use]
    pub fn digits(&self) -> String {
        let mut out =
            String::with_capacity(2 * SAFETY_NUMBER_HALF_BYTES / 5 * SAFETY_NUMBER_GROUP_DIGITS);
        out.push_str(&encode_half(&self.first));
        out.push_str(&encode_half(&self.second));
        out
    }

    /// The 12 groups of 5 digits.
    #[must_use]
    pub fn groups(&self) -> Vec<String> {
        let digits = self.digits();
        digits
            .as_bytes()
            .chunks(SAFETY_NUMBER_GROUP_DIGITS)
            .map(|chunk| String::from_utf8_lossy(chunk).into_owned())
            .collect()
    }

    /// The number as shown to people: 12 groups of 5 digits separated by spaces.
    #[must_use]
    pub fn display(&self) -> String {
        self.groups().join(" ")
    }

    /// The bytes for the QR code: `version || first half || second half`.
    #[must_use]
    pub fn qr_payload(&self) -> [u8; SAFETY_NUMBER_QR_LEN] {
        let mut out = [0u8; SAFETY_NUMBER_QR_LEN];
        out.iter_mut()
            .zip(
                core::iter::once(&SAFETY_NUMBER_VERSION)
                    .chain(&self.first)
                    .chain(&self.second),
            )
            .for_each(|(o, b)| *o = *b);
        out
    }

    /// Whether a scanned QR payload equals this safety number (compared in constant time).
    #[must_use]
    pub fn matches_qr_payload(&self, scanned: &[u8]) -> bool {
        scanned.len() == SAFETY_NUMBER_QR_LEN
            && bool::from(self.qr_payload().as_slice().ct_eq(scanned))
    }
}

fn half(identity: &SafetyIdentity<'_>) -> Result<[u8; SAFETY_NUMBER_HALF_BYTES], CryptoError> {
    if identity.account_id.len() > MAX_ACCOUNT_ID_BYTES {
        return Err(CryptoError::InvalidLength);
    }
    let id_len =
        u16::try_from(identity.account_id.len()).map_err(|_| CryptoError::InvalidLength)?;
    let mut hasher = Sha512::new();
    hasher.update([SAFETY_NUMBER_VERSION]);
    hasher.update(identity.identity_public);
    hasher.update(id_len.to_be_bytes());
    hasher.update(identity.account_id);
    let mut digest = hasher.finalize();
    for _ in 1..SAFETY_NUMBER_ITERATIONS {
        let mut hasher = Sha512::new();
        hasher.update(digest);
        hasher.update(identity.identity_public);
        digest = hasher.finalize();
    }
    let kept = digest
        .as_slice()
        .get(..SAFETY_NUMBER_HALF_BYTES)
        .ok_or(CryptoError::InvalidLength)?;
    <[u8; SAFETY_NUMBER_HALF_BYTES]>::try_from(kept).map_err(|_| CryptoError::InvalidLength)
}

fn encode_half(half: &[u8; SAFETY_NUMBER_HALF_BYTES]) -> String {
    half.as_chunks::<5>()
        .0
        .iter()
        .map(|chunk| {
            let value = chunk
                .iter()
                .fold(0u64, |acc, byte| (acc << 8) | u64::from(*byte));
            format!("{:05}", value % 100_000)
        })
        .collect()
}
