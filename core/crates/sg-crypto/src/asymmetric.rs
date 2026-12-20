//! @summary X25519 key agreement and Ed25519 signatures over the dalek crates (SG:ENG-10).

use ed25519_dalek::{Signature, Signer, SigningKey, VerifyingKey};
use sg_proto::SgError;
use x25519_dalek::{PublicKey as DalekPublicKey, StaticSecret};
use zeroize::Zeroize;

use crate::SgResult;
use crate::secret::SecretKey;

/// Length of an X25519 key in bytes.
pub const X25519_KEY_LEN: usize = 32;
/// Length of an Ed25519 key seed or public key in bytes.
pub const ED25519_KEY_LEN: usize = 32;
/// Length of an Ed25519 signature in bytes.
pub const ED25519_SIGNATURE_LEN: usize = 64;

/// An X25519 private key. It zeroizes on drop and has no `Debug`.
#[derive(Clone)]
pub struct X25519SecretKey {
    inner: StaticSecret,
}

impl X25519SecretKey {
    /// Wraps a raw 32-byte X25519 scalar. Clamping is done by the primitive crate.
    #[must_use]
    pub fn from_bytes(bytes: [u8; X25519_KEY_LEN]) -> Self {
        Self {
            inner: StaticSecret::from(bytes),
        }
    }

    /// Copies a 32-byte X25519 scalar from a slice.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidKeyLength`] when `bytes` is not 32 bytes long.
    pub fn from_slice(bytes: &[u8]) -> SgResult<Self> {
        let array: [u8; X25519_KEY_LEN] =
            bytes.try_into().map_err(|_| SgError::InvalidKeyLength)?;
        Ok(Self::from_bytes(array))
    }

    /// Exposes the raw 32-byte scalar for state serialisation only.
    #[must_use]
    pub fn expose_secret(&self) -> &[u8; X25519_KEY_LEN] {
        self.inner.as_bytes()
    }

    /// Derives the matching X25519 public key.
    #[must_use]
    pub fn public_key(&self) -> X25519PublicKey {
        X25519PublicKey(DalekPublicKey::from(&self.inner).to_bytes())
    }

    /// Computes an X25519 shared secret with a peer public key.
    ///
    /// # Errors
    /// Returns [`SgError::WeakPublicKey`] when the shared secret is all zeros,
    /// which happens with low-order peer points.
    pub fn diffie_hellman(&self, peer: &X25519PublicKey) -> SgResult<SecretKey> {
        let peer_key = DalekPublicKey::from(peer.0);
        let shared = self.inner.diffie_hellman(&peer_key);
        if !shared.was_contributory() {
            return Err(SgError::WeakPublicKey);
        }
        let mut bytes = shared.to_bytes();
        let key = SecretKey::from_bytes(bytes);
        bytes.zeroize();
        Ok(key)
    }
}

/// An X25519 public key.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct X25519PublicKey([u8; X25519_KEY_LEN]);

impl X25519PublicKey {
    /// Wraps raw public key bytes.
    #[must_use]
    pub const fn from_bytes(bytes: [u8; X25519_KEY_LEN]) -> Self {
        Self(bytes)
    }

    /// Copies public key bytes from a slice.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidKeyLength`] when `bytes` is not 32 bytes long.
    pub fn from_slice(bytes: &[u8]) -> SgResult<Self> {
        let array: [u8; X25519_KEY_LEN] =
            bytes.try_into().map_err(|_| SgError::InvalidKeyLength)?;
        Ok(Self(array))
    }

    /// Returns the raw public key bytes.
    #[must_use]
    pub const fn as_bytes(&self) -> &[u8; X25519_KEY_LEN] {
        &self.0
    }
}

/// An Ed25519 signing key. It zeroizes on drop and has no `Debug`.
pub struct Ed25519SigningKey {
    inner: SigningKey,
}

impl Ed25519SigningKey {
    /// Creates a signing key from a 32-byte seed. The temporary seed copy is
    /// cleared before returning.
    #[must_use]
    pub fn from_bytes(mut bytes: [u8; ED25519_KEY_LEN]) -> Self {
        let inner = SigningKey::from_bytes(&bytes);
        bytes.zeroize();
        Self { inner }
    }

    /// Copies a 32-byte Ed25519 seed from a slice.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidKeyLength`] when `bytes` is not 32 bytes long.
    pub fn from_slice(bytes: &[u8]) -> SgResult<Self> {
        let array: [u8; ED25519_KEY_LEN] =
            bytes.try_into().map_err(|_| SgError::InvalidKeyLength)?;
        Ok(Self::from_bytes(array))
    }

    /// Derives the matching Ed25519 public key.
    #[must_use]
    pub fn verifying_key(&self) -> Ed25519VerifyingKey {
        Ed25519VerifyingKey(self.inner.verifying_key().to_bytes())
    }

    /// Signs a message with Ed25519.
    ///
    /// # Errors
    /// Returns [`SgError::SigningFailed`] if the primitive crate fails to sign.
    pub fn sign(&self, message: &[u8]) -> SgResult<Ed25519Signature> {
        let signature = self
            .inner
            .try_sign(message)
            .map_err(|_| SgError::SigningFailed)?;
        Ok(Ed25519Signature(signature.to_bytes()))
    }
}

/// An Ed25519 public key.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Ed25519VerifyingKey([u8; ED25519_KEY_LEN]);

impl Ed25519VerifyingKey {
    /// Parses and validates raw Ed25519 public key bytes.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidPublicKey`] when the bytes are not a valid point.
    pub fn from_bytes(bytes: [u8; ED25519_KEY_LEN]) -> SgResult<Self> {
        let key = VerifyingKey::from_bytes(&bytes).map_err(|_| SgError::InvalidPublicKey)?;
        let mut out = [0_u8; ED25519_KEY_LEN];
        out.copy_from_slice(key.as_bytes());
        Ok(Self(out))
    }

    /// Copies and validates Ed25519 public key bytes from a slice.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidKeyLength`] for the wrong length, or
    /// [`SgError::InvalidPublicKey`] when the bytes are not a valid point.
    pub fn from_slice(bytes: &[u8]) -> SgResult<Self> {
        let array: [u8; ED25519_KEY_LEN] =
            bytes.try_into().map_err(|_| SgError::InvalidKeyLength)?;
        Self::from_bytes(array)
    }

    /// Returns the raw public key bytes.
    #[must_use]
    pub const fn as_bytes(&self) -> &[u8; ED25519_KEY_LEN] {
        &self.0
    }

    /// Checks an Ed25519 signature in strict mode (rejects weak keys and
    /// non-canonical encodings).
    ///
    /// # Errors
    /// Returns [`SgError::InvalidSignature`] when verification fails.
    pub fn verify_strict(&self, message: &[u8], signature: &Ed25519Signature) -> SgResult<()> {
        let key = VerifyingKey::from_bytes(&self.0).map_err(|_| SgError::InvalidPublicKey)?;
        let sig = Signature::from_bytes(&signature.0);
        key.verify_strict(message, &sig)
            .map_err(|_| SgError::InvalidSignature)
    }
}

/// An Ed25519 signature.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Ed25519Signature([u8; ED25519_SIGNATURE_LEN]);

impl Ed25519Signature {
    /// Wraps raw signature bytes.
    #[must_use]
    pub const fn from_bytes(bytes: [u8; ED25519_SIGNATURE_LEN]) -> Self {
        Self(bytes)
    }

    /// Copies signature bytes from a slice.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when `bytes` is not 64 bytes long.
    pub fn from_slice(bytes: &[u8]) -> SgResult<Self> {
        let array: [u8; ED25519_SIGNATURE_LEN] =
            bytes.try_into().map_err(|_| SgError::InvalidParameters)?;
        Ok(Self(array))
    }

    /// Returns the raw signature bytes.
    #[must_use]
    pub const fn as_bytes(&self) -> &[u8; ED25519_SIGNATURE_LEN] {
        &self.0
    }
}
