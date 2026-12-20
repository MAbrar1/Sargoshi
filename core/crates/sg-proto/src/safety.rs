//! @summary Safety number QR payload format (v1) and strict parser (SG:ENG-14).

use crate::SgError;

/// Prefix of a safety number QR payload.
pub const SAFETY_QR_PREFIX: &str = "sargoshi:verify:v1:";
/// Maximum accepted account identifier length in bytes.
pub const SAFETY_QR_MAX_ACCOUNT_ID_LEN: usize = 256;
/// Length of the account identity signing public key in bytes.
pub const SAFETY_QR_IDENTITY_KEY_LEN: usize = 32;

/// A scanned or encoded safety verification QR payload.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SafetyQrPayload {
    /// Stable account identifier bytes.
    pub account_id: Vec<u8>,
    /// Account identity Ed25519 public key.
    pub identity_key: [u8; SAFETY_QR_IDENTITY_KEY_LEN],
}

impl SafetyQrPayload {
    /// Builds and validates a QR payload value.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedSafetyQr`] when the account identifier is
    /// empty or longer than [`SAFETY_QR_MAX_ACCOUNT_ID_LEN`].
    pub fn new(
        account_id: Vec<u8>,
        identity_key: [u8; SAFETY_QR_IDENTITY_KEY_LEN],
    ) -> Result<Self, SgError> {
        if account_id.is_empty() || account_id.len() > SAFETY_QR_MAX_ACCOUNT_ID_LEN {
            return Err(SgError::MalformedSafetyQr);
        }
        Ok(Self {
            account_id,
            identity_key,
        })
    }
}

fn encode_hex(bytes: &[u8]) -> String {
    const HEX: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len().saturating_mul(2));
    for byte in bytes {
        let high = HEX.get(usize::from(byte >> 4)).copied().unwrap_or(b'0');
        let low = HEX.get(usize::from(byte & 0x0f)).copied().unwrap_or(b'0');
        out.push(char::from(high));
        out.push(char::from(low));
    }
    out
}

fn decode_hex(text: &str) -> Result<Vec<u8>, SgError> {
    let bytes = text.as_bytes();
    if bytes.is_empty() || !bytes.len().is_multiple_of(2) {
        return Err(SgError::MalformedSafetyQr);
    }
    let mut out = Vec::with_capacity(bytes.len() / 2);
    for pair in bytes.as_chunks::<2>().0 {
        let [high, low] = [pair.first().copied(), pair.get(1).copied()];
        let (Some(high), Some(low)) = (high, low) else {
            return Err(SgError::MalformedSafetyQr);
        };
        let high = hex_value(high).ok_or(SgError::MalformedSafetyQr)?;
        let low = hex_value(low).ok_or(SgError::MalformedSafetyQr)?;
        out.push((high << 4) | low);
    }
    Ok(out)
}

fn hex_value(byte: u8) -> Option<u8> {
    match byte {
        b'0'..=b'9' => Some(byte - b'0'),
        b'a'..=b'f' => Some(byte - b'a' + 10),
        _ => None,
    }
}

/// Encodes a safety verification QR payload as
/// `sargoshi:verify:v1:<account-hex>:<identity-key-hex>`.
///
/// # Errors
/// Returns [`SgError::MalformedSafetyQr`] for an invalid account identifier.
pub fn safety_qr_encode(payload: &SafetyQrPayload) -> Result<String, SgError> {
    if payload.account_id.is_empty() || payload.account_id.len() > SAFETY_QR_MAX_ACCOUNT_ID_LEN {
        return Err(SgError::MalformedSafetyQr);
    }
    let mut out = String::from(SAFETY_QR_PREFIX);
    out.push_str(&encode_hex(&payload.account_id));
    out.push(':');
    out.push_str(&encode_hex(&payload.identity_key));
    Ok(out)
}

/// Parses a safety verification QR payload with canonical lowercase hex.
///
/// # Errors
/// Returns [`SgError::MalformedSafetyQr`] for a missing prefix, bad hex,
/// empty or oversized account identifier, or a wrong identity key length.
pub fn safety_qr_decode(payload: &str) -> Result<SafetyQrPayload, SgError> {
    let body = payload
        .strip_prefix(SAFETY_QR_PREFIX)
        .ok_or(SgError::MalformedSafetyQr)?;
    let (account_hex, identity_hex) = body.split_once(':').ok_or(SgError::MalformedSafetyQr)?;
    let account_id = decode_hex(account_hex)?;
    if account_id.is_empty() || account_id.len() > SAFETY_QR_MAX_ACCOUNT_ID_LEN {
        return Err(SgError::MalformedSafetyQr);
    }
    let identity = decode_hex(identity_hex)?;
    let identity_key: [u8; SAFETY_QR_IDENTITY_KEY_LEN] = identity
        .as_slice()
        .try_into()
        .map_err(|_| SgError::MalformedSafetyQr)?;
    SafetyQrPayload::new(account_id, identity_key)
}
