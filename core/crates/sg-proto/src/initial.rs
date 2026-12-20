//! @summary Initial handshake message header wire format (v1) with strict parsing (SG:ENG-12).

use crate::SgError;

/// Magic bytes that start every encoded initial handshake message.
pub const INITIAL_MAGIC: [u8; 4] = *b"SGIH";
/// Current initial handshake message format version.
pub const INITIAL_VERSION: u8 = 1;
/// Length of the initiator's Ed25519 signing public key.
pub const INITIAL_SIGNING_KEY_LEN: usize = 32;
/// Length of the initiator's X25519 identity DH public key.
pub const INITIAL_DH_KEY_LEN: usize = 32;
/// Length of an Ed25519 signature.
pub const INITIAL_SIGNATURE_LEN: usize = 64;
/// Length of the initiator's ephemeral X25519 public key.
pub const INITIAL_EPHEMERAL_KEY_LEN: usize = 32;
/// Length of the ML-KEM-768 ciphertext inside the initial header.
pub const INITIAL_KEM_CIPHERTEXT_LEN: usize = 1088;
/// Encoded header length without a one-time prekey id.
pub const INITIAL_HEADER_BASE_LEN: usize = 6
    + INITIAL_SIGNING_KEY_LEN
    + INITIAL_DH_KEY_LEN
    + INITIAL_SIGNATURE_LEN
    + INITIAL_EPHEMERAL_KEY_LEN
    + INITIAL_KEM_CIPHERTEXT_LEN
    + 4
    + 4;
/// Extra header length when a one-time prekey id is present.
pub const INITIAL_HEADER_OPK_LEN: usize = 4;

const FLAG_OPK: u8 = 0x01;

/// Fixed fields of the initial handshake message. The first Double Ratchet
/// message follows the header as opaque body bytes.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct InitialMessageHeader {
    /// Initiator Ed25519 identity signing public key.
    pub signing_key: [u8; INITIAL_SIGNING_KEY_LEN],
    /// Initiator X25519 identity DH public key.
    pub dh_key: [u8; INITIAL_DH_KEY_LEN],
    /// Initiator signature over `"Sargoshi/IK-DH/v1" || dh_key`.
    pub dh_signature: [u8; INITIAL_SIGNATURE_LEN],
    /// Initiator ephemeral X25519 public key.
    pub ephemeral_key: [u8; INITIAL_EPHEMERAL_KEY_LEN],
    /// ML-KEM-768 ciphertext encapsulated to the responder's PQ prekey.
    pub kem_ciphertext: [u8; INITIAL_KEM_CIPHERTEXT_LEN],
    /// Identifier of the responder signed prekey used.
    pub signed_prekey_id: u32,
    /// Identifier of the responder post-quantum signed prekey used.
    pub pq_signed_prekey_id: u32,
    /// Identifier of the responder one-time prekey used, when present.
    pub one_time_prekey_id: Option<u32>,
}

/// Encodes the header without a message body in the fixed v1 layout.
///
/// The layout is: magic `SGIH`, version 1, a flags byte (bit 0 one-time prekey
/// id present, other bits reserved zero), the initiator signing key, DH key
/// and signature, the ephemeral key, the ML-KEM ciphertext, the signed prekey
/// id, the post-quantum signed prekey id and, when present, the one-time
/// prekey id. Integers are big-endian.
#[must_use]
pub fn initial_header_encode(header: &InitialMessageHeader) -> Vec<u8> {
    let mut out = Vec::with_capacity(
        INITIAL_HEADER_BASE_LEN
            + if header.one_time_prekey_id.is_some() {
                INITIAL_HEADER_OPK_LEN
            } else {
                0
            },
    );
    out.extend_from_slice(&INITIAL_MAGIC);
    out.push(INITIAL_VERSION);
    out.push(if header.one_time_prekey_id.is_some() {
        FLAG_OPK
    } else {
        0
    });
    out.extend_from_slice(&header.signing_key);
    out.extend_from_slice(&header.dh_key);
    out.extend_from_slice(&header.dh_signature);
    out.extend_from_slice(&header.ephemeral_key);
    out.extend_from_slice(&header.kem_ciphertext);
    out.extend_from_slice(&header.signed_prekey_id.to_be_bytes());
    out.extend_from_slice(&header.pq_signed_prekey_id.to_be_bytes());
    if let Some(id) = header.one_time_prekey_id {
        out.extend_from_slice(&id.to_be_bytes());
    }
    out
}

/// Encodes an initial message: the header followed by the opaque body bytes.
#[must_use]
pub fn initial_message_encode(header: &InitialMessageHeader, body: &[u8]) -> Vec<u8> {
    let mut out = initial_header_encode(header);
    out.extend_from_slice(body);
    out
}

fn read_array<const N: usize>(bytes: &[u8], offset: &mut usize) -> Result<[u8; N], SgError> {
    let end = offset
        .checked_add(N)
        .ok_or(SgError::MalformedInitialMessage)?;
    let slice = bytes
        .get(*offset..end)
        .ok_or(SgError::MalformedInitialMessage)?;
    let array = slice
        .try_into()
        .map_err(|_| SgError::MalformedInitialMessage)?;
    *offset = end;
    Ok(array)
}

fn read_u32(bytes: &[u8], offset: &mut usize) -> Result<u32, SgError> {
    Ok(u32::from_be_bytes(read_array::<4>(bytes, offset)?))
}

/// Parses the initial message header and returns it with the opaque body
/// slice that follows it.
///
/// This checks framing only: magic, version, reserved flag bits and minimum
/// header length. Signature checks and key agreement belong to `sg-crypto`.
///
/// # Errors
/// Returns [`SgError::MalformedInitialMessage`] for any framing mismatch.
pub fn initial_message_split(bytes: &[u8]) -> Result<(InitialMessageHeader, &[u8]), SgError> {
    if bytes.len() < INITIAL_HEADER_BASE_LEN {
        return Err(SgError::MalformedInitialMessage);
    }
    let magic = bytes.get(..4).ok_or(SgError::MalformedInitialMessage)?;
    if magic != INITIAL_MAGIC.as_slice() {
        return Err(SgError::MalformedInitialMessage);
    }
    let version = *bytes.get(4).ok_or(SgError::MalformedInitialMessage)?;
    let flags = *bytes.get(5).ok_or(SgError::MalformedInitialMessage)?;
    if version != INITIAL_VERSION || flags & !FLAG_OPK != 0 {
        return Err(SgError::MalformedInitialMessage);
    }
    let has_opk = flags & FLAG_OPK != 0;
    let header_len = INITIAL_HEADER_BASE_LEN + if has_opk { INITIAL_HEADER_OPK_LEN } else { 0 };
    if bytes.len() < header_len {
        return Err(SgError::MalformedInitialMessage);
    }

    let mut offset = 6_usize;
    let signing_key = read_array::<INITIAL_SIGNING_KEY_LEN>(bytes, &mut offset)?;
    let dh_key = read_array::<INITIAL_DH_KEY_LEN>(bytes, &mut offset)?;
    let dh_signature = read_array::<INITIAL_SIGNATURE_LEN>(bytes, &mut offset)?;
    let ephemeral_key = read_array::<INITIAL_EPHEMERAL_KEY_LEN>(bytes, &mut offset)?;
    let kem_ciphertext = read_array::<INITIAL_KEM_CIPHERTEXT_LEN>(bytes, &mut offset)?;
    let signed_prekey_id = read_u32(bytes, &mut offset)?;
    let pq_signed_prekey_id = read_u32(bytes, &mut offset)?;
    let one_time_prekey_id = if has_opk {
        Some(read_u32(bytes, &mut offset)?)
    } else {
        None
    };

    let body = bytes
        .get(offset..)
        .ok_or(SgError::MalformedInitialMessage)?;
    Ok((
        InitialMessageHeader {
            signing_key,
            dh_key,
            dh_signature,
            ephemeral_key,
            kem_ciphertext,
            signed_prekey_id,
            pq_signed_prekey_id,
            one_time_prekey_id,
        },
        body,
    ))
}
