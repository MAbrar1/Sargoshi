//! @summary Identity public bundle wire format (v1) with strict encoding and parsing (SG:ENG-11).

use crate::SgError;

/// Magic bytes that start every encoded identity bundle.
pub const BUNDLE_MAGIC: [u8; 4] = *b"SGKB";
/// Current identity bundle wire format version.
pub const BUNDLE_VERSION: u8 = 1;
/// Length of an Ed25519 signing public key in a bundle.
pub const BUNDLE_SIGNING_KEY_LEN: usize = 32;
/// Length of an X25519 public key in a bundle.
pub const BUNDLE_DH_KEY_LEN: usize = 32;
/// Length of an Ed25519 signature in a bundle.
pub const BUNDLE_SIGNATURE_LEN: usize = 64;
/// Length of an ML-KEM-768 encapsulation key in a bundle.
pub const BUNDLE_PQ_KEY_LEN: usize = 1184;
/// Encoded length of the signed prekey block.
pub const BUNDLE_SPK_LEN: usize = 4 + BUNDLE_DH_KEY_LEN + 8 + BUNDLE_SIGNATURE_LEN;
/// Encoded length of the post-quantum signed prekey block.
pub const BUNDLE_PQ_SPK_LEN: usize = 4 + BUNDLE_PQ_KEY_LEN + BUNDLE_SIGNATURE_LEN;
/// Encoded length of the one-time prekey block.
pub const BUNDLE_OPK_LEN: usize = 4 + BUNDLE_DH_KEY_LEN;
/// Encoded length of a bundle without optional prekeys.
pub const BUNDLE_BASE_LEN: usize =
    6 + BUNDLE_SIGNING_KEY_LEN + BUNDLE_DH_KEY_LEN + BUNDLE_SIGNATURE_LEN + BUNDLE_SPK_LEN;

const FLAG_PQ: u8 = 0x01;
const FLAG_OPK: u8 = 0x02;

/// A signed prekey as published in a bundle.
///
/// The signature covers `"Sargoshi/SPK/v1" || public_key`; `id` and
/// `created_at` are carried fields, as specified in blueprint 19.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SignedPreKeyPublic {
    /// Prekey identifier chosen by the publisher.
    pub id: u32,
    /// X25519 public key of the signed prekey.
    pub public_key: [u8; BUNDLE_DH_KEY_LEN],
    /// Creation time in seconds since the Unix epoch.
    pub created_at: u64,
    /// Ed25519 signature over the signed prekey context and public key.
    pub signature: [u8; BUNDLE_SIGNATURE_LEN],
}

/// A post-quantum signed prekey as published in a bundle.
///
/// The signature covers `"Sargoshi/PQSPK/v1" || encapsulation_key`; `id` is a
/// carried field, as specified in blueprint 19.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PqSignedPreKeyPublic {
    /// Prekey identifier chosen by the publisher.
    pub id: u32,
    /// ML-KEM-768 encapsulation key bytes.
    pub encapsulation_key: [u8; BUNDLE_PQ_KEY_LEN],
    /// Ed25519 signature over the post-quantum signed prekey context and key.
    pub signature: [u8; BUNDLE_SIGNATURE_LEN],
}

/// A one-time prekey as published in a bundle. One-time prekeys are not signed.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct OneTimePreKeyPublic {
    /// Prekey identifier chosen by the publisher.
    pub id: u32,
    /// X25519 public key of the one-time prekey.
    pub public_key: [u8; BUNDLE_DH_KEY_LEN],
}

/// Public identity bundle of a device: identity keys, signed prekeys and an
/// optional one-time prekey.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct IdentityPublicBundle {
    /// Ed25519 identity signing public key.
    pub signing_key: [u8; BUNDLE_SIGNING_KEY_LEN],
    /// X25519 identity Diffie-Hellman public key.
    pub dh_key: [u8; BUNDLE_DH_KEY_LEN],
    /// Signature over `"Sargoshi/IK-DH/v1" || dh_key`.
    pub dh_signature: [u8; BUNDLE_SIGNATURE_LEN],
    /// Current signed prekey of the device.
    pub signed_prekey: SignedPreKeyPublic,
    /// Optional post-quantum signed prekey.
    pub pq_signed_prekey: Option<PqSignedPreKeyPublic>,
    /// Optional one-time prekey chosen by the server for one fetch.
    pub one_time_prekey: Option<OneTimePreKeyPublic>,
}

fn bundle_len(has_pq: bool, has_opk: bool) -> usize {
    BUNDLE_BASE_LEN
        + if has_pq { BUNDLE_PQ_SPK_LEN } else { 0 }
        + if has_opk { BUNDLE_OPK_LEN } else { 0 }
}

/// Encodes a public bundle in the fixed v1 layout.
///
/// The layout is: magic `SGKB`, version 1, a flags byte (bit 0 post-quantum
/// prekey present, bit 1 one-time prekey present), the identity keys and
/// signature, the signed prekey block, then the optional post-quantum prekey
/// block and the optional one-time prekey block. Integers are big-endian.
#[must_use]
pub fn bundle_encode(bundle: &IdentityPublicBundle) -> Vec<u8> {
    let has_pq = bundle.pq_signed_prekey.is_some();
    let has_opk = bundle.one_time_prekey.is_some();
    let mut out = Vec::with_capacity(bundle_len(has_pq, has_opk));
    out.extend_from_slice(&BUNDLE_MAGIC);
    out.push(BUNDLE_VERSION);
    let mut flags = 0_u8;
    if has_pq {
        flags |= FLAG_PQ;
    }
    if has_opk {
        flags |= FLAG_OPK;
    }
    out.push(flags);
    out.extend_from_slice(&bundle.signing_key);
    out.extend_from_slice(&bundle.dh_key);
    out.extend_from_slice(&bundle.dh_signature);
    out.extend_from_slice(&bundle.signed_prekey.id.to_be_bytes());
    out.extend_from_slice(&bundle.signed_prekey.public_key);
    out.extend_from_slice(&bundle.signed_prekey.created_at.to_be_bytes());
    out.extend_from_slice(&bundle.signed_prekey.signature);
    if let Some(pq) = &bundle.pq_signed_prekey {
        out.extend_from_slice(&pq.id.to_be_bytes());
        out.extend_from_slice(&pq.encapsulation_key);
        out.extend_from_slice(&pq.signature);
    }
    if let Some(opk) = &bundle.one_time_prekey {
        out.extend_from_slice(&opk.id.to_be_bytes());
        out.extend_from_slice(&opk.public_key);
    }
    out
}

fn read_array<const N: usize>(bytes: &[u8], offset: &mut usize) -> Result<[u8; N], SgError> {
    let end = offset.checked_add(N).ok_or(SgError::MalformedBundle)?;
    let slice = bytes.get(*offset..end).ok_or(SgError::MalformedBundle)?;
    let array = slice.try_into().map_err(|_| SgError::MalformedBundle)?;
    *offset = end;
    Ok(array)
}

fn read_u32(bytes: &[u8], offset: &mut usize) -> Result<u32, SgError> {
    Ok(u32::from_be_bytes(read_array::<4>(bytes, offset)?))
}

fn read_u64(bytes: &[u8], offset: &mut usize) -> Result<u64, SgError> {
    Ok(u64::from_be_bytes(read_array::<8>(bytes, offset)?))
}

/// Parses a public bundle from the fixed v1 layout.
///
/// This checks framing only: magic, version, reserved flag bits and exact
/// length. Signature verification belongs to `sg-crypto`.
///
/// # Errors
/// Returns [`SgError::MalformedBundle`] for any framing mismatch.
pub fn bundle_decode(bytes: &[u8]) -> Result<IdentityPublicBundle, SgError> {
    if bytes.len() < BUNDLE_BASE_LEN {
        return Err(SgError::MalformedBundle);
    }
    let magic = bytes.get(..4).ok_or(SgError::MalformedBundle)?;
    if magic != BUNDLE_MAGIC.as_slice() {
        return Err(SgError::MalformedBundle);
    }
    let version = *bytes.get(4).ok_or(SgError::MalformedBundle)?;
    let flags = *bytes.get(5).ok_or(SgError::MalformedBundle)?;
    if version != BUNDLE_VERSION || flags & !(FLAG_PQ | FLAG_OPK) != 0 {
        return Err(SgError::MalformedBundle);
    }
    let has_pq = flags & FLAG_PQ != 0;
    let has_opk = flags & FLAG_OPK != 0;
    if bytes.len() != bundle_len(has_pq, has_opk) {
        return Err(SgError::MalformedBundle);
    }

    let mut offset = 6_usize;
    let signing_key = read_array::<BUNDLE_SIGNING_KEY_LEN>(bytes, &mut offset)?;
    let dh_key = read_array::<BUNDLE_DH_KEY_LEN>(bytes, &mut offset)?;
    let dh_signature = read_array::<BUNDLE_SIGNATURE_LEN>(bytes, &mut offset)?;
    let spk_id = read_u32(bytes, &mut offset)?;
    let spk_public_key = read_array::<BUNDLE_DH_KEY_LEN>(bytes, &mut offset)?;
    let spk_created_at = read_u64(bytes, &mut offset)?;
    let spk_signature = read_array::<BUNDLE_SIGNATURE_LEN>(bytes, &mut offset)?;
    let signed_prekey = SignedPreKeyPublic {
        id: spk_id,
        public_key: spk_public_key,
        created_at: spk_created_at,
        signature: spk_signature,
    };
    let pq_signed_prekey = if has_pq {
        let id = read_u32(bytes, &mut offset)?;
        let encapsulation_key = read_array::<BUNDLE_PQ_KEY_LEN>(bytes, &mut offset)?;
        let signature = read_array::<BUNDLE_SIGNATURE_LEN>(bytes, &mut offset)?;
        Some(PqSignedPreKeyPublic {
            id,
            encapsulation_key,
            signature,
        })
    } else {
        None
    };
    let one_time_prekey = if has_opk {
        let id = read_u32(bytes, &mut offset)?;
        let public_key = read_array::<BUNDLE_DH_KEY_LEN>(bytes, &mut offset)?;
        Some(OneTimePreKeyPublic { id, public_key })
    } else {
        None
    };

    Ok(IdentityPublicBundle {
        signing_key,
        dh_key,
        dh_signature,
        signed_prekey,
        pq_signed_prekey,
        one_time_prekey,
    })
}
