//! @summary Internal HMAC, hashing, random token and one-time code helpers for sg-auth (SG:ENG-18).
use hmac::{Hmac, KeyInit, Mac};
use sha2::{Digest, Sha256};
use zeroize::Zeroizing;

use crate::error::AuthError;

type HmacSha256 = Hmac<Sha256>;

/// A six-digit one-time code that zeroizes its memory on drop and has no Debug output.
pub struct OtpCode(Zeroizing<String>);

impl OtpCode {
    /// Builds a code from exactly six ASCII digits.
    ///
    /// # Errors
    /// Returns [`AuthError::InvalidCode`] for any other shape.
    pub fn from_digits(digits: &str) -> Result<Self, AuthError> {
        if digits.len() == 6 && digits.bytes().all(|byte| byte.is_ascii_digit()) {
            Ok(Self(Zeroizing::new(digits.to_owned())))
        } else {
            Err(AuthError::InvalidCode)
        }
    }

    /// Exposes the code to an OTP sender adapter only.
    #[must_use]
    pub fn expose(&self) -> &str {
        self.0.as_str()
    }
}

/// Computes HMAC-SHA256 over the domain-separated parts with the server secret.
pub(crate) fn hmac_sha256(
    secret: &[u8],
    domain: &[u8],
    parts: &[&[u8]],
) -> Result<[u8; 32], AuthError> {
    let mut mac = HmacSha256::new_from_slice(secret)
        .map_err(|_| AuthError::InvalidConfig("SG_AUTH_HMAC_SECRET"))?;
    mac.update(domain);
    for part in parts {
        mac.update(&(part.len() as u32).to_be_bytes());
        mac.update(part);
    }
    Ok(mac.finalize().into_bytes().into())
}

/// Computes SHA-256 of a high-entropy token or identifier.
pub(crate) fn sha256(bytes: &[u8]) -> [u8; 32] {
    let digest = Sha256::digest(bytes);
    digest.into()
}

/// Encodes bytes as lowercase hexadecimal text.
pub(crate) fn hex_encode(bytes: &[u8]) -> String {
    const DIGITS: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len().saturating_mul(2));
    for byte in bytes {
        out.push(char::from(DIGITS[usize::from(byte >> 4)]));
        out.push(char::from(DIGITS[usize::from(byte & 0x0f)]));
    }
    out
}

/// Returns `count` cryptographically random bytes.
pub(crate) fn random_bytes<const N: usize>() -> Result<[u8; N], AuthError> {
    let mut bytes = [0_u8; N];
    getrandom::fill(&mut bytes).map_err(|_| AuthError::RandomnessUnavailable)?;
    Ok(bytes)
}

/// Generates a 256-bit opaque token as 64 lowercase hexadecimal characters.
pub(crate) fn random_token() -> Result<Zeroizing<String>, AuthError> {
    let bytes: [u8; 32] = random_bytes::<32>()?;
    Ok(Zeroizing::new(hex_encode(&bytes)))
}

/// Generates a uniform six-digit code, including leading zeros.
pub(crate) fn generate_otp_code() -> Result<OtpCode, AuthError> {
    // Rejection sampling keeps every value in 0..1_000_000 equally likely.
    const LIMIT: u32 = (u32::MAX / 1_000_000) * 1_000_000;
    loop {
        let bytes: [u8; 4] = random_bytes::<4>()?;
        let value = u32::from_be_bytes(bytes);
        if value < LIMIT {
            return Ok(OtpCode(Zeroizing::new(format!("{:06}", value % 1_000_000))));
        }
    }
}

/// Compares two byte strings in constant time.
pub(crate) fn constant_time_eq(left: &[u8], right: &[u8]) -> bool {
    use subtle::ConstantTimeEq;
    if left.len() != right.len() {
        return false;
    }
    left.ct_eq(right).into()
}
