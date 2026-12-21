//! @summary Username policy, reserved names, key bundle wire types and Argon2id registration lock helpers (SG:ENG-19).
use argon2::{Algorithm, Argon2, Params, Version};
use base64::Engine;
use base64::engine::general_purpose::STANDARD;
use serde::{Deserialize, Serialize};
use zeroize::Zeroizing;

use crate::crypto::constant_time_eq;
use crate::error::AuthError;

/// Exact username lookup limit per authenticated account per minute.
pub const USERNAME_LOOKUP_PER_MINUTE: i64 = 30;
/// Maximum one-time prekeys accepted in one device bundle upload.
pub const MAX_ONE_TIME_PREKEYS: usize = 100;
/// Minimum Argon2id hash length for a registration lock PIN in ASCII digits.
pub const REGISTRATION_LOCK_PIN_MIN_LEN: usize = 6;
/// Maximum registration lock PIN length in ASCII digits.
pub const REGISTRATION_LOCK_PIN_MAX_LEN: usize = 12;
/// Maximum registration lock PIN checks per account per hour.
pub const REGISTRATION_LOCK_CHECKS_PER_HOUR: i64 = 10;

/// Argon2id salt length for registration lock PIN hashes.
pub const REGISTRATION_LOCK_SALT_LEN: usize = 16;
/// Argon2id output length for registration lock PIN hashes.
pub const REGISTRATION_LOCK_HASH_LEN: usize = 32;
/// OWASP minimum Argon2id memory cost in KiB.
const ARGON2_M_COST_KIB: u32 = 19 * 1024;
/// OWASP minimum Argon2id time cost.
const ARGON2_T_COST: u32 = 2;
/// OWASP minimum Argon2id parallelism.
const ARGON2_P_COST: u32 = 1;

/// Usernames reserved for the service and support; they cannot be registered or looked up.
pub const RESERVED_USERNAMES: &[&str] = &[
    "admin",
    "administrator",
    "api",
    "app",
    "billing",
    "blog",
    "contact",
    "help",
    "info",
    "legal",
    "mail",
    "moderator",
    "news",
    "no_reply",
    "noreply",
    "official",
    "privacy",
    "root",
    "sargoshi",
    "security",
    "staff",
    "status",
    "support",
    "system",
    "team",
    "terms",
    "test",
    "webmaster",
    "www",
];

/// Validates a username and rejects reserved names.
///
/// Usernames are 3 to 32 ASCII characters, start with a lowercase letter,
/// and contain only lowercase letters, digits and underscore. Uniqueness is
/// enforced by the case-insensitive `citext` column in PostgreSQL.
///
/// # Errors
/// Returns [`AuthError::UsernameReserved`] for a reserved name and
/// [`AuthError::InvalidUsername`] for any other invalid shape.
pub fn validate_username(raw: &str) -> Result<String, AuthError> {
    let bytes = raw.as_bytes();
    if !(3..=32).contains(&bytes.len()) {
        return Err(AuthError::InvalidUsername);
    }
    let Some(first) = bytes.first() else {
        return Err(AuthError::InvalidUsername);
    };
    if !first.is_ascii_lowercase() {
        return Err(AuthError::InvalidUsername);
    }
    if !bytes
        .iter()
        .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit() || *byte == b'_')
    {
        return Err(AuthError::InvalidUsername);
    }
    if RESERVED_USERNAMES.contains(&raw) || raw.starts_with("sargoshi_") {
        return Err(AuthError::UsernameReserved);
    }
    Ok(raw.to_owned())
}

/// Returns whether a raw string is a syntactically valid username.
#[must_use]
pub fn username_lookup_shape_ok(raw: &str) -> bool {
    validate_username(raw).is_ok()
}

/// Validates a registration lock PIN as 6 to 12 ASCII digits.
///
/// # Errors
/// Returns [`AuthError::InvalidRegistrationLockPinShape`] for any other shape.
pub fn validate_registration_lock_pin(raw: &str) -> Result<Zeroizing<String>, AuthError> {
    if (REGISTRATION_LOCK_PIN_MIN_LEN..=REGISTRATION_LOCK_PIN_MAX_LEN).contains(&raw.len())
        && raw.bytes().all(|byte| byte.is_ascii_digit())
    {
        Ok(Zeroizing::new(raw.to_owned()))
    } else {
        Err(AuthError::InvalidRegistrationLockPinShape)
    }
}

/// Hashes a registration lock PIN with Argon2id v1.3 and a fresh random salt.
///
/// # Errors
/// Returns [`AuthError::RandomnessUnavailable`] if the OS random source fails
/// or [`AuthError::InvalidConfig`] if the fixed parameters are rejected.
pub fn hash_registration_lock_pin(
    pin: &str,
) -> Result<
    (
        [u8; REGISTRATION_LOCK_SALT_LEN],
        [u8; REGISTRATION_LOCK_HASH_LEN],
    ),
    AuthError,
> {
    let salt = crate::crypto::random_bytes::<REGISTRATION_LOCK_SALT_LEN>()?;
    let mut output = [0_u8; REGISTRATION_LOCK_HASH_LEN];
    let params = Params::new(
        ARGON2_M_COST_KIB,
        ARGON2_T_COST,
        ARGON2_P_COST,
        Some(output.len()),
    )
    .map_err(|_| AuthError::InvalidConfig("registration_lock_argon2"))?;
    let context = Argon2::new(Algorithm::Argon2id, Version::V0x13, params);
    context
        .hash_password_into(pin.as_bytes(), &salt, &mut output)
        .map_err(|_| AuthError::InvalidConfig("registration_lock_argon2"))?;
    Ok((salt, output))
}

/// Verifies a registration lock PIN against a stored salt and Argon2id hash in constant time.
///
/// # Errors
/// Returns [`AuthError::InvalidConfig`] if the stored hash length or parameters are unusable.
pub fn verify_registration_lock_pin(
    pin: &str,
    salt: &[u8],
    expected: &[u8],
) -> Result<bool, AuthError> {
    if salt.len() != REGISTRATION_LOCK_SALT_LEN || expected.len() != REGISTRATION_LOCK_HASH_LEN {
        return Err(AuthError::InvalidConfig("registration_lock_argon2"));
    }
    let mut output = [0_u8; REGISTRATION_LOCK_HASH_LEN];
    let params = Params::new(
        ARGON2_M_COST_KIB,
        ARGON2_T_COST,
        ARGON2_P_COST,
        Some(output.len()),
    )
    .map_err(|_| AuthError::InvalidConfig("registration_lock_argon2"))?;
    let context = Argon2::new(Algorithm::Argon2id, Version::V0x13, params);
    context
        .hash_password_into(pin.as_bytes(), salt, &mut output)
        .map_err(|_| AuthError::InvalidConfig("registration_lock_argon2"))?;
    Ok(constant_time_eq(&output, expected))
}

fn decode_exact(encoded: &str, expected_len: usize) -> Result<Vec<u8>, AuthError> {
    let bytes = STANDARD
        .decode(encoded)
        .map_err(|_| AuthError::InvalidKeyBundle)?;
    if bytes.len() != expected_len {
        return Err(AuthError::InvalidKeyBundle);
    }
    Ok(bytes)
}

/// Public identity keys for a device bundle. Base64 fields must decode to fixed lengths.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct IdentityKeyJson {
    /// Ed25519 identity signing public key, 32 bytes.
    pub signing_pub: String,
    /// X25519 identity DH public key, 32 bytes.
    pub dh_pub: String,
    /// Ed25519 signature over the identity DH key, 64 bytes.
    pub dh_sig: String,
}

/// Signed prekey fields in a device bundle. Base64 fields must decode to fixed lengths.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct SignedPreKeyJson {
    /// Publisher-chosen prekey id.
    pub id: u32,
    /// X25519 signed prekey public key, 32 bytes.
    pub public_key: String,
    /// Publisher creation time in Unix seconds.
    pub created_at: i64,
    /// Ed25519 signature over the signed prekey, 64 bytes.
    pub signature: String,
}

/// Post-quantum signed prekey fields in a device bundle.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct PqPreKeyJson {
    /// Publisher-chosen prekey id.
    pub id: u32,
    /// ML-KEM-768 encapsulation key, 1,184 bytes.
    pub ek: String,
    /// Ed25519 signature over the encapsulation key, 64 bytes.
    pub signature: String,
    /// Whether this key is a last-resort key that is not consumed.
    #[serde(default)]
    pub last_resort: bool,
}

/// One-time prekey fields in a device bundle.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct OneTimePreKeyJson {
    /// Publisher-chosen prekey id, unique per device.
    pub id: u32,
    /// X25519 one-time prekey public key, 32 bytes.
    pub public_key: String,
}

/// Upload body for `PUT /v1/keys/{device_id}`.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct KeyBundleUpload {
    /// Identity keys and DH signature.
    pub identity: IdentityKeyJson,
    /// Current signed prekey.
    pub signed_prekey: SignedPreKeyJson,
    /// Current post-quantum signed prekey.
    pub pq_prekey: PqPreKeyJson,
    /// One-time prekeys; at most 100 and ids must be unique.
    #[serde(default)]
    pub one_time_prekeys: Vec<OneTimePreKeyJson>,
}

/// Public key bundle returned for one active device.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct DeviceKeyBundle {
    /// Device identifier.
    pub device_id: String,
    /// Identity and prekeys for this device with at most one fresh OPK.
    pub bundle: KeyBundleFetch,
}

/// Bundle payload returned by key fetch and blinded lookup.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct KeyBundleFetch {
    /// Identity keys and DH signature.
    pub identity: IdentityKeyJson,
    /// Current signed prekey.
    pub signed_prekey: SignedPreKeyJson,
    /// Current post-quantum signed prekey.
    pub pq_prekey: PqPreKeyJson,
    /// Fresh one-time prekey consumed for this fetch, or `None` when exhausted.
    pub one_time_prekey: Option<OneTimePreKeyJson>,
}

/// Result of a bundle upload.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct KeysUploaded {
    /// Number of one-time prekeys now stored for the device.
    pub one_time_prekeys: usize,
}

/// Remaining one-time prekey count for an authenticated device.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct KeyCount {
    /// Unconsumed one-time prekeys for the calling device.
    pub one_time_prekeys: i64,
}

/// Decoded and length-checked key bundle ready for PostgreSQL.
pub(crate) struct DecodedBundle {
    pub signing_pub: Vec<u8>,
    pub dh_pub: Vec<u8>,
    pub dh_sig: Vec<u8>,
    pub spk_id: i32,
    pub spk_pub: Vec<u8>,
    pub spk_created_at: i64,
    pub spk_sig: Vec<u8>,
    pub pq_id: i32,
    pub pq_ek: Vec<u8>,
    pub pq_sig: Vec<u8>,
    pub pq_last_resort: bool,
    pub one_time_prekeys: Vec<(i32, Vec<u8>)>,
}

pub(crate) fn decode_upload(upload: &KeyBundleUpload) -> Result<DecodedBundle, AuthError> {
    let signing_pub = decode_exact(&upload.identity.signing_pub, 32)?;
    let dh_pub = decode_exact(&upload.identity.dh_pub, 32)?;
    let dh_sig = decode_exact(&upload.identity.dh_sig, 64)?;
    let spk_pub = decode_exact(&upload.signed_prekey.public_key, 32)?;
    let spk_sig = decode_exact(&upload.signed_prekey.signature, 64)?;
    let spk_id = i32::try_from(upload.signed_prekey.id).map_err(|_| AuthError::InvalidKeyBundle)?;
    let pq_ek = decode_exact(&upload.pq_prekey.ek, 1184)?;
    let pq_sig = decode_exact(&upload.pq_prekey.signature, 64)?;
    let pq_id = i32::try_from(upload.pq_prekey.id).map_err(|_| AuthError::InvalidKeyBundle)?;
    if upload.signed_prekey.created_at < 0 {
        return Err(AuthError::InvalidKeyBundle);
    }
    if upload.one_time_prekeys.len() > MAX_ONE_TIME_PREKEYS {
        return Err(AuthError::InvalidKeyBundle);
    }
    let mut one_time_prekeys = Vec::with_capacity(upload.one_time_prekeys.len());
    let mut seen = std::collections::BTreeSet::new();
    for prekey in &upload.one_time_prekeys {
        let id = i32::try_from(prekey.id).map_err(|_| AuthError::InvalidKeyBundle)?;
        if !seen.insert(id) {
            return Err(AuthError::InvalidKeyBundle);
        }
        one_time_prekeys.push((id, decode_exact(&prekey.public_key, 32)?));
    }
    Ok(DecodedBundle {
        signing_pub,
        dh_pub,
        dh_sig,
        spk_id,
        spk_pub,
        spk_created_at: upload.signed_prekey.created_at,
        spk_sig,
        pq_id,
        pq_ek,
        pq_sig,
        pq_last_resort: upload.pq_prekey.last_resort,
        one_time_prekeys,
    })
}

pub(crate) fn encode_base64(bytes: &[u8]) -> String {
    STANDARD.encode(bytes)
}
