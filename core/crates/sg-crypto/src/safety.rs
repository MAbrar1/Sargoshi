//! @summary Safety number calculation (SHA-512 iterated 5,200 times) and verification QR payloads (SG:ENG-14).

use sg_proto::SgError;
use sg_proto::safety::{
    SAFETY_QR_IDENTITY_KEY_LEN, SAFETY_QR_MAX_ACCOUNT_ID_LEN, SafetyQrPayload, safety_qr_decode,
    safety_qr_encode,
};
use sha2::{Digest, Sha512};

use crate::SgResult;

/// Version byte mixed into every safety number digest.
pub const SAFETY_NUMBER_VERSION: u8 = 1;
/// Number of SHA-512 iterations per safety number half.
pub const SAFETY_NUMBER_ITERATIONS: u32 = 5_200;
/// Number of bytes taken from each side's final SHA-512 digest.
pub const SAFETY_DIGEST_BYTES: usize = 30;
/// Number of digits in a safety number (12 groups of 5).
pub const SAFETY_NUMBER_DIGITS: usize = 60;

/// One side of a safety number comparison: a stable account identifier and
/// the account identity Ed25519 public key.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SafetyNumberParty {
    account_id: Vec<u8>,
    identity_key: [u8; SAFETY_QR_IDENTITY_KEY_LEN],
}

impl SafetyNumberParty {
    /// Builds a party value.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedSafetyQr`] when the account identifier is
    /// empty or longer than 256 bytes.
    pub fn new(
        account_id: impl Into<Vec<u8>>,
        identity_key: [u8; SAFETY_QR_IDENTITY_KEY_LEN],
    ) -> SgResult<Self> {
        let account_id = account_id.into();
        if account_id.is_empty() || account_id.len() > SAFETY_QR_MAX_ACCOUNT_ID_LEN {
            return Err(SgError::MalformedSafetyQr);
        }
        Ok(Self {
            account_id,
            identity_key,
        })
    }

    /// Returns the stable account identifier bytes.
    #[must_use]
    pub fn account_id(&self) -> &[u8] {
        &self.account_id
    }

    /// Returns the account identity public key.
    #[must_use]
    pub const fn identity_key(&self) -> &[u8; SAFETY_QR_IDENTITY_KEY_LEN] {
        &self.identity_key
    }
}

fn safety_digest(party: &SafetyNumberParty) -> [u8; SAFETY_DIGEST_BYTES] {
    let mut hasher = Sha512::new();
    hasher.update([SAFETY_NUMBER_VERSION]);
    hasher.update(party.identity_key);
    hasher.update(&party.account_id);
    let mut block = [0_u8; 64];
    block.copy_from_slice(&hasher.finalize());
    for _ in 1..SAFETY_NUMBER_ITERATIONS {
        let next = Sha512::digest(block);
        block.copy_from_slice(&next);
    }
    let mut digest = [0_u8; SAFETY_DIGEST_BYTES];
    digest.copy_from_slice(&block[..SAFETY_DIGEST_BYTES]);
    digest
}

fn encode_half(digest: &[u8; SAFETY_DIGEST_BYTES]) -> [String; 6] {
    let mut groups: [String; 6] = std::array::from_fn(|_| String::new());
    for (index, chunk) in digest.as_chunks::<5>().0.iter().enumerate() {
        let mut padded = [0_u8; 8];
        padded[3..].copy_from_slice(chunk);
        let value = u64::from_be_bytes(padded) % 100_000;
        if let Some(slot) = groups.get_mut(index) {
            *slot = format!("{value:05}");
        }
    }
    groups
}

/// Computes the 12-group, 60-digit safety number for two parties.
///
/// Each side's digest is `SHA-512` iterated 5,200 times over
/// `version || identity public key || account identifier`; the first 30 bytes
/// are split into six 5-byte big-endian chunks modulo 100,000. The two halves
/// are ordered by digest byte comparison, so both sides see the same number.
///
#[must_use]
pub fn safety_number(local: &SafetyNumberParty, remote: &SafetyNumberParty) -> String {
    let local_digest = safety_digest(local);
    let remote_digest = safety_digest(remote);
    let (first, second) = if local_digest <= remote_digest {
        (local_digest, remote_digest)
    } else {
        (remote_digest, local_digest)
    };
    let first_groups = encode_half(&first);
    let second_groups = encode_half(&second);
    let mut parts = Vec::with_capacity(12);
    for group in first_groups.into_iter().chain(second_groups) {
        parts.push(group);
    }
    parts.join(" ")
}

/// Encodes one party as a scannable verification QR payload.
///
/// # Errors
/// Returns [`SgError::MalformedSafetyQr`] if the party is invalid.
pub fn safety_qr_payload(party: &SafetyNumberParty) -> SgResult<String> {
    let payload = SafetyQrPayload::new(party.account_id.clone(), party.identity_key)?;
    safety_qr_encode(&payload)
}

/// Parses a scanned verification QR payload into a party.
///
/// # Errors
/// Returns [`SgError::MalformedSafetyQr`] for an invalid payload.
pub fn safety_party_from_qr(payload: &str) -> SgResult<SafetyNumberParty> {
    let decoded = safety_qr_decode(payload)?;
    SafetyNumberParty::new(decoded.account_id, decoded.identity_key)
}
