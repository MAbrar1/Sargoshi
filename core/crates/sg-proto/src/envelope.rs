//! @summary Double Ratchet envelope wire format (v1), plain and header-encrypted framing (SG:ENG-13).

use crate::{PROTOCOL_VERSION, SgError};

/// Length of a ratchet public key in an envelope header.
pub const ENVELOPE_RATCHET_KEY_LEN: usize = 32;
/// Length of the fixed plain ratchet header:
/// version (1) + ratchet public key (32) + previous chain length (4) + message number (4).
pub const ENVELOPE_HEADER_LEN: usize = 1 + ENVELOPE_RATCHET_KEY_LEN + 4 + 4;
/// Length of the AEAD tag on an encrypted header.
pub const ENVELOPE_TAG_LEN: usize = 16;
/// Length of the nonce on an encrypted header.
pub const ENVELOPE_HEADER_NONCE_LEN: usize = 12;
/// Length of an encrypted header ciphertext (plain header plus AEAD tag).
pub const ENVELOPE_ENCRYPTED_HEADER_LEN: usize = ENVELOPE_HEADER_LEN + ENVELOPE_TAG_LEN;
/// Version byte for a plain-header envelope (matches the protocol version).
pub const ENVELOPE_VERSION: u8 = PROTOCOL_VERSION;
/// High bit set in the first byte when the header is encrypted.
pub const ENVELOPE_HEADER_ENCRYPTED_FLAG: u8 = 0x80;
/// Version byte for an envelope with an encrypted header.
pub const ENVELOPE_ENCRYPTED_HEADER_VERSION: u8 = ENVELOPE_VERSION | ENVELOPE_HEADER_ENCRYPTED_FLAG;

/// Plain ratchet header carried by every Double Ratchet message.
///
/// The header is authenticated as associated data together with the
/// handshake associated data.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RatchetHeader {
    /// Wire format version (1).
    pub version: u8,
    /// Current sender ratchet public key.
    pub ratchet_key: [u8; ENVELOPE_RATCHET_KEY_LEN],
    /// Number of messages in the previous sending chain.
    pub previous_chain_length: u32,
    /// Message number in the current sending chain.
    pub message_number: u32,
}

/// A decoded envelope borrowed from its input bytes.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Envelope<'a> {
    /// Plain header followed by the AEAD ciphertext.
    Plain {
        /// Decoded ratchet header (also the AEAD associated data suffix).
        header: RatchetHeader,
        /// Ciphertext including the 16-byte AEAD tag.
        ciphertext: &'a [u8],
    },
    /// Header encrypted with the session header key.
    EncryptedHeader {
        /// Random 12-byte AEAD nonce for the header.
        nonce: [u8; ENVELOPE_HEADER_NONCE_LEN],
        /// Encrypted plain header plus its 16-byte AEAD tag.
        encrypted_header: &'a [u8],
        /// Ciphertext including the 16-byte AEAD tag.
        ciphertext: &'a [u8],
    },
}

/// Encodes a plain ratchet header in its fixed 41-byte layout.
///
/// Layout: version byte, ratchet public key (32 bytes), previous chain length
/// and message number as big-endian 32-bit integers.
#[must_use]
pub fn ratchet_header_encode(header: &RatchetHeader) -> [u8; ENVELOPE_HEADER_LEN] {
    let mut out = [0_u8; ENVELOPE_HEADER_LEN];
    out[0] = header.version;
    out[1..33].copy_from_slice(&header.ratchet_key);
    out[33..37].copy_from_slice(&header.previous_chain_length.to_be_bytes());
    out[37..41].copy_from_slice(&header.message_number.to_be_bytes());
    out
}

/// Parses an exact 41-byte plain ratchet header.
///
/// # Errors
/// Returns [`SgError::MalformedEnvelope`] for a wrong length, an unknown
/// version or a header-encryption flag byte.
pub fn ratchet_header_decode(bytes: &[u8]) -> Result<RatchetHeader, SgError> {
    if bytes.len() != ENVELOPE_HEADER_LEN {
        return Err(SgError::MalformedEnvelope);
    }
    let version = *bytes.first().ok_or(SgError::MalformedEnvelope)?;
    if version != ENVELOPE_VERSION {
        return Err(SgError::MalformedEnvelope);
    }
    let mut ratchet_key = [0_u8; ENVELOPE_RATCHET_KEY_LEN];
    let key_slice = bytes.get(1..33).ok_or(SgError::MalformedEnvelope)?;
    ratchet_key.copy_from_slice(key_slice);
    let pn_slice = bytes.get(33..37).ok_or(SgError::MalformedEnvelope)?;
    let n_slice = bytes.get(37..41).ok_or(SgError::MalformedEnvelope)?;
    let mut pn_bytes = [0_u8; 4];
    let mut n_bytes = [0_u8; 4];
    pn_bytes.copy_from_slice(pn_slice);
    n_bytes.copy_from_slice(n_slice);
    Ok(RatchetHeader {
        version,
        ratchet_key,
        previous_chain_length: u32::from_be_bytes(pn_bytes),
        message_number: u32::from_be_bytes(n_bytes),
    })
}

/// Encodes a plain-header envelope: the 41-byte header followed by ciphertext.
#[must_use]
pub fn envelope_encode_plain(header: &RatchetHeader, ciphertext: &[u8]) -> Vec<u8> {
    let mut out = Vec::with_capacity(ENVELOPE_HEADER_LEN + ciphertext.len());
    out.extend_from_slice(&ratchet_header_encode(header));
    out.extend_from_slice(ciphertext);
    out
}

/// Encodes a header-encrypted envelope:
/// version byte with the encrypted-header flag, 12-byte nonce, 57-byte
/// encrypted header and ciphertext.
#[must_use]
pub fn envelope_encode_encrypted_header(
    nonce: &[u8; ENVELOPE_HEADER_NONCE_LEN],
    encrypted_header: &[u8; ENVELOPE_ENCRYPTED_HEADER_LEN],
    ciphertext: &[u8],
) -> Vec<u8> {
    let mut out = Vec::with_capacity(
        1 + ENVELOPE_HEADER_NONCE_LEN + ENVELOPE_ENCRYPTED_HEADER_LEN + ciphertext.len(),
    );
    out.push(ENVELOPE_ENCRYPTED_HEADER_VERSION);
    out.extend_from_slice(nonce);
    out.extend_from_slice(encrypted_header);
    out.extend_from_slice(ciphertext);
    out
}

/// Parses an envelope and returns its framing. It accepts a plain header
/// (version 1), an encrypted header (version byte `0x81`) and rejects empty
/// ciphertext shorter than the AEAD tag.
///
/// # Errors
/// Returns [`SgError::MalformedEnvelope`] for an unknown version, reserved
/// bits, a short input or a malformed header.
pub fn envelope_decode(bytes: &[u8]) -> Result<Envelope<'_>, SgError> {
    let version = *bytes.first().ok_or(SgError::MalformedEnvelope)?;
    if version == ENVELOPE_VERSION {
        let header = ratchet_header_decode(
            bytes
                .get(..ENVELOPE_HEADER_LEN)
                .ok_or(SgError::MalformedEnvelope)?,
        )?;
        let ciphertext = bytes
            .get(ENVELOPE_HEADER_LEN..)
            .ok_or(SgError::MalformedEnvelope)?;
        if ciphertext.len() < ENVELOPE_TAG_LEN {
            return Err(SgError::MalformedEnvelope);
        }
        Ok(Envelope::Plain { header, ciphertext })
    } else if version == ENVELOPE_ENCRYPTED_HEADER_VERSION {
        let nonce_end = 1 + ENVELOPE_HEADER_NONCE_LEN;
        let header_end = nonce_end + ENVELOPE_ENCRYPTED_HEADER_LEN;
        if bytes.len() < header_end + ENVELOPE_TAG_LEN {
            return Err(SgError::MalformedEnvelope);
        }
        let mut nonce = [0_u8; ENVELOPE_HEADER_NONCE_LEN];
        nonce.copy_from_slice(bytes.get(1..nonce_end).ok_or(SgError::MalformedEnvelope)?);
        let encrypted_header = bytes
            .get(nonce_end..header_end)
            .ok_or(SgError::MalformedEnvelope)?;
        let ciphertext = bytes.get(header_end..).ok_or(SgError::MalformedEnvelope)?;
        Ok(Envelope::EncryptedHeader {
            nonce,
            encrypted_header,
            ciphertext,
        })
    } else {
        Err(SgError::MalformedEnvelope)
    }
}
