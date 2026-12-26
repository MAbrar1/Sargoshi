//! @summary Identity keys, signed prekeys, one-time prekeys and signed bundle verification (SG:ENG-11).

use sg_proto::SgError;
use sg_proto::bundle::{
    BUNDLE_PQ_KEY_LEN, IdentityPublicBundle, OneTimePreKeyPublic, PqSignedPreKeyPublic,
    SignedPreKeyPublic,
};
use zeroize::Zeroize;

use crate::SgResult;
use crate::asymmetric::{
    Ed25519Signature, Ed25519SigningKey, Ed25519VerifyingKey, X25519PublicKey, X25519SecretKey,
};
use crate::kdf::hkdf_sha256_key;
use crate::mlkem::{
    ML_KEM_768_CIPHERTEXT_LEN, MlKem768DecapsulationKey, ml_kem768_validate_encapsulation_key,
};
use crate::secret::SecretKey;

/// Signature context for the identity DH key (`Sargoshi/IK-DH/v1`).
pub const IDENTITY_DH_CONTEXT: &[u8] = b"Sargoshi/IK-DH/v1";
/// Signature context for a signed prekey (`Sargoshi/SPK/v1`).
pub const SIGNED_PREKEY_CONTEXT: &[u8] = b"Sargoshi/SPK/v1";
/// Signature context for a post-quantum signed prekey (`Sargoshi/PQSPK/v1`).
pub const PQ_SIGNED_PREKEY_CONTEXT: &[u8] = b"Sargoshi/PQSPK/v1";
/// HKDF info label for the Ed25519 signing seed derived from an identity seed.
pub const IDENTITY_SIGNING_SEED_INFO: &[u8] = b"Sargoshi/Identity/v1/sign";
/// HKDF info label for the X25519 DH secret derived from an identity seed.
pub const IDENTITY_DH_SECRET_INFO: &[u8] = b"Sargoshi/Identity/v1/dh";
/// Length of an ML-KEM-768 encapsulation key in a post-quantum signed prekey.
pub const PQ_SIGNED_PREKEY_KEY_LEN: usize = BUNDLE_PQ_KEY_LEN;

fn random_array<const N: usize>() -> SgResult<[u8; N]> {
    let mut bytes = [0_u8; N];
    getrandom::fill(&mut bytes).map_err(|_| SgError::RandomnessUnavailable)?;
    Ok(bytes)
}

fn signature_input(context: &[u8], public: &[u8]) -> Vec<u8> {
    let mut message = Vec::with_capacity(context.len().saturating_add(public.len()));
    message.extend_from_slice(context);
    message.extend_from_slice(public);
    message
}

/// Long-term device identity: an Ed25519 signing key plus an X25519 DH key
/// signed by that signing key. It zeroizes on drop and has no `Debug`.
pub struct IdentityKeys {
    signing: Ed25519SigningKey,
    dh: X25519SecretKey,
    dh_signature: Ed25519Signature,
}

impl IdentityKeys {
    /// Generates a new identity from the operating system random source.
    ///
    /// # Errors
    /// Returns [`SgError::RandomnessUnavailable`] when the random source fails.
    pub fn generate() -> SgResult<Self> {
        let mut seed = random_array::<32>()?;
        let result = Self::from_seed(seed);
        seed.zeroize();
        result
    }

    /// Derives an identity deterministically from a 32-byte seed. The signing
    /// seed and the DH scalar use separate HKDF-SHA256 labels.
    ///
    /// # Errors
    /// Returns a key derivation error from [`hkdf_sha256_key`] or signing.
    pub fn from_seed(mut seed: [u8; 32]) -> SgResult<Self> {
        let signing_seed = hkdf_sha256_key(&[], &seed, IDENTITY_SIGNING_SEED_INFO);
        let dh_secret = hkdf_sha256_key(&[], &seed, IDENTITY_DH_SECRET_INFO);
        seed.zeroize();
        let signing_seed = signing_seed?;
        let dh_secret = dh_secret?;
        Self::from_keys(
            Ed25519SigningKey::from_bytes(*signing_seed.expose_secret()),
            X25519SecretKey::from_bytes(*dh_secret.expose_secret()),
        )
    }

    /// Builds an identity from existing signing and DH secret keys and signs
    /// the DH public key with the identity signing key.
    ///
    /// # Errors
    /// Returns [`SgError::SigningFailed`] when signing fails.
    pub fn from_keys(signing: Ed25519SigningKey, dh: X25519SecretKey) -> SgResult<Self> {
        let dh_public = dh.public_key();
        let message = signature_input(IDENTITY_DH_CONTEXT, dh_public.as_bytes());
        let dh_signature = signing.sign(&message)?;
        Ok(Self {
            signing,
            dh,
            dh_signature,
        })
    }

    /// Returns the Ed25519 public identity key.
    #[must_use]
    pub fn signing_public_key(&self) -> Ed25519VerifyingKey {
        self.signing.verifying_key()
    }

    /// Signs caller-supplied bytes with the identity signing key.
    ///
    /// # Errors
    /// Returns [`SgError::SigningFailed`] when signing fails.
    pub fn sign_message(&self, message: &[u8]) -> SgResult<Ed25519Signature> {
        self.signing.sign(message)
    }

    /// Returns the X25519 public identity DH key.
    #[must_use]
    pub fn dh_public_key(&self) -> X25519PublicKey {
        self.dh.public_key()
    }

    /// Returns the identity signature over the DH public key.
    #[must_use]
    pub const fn dh_signature(&self) -> &Ed25519Signature {
        &self.dh_signature
    }

    /// Computes an X25519 shared secret with the identity DH secret key.
    ///
    /// # Errors
    /// Returns [`SgError::WeakPublicKey`] for a low-order peer point.
    pub fn diffie_hellman(&self, peer: &X25519PublicKey) -> SgResult<SecretKey> {
        self.dh.diffie_hellman(peer)
    }

    /// Signs a post-quantum signed prekey for an ML-KEM-768 encapsulation key.
    ///
    /// # Errors
    /// Returns [`SgError::SigningFailed`] when signing fails.
    pub fn sign_pq_signed_prekey(
        &self,
        id: u32,
        encapsulation_key: [u8; PQ_SIGNED_PREKEY_KEY_LEN],
    ) -> SgResult<PqSignedPreKeyPublic> {
        let message = signature_input(PQ_SIGNED_PREKEY_CONTEXT, &encapsulation_key);
        let signature = self.signing.sign(&message)?;
        Ok(PqSignedPreKeyPublic {
            id,
            encapsulation_key,
            signature: *signature.as_bytes(),
        })
    }

    /// Builds the public bundle for this identity and the given signed prekey.
    /// The one-time prekey field stays empty; the server adds one on fetch.
    #[must_use]
    pub fn publish_bundle(
        &self,
        signed_prekey: &SignedPreKey,
        pq_signed_prekey: Option<PqSignedPreKeyPublic>,
    ) -> IdentityPublicBundle {
        IdentityPublicBundle {
            signing_key: *self.signing.verifying_key().as_bytes(),
            dh_key: *self.dh.public_key().as_bytes(),
            dh_signature: *self.dh_signature.as_bytes(),
            signed_prekey: signed_prekey.public_record(),
            pq_signed_prekey,
            one_time_prekey: None,
        }
    }
}

/// A signed prekey: an X25519 key pair, its id, creation time and signature by
/// the identity key. It zeroizes on drop and has no `Debug`.
pub struct SignedPreKey {
    secret: X25519SecretKey,
    public: SignedPreKeyPublic,
}

impl SignedPreKey {
    /// Generates a new signed prekey with a random X25519 secret.
    ///
    /// # Errors
    /// Returns [`SgError::RandomnessUnavailable`] or [`SgError::SigningFailed`].
    pub fn generate(identity: &IdentityKeys, id: u32, created_at: u64) -> SgResult<Self> {
        let mut secret_bytes = random_array::<32>()?;
        let secret = X25519SecretKey::from_bytes(secret_bytes);
        secret_bytes.zeroize();
        Self::from_secret(identity, secret, id, created_at)
    }

    /// Signs an existing X25519 secret as a signed prekey.
    ///
    /// # Errors
    /// Returns [`SgError::SigningFailed`] when signing fails.
    pub fn from_secret(
        identity: &IdentityKeys,
        secret: X25519SecretKey,
        id: u32,
        created_at: u64,
    ) -> SgResult<Self> {
        let public_key = *secret.public_key().as_bytes();
        let message = signature_input(SIGNED_PREKEY_CONTEXT, &public_key);
        let signature = identity.signing.sign(&message)?;
        Ok(Self {
            secret,
            public: SignedPreKeyPublic {
                id,
                public_key,
                created_at,
                signature: *signature.as_bytes(),
            },
        })
    }

    /// Returns the prekey identifier.
    #[must_use]
    pub const fn id(&self) -> u32 {
        self.public.id
    }

    /// Returns the creation time in seconds since the Unix epoch.
    #[must_use]
    pub const fn created_at(&self) -> u64 {
        self.public.created_at
    }

    /// Returns the public record published in a bundle.
    #[must_use]
    pub const fn public_record(&self) -> SignedPreKeyPublic {
        self.public
    }

    /// Returns the secret X25519 key for key agreement.
    #[must_use]
    pub const fn secret_key(&self) -> &X25519SecretKey {
        &self.secret
    }
}

/// A post-quantum signed prekey: an ML-KEM-768 key pair whose encapsulation
/// key is signed by the identity key. It zeroizes on drop and has no `Debug`.
pub struct PqSignedPreKey {
    key: MlKem768DecapsulationKey,
    public: PqSignedPreKeyPublic,
}

impl PqSignedPreKey {
    /// Generates a new ML-KEM-768 key pair and signs its encapsulation key
    /// under the identity key with the given prekey id.
    ///
    /// # Errors
    /// Returns [`SgError::RandomnessUnavailable`] or [`SgError::SigningFailed`].
    pub fn generate(identity: &IdentityKeys, id: u32) -> SgResult<Self> {
        let key = MlKem768DecapsulationKey::generate()?;
        Self::from_decapsulation_key(identity, id, key)
    }

    /// Signs an existing ML-KEM-768 decapsulation key as a post-quantum
    /// signed prekey.
    ///
    /// # Errors
    /// Returns [`SgError::SigningFailed`] when signing fails.
    pub fn from_decapsulation_key(
        identity: &IdentityKeys,
        id: u32,
        key: MlKem768DecapsulationKey,
    ) -> SgResult<Self> {
        let encapsulation_key = key.encapsulation_key_bytes();
        let public = identity.sign_pq_signed_prekey(id, encapsulation_key)?;
        Ok(Self { key, public })
    }

    /// Returns the prekey identifier.
    #[must_use]
    pub const fn id(&self) -> u32 {
        self.public.id
    }

    /// Returns the public record published in a bundle.
    #[must_use]
    pub fn public_record(&self) -> PqSignedPreKeyPublic {
        self.public.clone()
    }

    /// Returns the ML-KEM-768 encapsulation key bytes carried in the bundle.
    #[must_use]
    pub const fn encapsulation_key_bytes(&self) -> &[u8; PQ_SIGNED_PREKEY_KEY_LEN] {
        &self.public.encapsulation_key
    }

    /// Returns the decapsulation key for persistence and key agreement.
    #[must_use]
    pub const fn decapsulation_key(&self) -> &MlKem768DecapsulationKey {
        &self.key
    }

    /// Decapsulates an ML-KEM-768 ciphertext inside the initial message.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when the ciphertext length is
    /// wrong.
    pub fn decapsulate(&self, ciphertext: &[u8; ML_KEM_768_CIPHERTEXT_LEN]) -> SgResult<SecretKey> {
        self.key.decapsulate(ciphertext)
    }
}

/// A one-time prekey: an X25519 key pair with an identifier. It zeroizes on
/// drop and has no `Debug`.
pub struct OneTimePreKey {
    id: u32,
    secret: X25519SecretKey,
}

impl OneTimePreKey {
    /// Generates a new one-time prekey with a random X25519 secret.
    ///
    /// # Errors
    /// Returns [`SgError::RandomnessUnavailable`] when the random source fails.
    pub fn generate(id: u32) -> SgResult<Self> {
        let mut secret_bytes = random_array::<32>()?;
        let secret = X25519SecretKey::from_bytes(secret_bytes);
        secret_bytes.zeroize();
        Ok(Self { id, secret })
    }

    /// Wraps an existing X25519 secret as a one-time prekey.
    #[must_use]
    pub const fn from_secret(id: u32, secret: X25519SecretKey) -> Self {
        Self { id, secret }
    }

    /// Returns the prekey identifier.
    #[must_use]
    pub const fn id(&self) -> u32 {
        self.id
    }

    /// Returns the public record published in a bundle.
    #[must_use]
    pub fn public_record(&self) -> OneTimePreKeyPublic {
        OneTimePreKeyPublic {
            id: self.id,
            public_key: *self.secret.public_key().as_bytes(),
        }
    }

    /// Returns the secret X25519 key for key agreement.
    #[must_use]
    pub const fn secret_key(&self) -> &X25519SecretKey {
        &self.secret
    }
}

/// Verified signed prekey details.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct VerifiedSignedPreKey {
    /// Prekey identifier carried in the bundle.
    pub id: u32,
    /// X25519 public key.
    pub public_key: X25519PublicKey,
    /// Creation time in seconds since the Unix epoch.
    pub created_at: u64,
}

/// Verified post-quantum signed prekey details.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VerifiedPqSignedPreKey {
    /// Prekey identifier carried in the bundle.
    pub id: u32,
    /// ML-KEM-768 encapsulation key.
    pub encapsulation_key: Box<[u8; PQ_SIGNED_PREKEY_KEY_LEN]>,
}

/// Verified one-time prekey details. One-time prekeys carry no signature.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct VerifiedOneTimePreKey {
    /// Prekey identifier carried in the bundle.
    pub id: u32,
    /// X25519 public key.
    pub public_key: X25519PublicKey,
}

/// A public bundle after key parsing and signature verification.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct VerifiedBundle {
    /// Ed25519 identity signing key of the publisher.
    pub signing_key: Ed25519VerifyingKey,
    /// X25519 identity DH public key of the publisher.
    pub dh_public_key: X25519PublicKey,
    /// Signed prekey of the publisher.
    pub signed_prekey: VerifiedSignedPreKey,
    /// Optional post-quantum signed prekey after its signature check.
    pub pq_signed_prekey: Option<VerifiedPqSignedPreKey>,
    /// Optional one-time prekey.
    pub one_time_prekey: Option<VerifiedOneTimePreKey>,
}

/// Verifies the identity DH key signature, the signed prekey signature and,
/// when present, the post-quantum signed prekey signature. It validates the
/// Ed25519 signing key encoding and returns typed keys.
///
/// The one-time prekey is not signed by specification; key agreement rejects
/// weak one-time prekeys later.
///
/// # Errors
/// Returns [`SgError::InvalidPublicKey`] for a bad signing key and
/// [`SgError::InvalidSignature`] for a failed signature check.
pub fn verify_bundle(bundle: &IdentityPublicBundle) -> SgResult<VerifiedBundle> {
    let signing_key = Ed25519VerifyingKey::from_bytes(bundle.signing_key)?;

    let dh_message = signature_input(IDENTITY_DH_CONTEXT, &bundle.dh_key);
    signing_key.verify_strict(
        &dh_message,
        &Ed25519Signature::from_bytes(bundle.dh_signature),
    )?;

    let spk_message = signature_input(SIGNED_PREKEY_CONTEXT, &bundle.signed_prekey.public_key);
    signing_key.verify_strict(
        &spk_message,
        &Ed25519Signature::from_bytes(bundle.signed_prekey.signature),
    )?;

    let pq_signed_prekey = match &bundle.pq_signed_prekey {
        Some(pq) => {
            let pq_message = signature_input(PQ_SIGNED_PREKEY_CONTEXT, &pq.encapsulation_key);
            signing_key.verify_strict(&pq_message, &Ed25519Signature::from_bytes(pq.signature))?;
            ml_kem768_validate_encapsulation_key(&pq.encapsulation_key)?;
            Some(VerifiedPqSignedPreKey {
                id: pq.id,
                encapsulation_key: Box::new(pq.encapsulation_key),
            })
        }
        None => None,
    };

    Ok(VerifiedBundle {
        signing_key,
        dh_public_key: X25519PublicKey::from_bytes(bundle.dh_key),
        signed_prekey: VerifiedSignedPreKey {
            id: bundle.signed_prekey.id,
            public_key: X25519PublicKey::from_bytes(bundle.signed_prekey.public_key),
            created_at: bundle.signed_prekey.created_at,
        },
        pq_signed_prekey,
        one_time_prekey: bundle.one_time_prekey.map(|opk| VerifiedOneTimePreKey {
            id: opk.id,
            public_key: X25519PublicKey::from_bytes(opk.public_key),
        }),
    })
}
