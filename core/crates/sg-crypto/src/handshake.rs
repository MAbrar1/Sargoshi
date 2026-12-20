//! @summary Hybrid PQXDH handshake with X25519 and ML-KEM-768, downgrade rejection and authenticated session start (SG:ENG-12, SG:ENG-13).

use sg_proto::SgError;
use sg_proto::initial::{InitialMessageHeader, initial_message_encode, initial_message_split};
use zeroize::{Zeroize, Zeroizing};

use crate::SgResult;
use crate::asymmetric::{Ed25519Signature, Ed25519VerifyingKey, X25519PublicKey, X25519SecretKey};
use crate::identity::{
    IDENTITY_DH_CONTEXT, IdentityKeys, PqSignedPreKey, VerifiedBundle, verify_bundle,
};
use crate::kdf::hkdf_sha256_key;
use crate::mlkem::{ML_KEM_768_ENCAPSULATION_KEY_LEN, ml_kem768_encapsulate};
use crate::prekeys::PreKeyRotation;
use crate::ratchet::RatchetState;
use crate::secret::SecretKey;

/// HKDF info label for the hybrid handshake secret (`Sargoshi/PQXDH/v1`).
pub const PQXDH_INFO: &[u8] = b"Sargoshi/PQXDH/v1";
/// Domain-separation prefix of 32 `0xFF` bytes before the key agreement inputs.
pub const PQXDH_DOMAIN_PREFIX: [u8; 32] = [0xFF; 32];
/// HKDF salt for the hybrid handshake secret (32 zero bytes).
pub const PQXDH_SALT: [u8; 32] = [0x00; 32];

fn random_x25519_secret() -> SgResult<X25519SecretKey> {
    let mut bytes = [0_u8; 32];
    getrandom::fill(&mut bytes).map_err(|_| SgError::RandomnessUnavailable)?;
    let secret = X25519SecretKey::from_bytes(bytes);
    bytes.zeroize();
    Ok(secret)
}

/// Derives the hybrid handshake secret with HKDF-SHA256 from the three or
/// four X25519 shared secrets and the ML-KEM-768 shared secret.
///
/// The HKDF input key material is `0xFF` repeated 32 times, then `DH1`, `DH2`,
/// `DH3`, optional `DH4`, then the KEM shared secret, with salt of 32 zero
/// bytes and info `Sargoshi/PQXDH/v1`.
///
/// # Errors
/// Returns an error only if HKDF rejects the 32-byte output length.
pub fn derive_pqxdh_key(
    dh1: &SecretKey,
    dh2: &SecretKey,
    dh3: &SecretKey,
    dh4: Option<&SecretKey>,
    kem_shared: &SecretKey,
) -> SgResult<SecretKey> {
    let mut ikm = Zeroizing::new(Vec::with_capacity(
        32 + 32 * 3 + if dh4.is_some() { 32 } else { 0 } + 32,
    ));
    ikm.extend_from_slice(&PQXDH_DOMAIN_PREFIX);
    ikm.extend_from_slice(dh1.expose_secret());
    ikm.extend_from_slice(dh2.expose_secret());
    ikm.extend_from_slice(dh3.expose_secret());
    if let Some(dh4) = dh4 {
        ikm.extend_from_slice(dh4.expose_secret());
    }
    ikm.extend_from_slice(kem_shared.expose_secret());
    hkdf_sha256_key(&PQXDH_SALT, ikm.as_slice(), PQXDH_INFO)
}

/// Builds the associated data for the first Double Ratchet message:
/// `IK_A_dh_pub || IK_B_dh_pub || encoded PQSPK public key`.
#[must_use]
pub fn pqxdh_associated_data(
    initiator_dh: &X25519PublicKey,
    responder_dh: &X25519PublicKey,
    pq_encapsulation_key: &[u8; ML_KEM_768_ENCAPSULATION_KEY_LEN],
) -> Vec<u8> {
    let mut ad = Vec::with_capacity(32 + 32 + ML_KEM_768_ENCAPSULATION_KEY_LEN);
    ad.extend_from_slice(initiator_dh.as_bytes());
    ad.extend_from_slice(responder_dh.as_bytes());
    ad.extend_from_slice(pq_encapsulation_key);
    ad
}

fn header_dh_signature_message(dh_key: &[u8; 32]) -> Vec<u8> {
    let mut message = Vec::with_capacity(IDENTITY_DH_CONTEXT.len().saturating_add(dh_key.len()));
    message.extend_from_slice(IDENTITY_DH_CONTEXT);
    message.extend_from_slice(dh_key);
    message
}

/// Result of starting a hybrid handshake on the initiator side.
///
/// It carries the initial message header, the associated data for the first
/// Double Ratchet message and the 32-byte session secret. The secret zeroizes
/// on drop and this type has no `Debug`.
pub struct HandshakeInitiation {
    header: InitialMessageHeader,
    associated_data: Vec<u8>,
    shared_secret: SecretKey,
    ephemeral: X25519SecretKey,
    remote_signed_prekey: X25519PublicKey,
}

impl HandshakeInitiation {
    /// Returns the initial message header to send to the responder.
    #[must_use]
    pub const fn header(&self) -> &InitialMessageHeader {
        &self.header
    }

    /// Returns the associated data for the first Double Ratchet message.
    #[must_use]
    pub fn associated_data(&self) -> &[u8] {
        &self.associated_data
    }

    /// Returns the derived hybrid session secret.
    #[must_use]
    pub const fn shared_secret(&self) -> &SecretKey {
        &self.shared_secret
    }

    /// Splits the result into the header, associated data and secret.
    ///
    /// The initial ratchet state is dropped and zeroized.
    #[must_use]
    pub fn into_parts(self) -> (InitialMessageHeader, Vec<u8>, SecretKey) {
        (self.header, self.associated_data, self.shared_secret)
    }

    /// Consumes the initiation and returns the initial header, associated data
    /// and the initiator Double Ratchet state ready for the first message.
    ///
    /// # Errors
    /// Returns a key agreement, HKDF or randomness error.
    pub fn into_session(self) -> SgResult<(InitialMessageHeader, Vec<u8>, RatchetState)> {
        let Self {
            header,
            associated_data,
            shared_secret,
            ephemeral,
            remote_signed_prekey,
        } = self;
        let ratchet = RatchetState::initiator(
            &shared_secret,
            ephemeral,
            remote_signed_prekey,
            &associated_data,
        )?;
        Ok((header, associated_data, ratchet))
    }
}

/// Result of accepting a hybrid handshake on the responder side. The secret
/// zeroizes on drop and this type has no `Debug`.
pub struct HandshakeAcceptance {
    shared_secret: SecretKey,
    associated_data: Vec<u8>,
    consumed_one_time_prekey_id: Option<u32>,
    initiator_signing_key: Ed25519VerifyingKey,
}

impl HandshakeAcceptance {
    /// Returns the derived hybrid session secret.
    #[must_use]
    pub const fn shared_secret(&self) -> &SecretKey {
        &self.shared_secret
    }

    /// Returns the associated data for the first Double Ratchet message.
    #[must_use]
    pub fn associated_data(&self) -> &[u8] {
        &self.associated_data
    }

    /// Returns the one-time prekey id removed by this acceptance, if any.
    #[must_use]
    pub const fn consumed_one_time_prekey_id(&self) -> Option<u32> {
        self.consumed_one_time_prekey_id
    }

    /// Returns the verified initiator identity signing key.
    #[must_use]
    pub const fn initiator_signing_key(&self) -> &Ed25519VerifyingKey {
        &self.initiator_signing_key
    }
}

fn verify_initiator_identity(header: &InitialMessageHeader) -> SgResult<Ed25519VerifyingKey> {
    let signing_key = Ed25519VerifyingKey::from_bytes(header.signing_key)?;
    let message = header_dh_signature_message(&header.dh_key);
    signing_key.verify_strict(&message, &Ed25519Signature::from_bytes(header.dh_signature))?;
    Ok(signing_key)
}

fn initiate_with_verified_bundle(
    identity: &IdentityKeys,
    verified: &VerifiedBundle,
    ephemeral: &X25519SecretKey,
) -> SgResult<HandshakeInitiation> {
    let pq = verified
        .pq_signed_prekey
        .as_ref()
        .ok_or(SgError::DowngradeDetected)?;
    let (ciphertext, kem_shared) = ml_kem768_encapsulate(pq.encapsulation_key.as_ref())?;

    let dh1 = identity.diffie_hellman(&verified.signed_prekey.public_key)?;
    let dh2 = ephemeral.diffie_hellman(&verified.dh_public_key)?;
    let dh3 = ephemeral.diffie_hellman(&verified.signed_prekey.public_key)?;
    let dh4 = match &verified.one_time_prekey {
        Some(opk) => Some(ephemeral.diffie_hellman(&opk.public_key)?),
        None => None,
    };
    let shared_secret = derive_pqxdh_key(&dh1, &dh2, &dh3, dh4.as_ref(), &kem_shared)?;

    let initiator_dh_public = identity.dh_public_key();
    let associated_data = pqxdh_associated_data(
        &initiator_dh_public,
        &verified.dh_public_key,
        pq.encapsulation_key.as_ref(),
    );
    let header = InitialMessageHeader {
        signing_key: *identity.signing_public_key().as_bytes(),
        dh_key: *initiator_dh_public.as_bytes(),
        dh_signature: *identity.dh_signature().as_bytes(),
        ephemeral_key: *ephemeral.public_key().as_bytes(),
        kem_ciphertext: ciphertext,
        signed_prekey_id: verified.signed_prekey.id,
        pq_signed_prekey_id: pq.id,
        one_time_prekey_id: verified.one_time_prekey.as_ref().map(|opk| opk.id),
    };

    Ok(HandshakeInitiation {
        header,
        associated_data,
        shared_secret,
        ephemeral: ephemeral.clone(),
        remote_signed_prekey: verified.signed_prekey.public_key,
    })
}

/// Starts a hybrid PQXDH handshake to the holder of `bundle`.
///
/// All bundle signatures are verified first. A bundle without a post-quantum
/// signed prekey is rejected with [`SgError::DowngradeDetected`]. The
/// initiator generates an ephemeral X25519 key, encapsulates to the
/// responder's ML-KEM-768 prekey and derives the hybrid secret.
///
/// # Errors
/// Returns a signature or key error from bundle verification, the ML-KEM
/// encapsulation, X25519 agreement or randomness.
pub fn initiate_handshake(
    identity: &IdentityKeys,
    bundle: &sg_proto::bundle::IdentityPublicBundle,
) -> SgResult<HandshakeInitiation> {
    let verified = verify_bundle(bundle)?;
    let ephemeral = random_x25519_secret()?;
    initiate_with_verified_bundle(identity, &verified, &ephemeral)
}

/// Accepts a hybrid PQXDH initial message on the responder side.
///
/// The responder verifies the initiator's identity DH signature, checks that
/// the header names its own post-quantum prekey and a valid signed prekey
/// (current or inside the grace period at time `now`), consumes the named
/// one-time prekey from `rotation`, and repeats the key agreement with ML-KEM-768
/// decapsulation.
///
/// Replays that reuse a one-time prekey fail with [`SgError::PreKeyMismatch`]
/// because that key was removed. Replays without a one-time prekey need the
/// replay cache owned by the transport and session layer.
///
/// # Errors
/// Returns [`SgError::PreKeyMismatch`] for an unknown prekey id,
/// [`SgError::InvalidSignature`] for a bad initiator signature, or a key
/// agreement error.
pub fn accept_handshake(
    identity: &IdentityKeys,
    rotation: &mut PreKeyRotation,
    pq_signed_prekey: &PqSignedPreKey,
    header: &InitialMessageHeader,
    now: u64,
) -> SgResult<HandshakeAcceptance> {
    let acceptance = compute_acceptance(identity, rotation, pq_signed_prekey, header, now)?;
    if let Some(id) = acceptance.consumed_one_time_prekey_id() {
        rotation
            .consume_one_time_prekey(id)
            .ok_or(SgError::PreKeyMismatch)?;
    }
    Ok(acceptance)
}

fn compute_acceptance(
    identity: &IdentityKeys,
    rotation: &PreKeyRotation,
    pq_signed_prekey: &PqSignedPreKey,
    header: &InitialMessageHeader,
    now: u64,
) -> SgResult<HandshakeAcceptance> {
    let initiator_signing_key = verify_initiator_identity(header)?;
    if header.pq_signed_prekey_id != pq_signed_prekey.id() {
        return Err(SgError::PreKeyMismatch);
    }

    let initiator_dh = X25519PublicKey::from_bytes(header.dh_key);
    let ephemeral = X25519PublicKey::from_bytes(header.ephemeral_key);
    let signed_prekey_secret = rotation
        .signed_prekey_secret(header.signed_prekey_id, now)
        .ok_or(SgError::PreKeyMismatch)?;
    let dh1 = signed_prekey_secret.diffie_hellman(&initiator_dh)?;
    let dh3 = signed_prekey_secret.diffie_hellman(&ephemeral)?;
    let dh2 = identity.diffie_hellman(&ephemeral)?;

    let one_time_prekey_id = header.one_time_prekey_id;
    let dh4 = match one_time_prekey_id {
        Some(id) => {
            let opk = rotation
                .one_time_prekey_secret(id)
                .ok_or(SgError::PreKeyMismatch)?;
            Some(opk.diffie_hellman(&ephemeral)?)
        }
        None => None,
    };

    let kem_shared = pq_signed_prekey.decapsulate(&header.kem_ciphertext)?;
    let shared_secret = derive_pqxdh_key(&dh1, &dh2, &dh3, dh4.as_ref(), &kem_shared)?;
    let associated_data = pqxdh_associated_data(
        &initiator_dh,
        &identity.dh_public_key(),
        pq_signed_prekey.encapsulation_key_bytes(),
    );

    Ok(HandshakeAcceptance {
        shared_secret,
        associated_data,
        consumed_one_time_prekey_id: one_time_prekey_id,
        initiator_signing_key,
    })
}

/// Starts a PQXDH session and returns the complete initial message (initial
/// header followed by the first Double Ratchet envelope) and the initiator
/// ratchet state.
///
/// The first envelope is encrypted under the handshake associated data, so the
/// responder can reject a stripped one-time prekey flag or a tampered ML-KEM
/// ciphertext before the one-time prekey is consumed.
///
/// # Errors
/// Returns the same errors as [`initiate_handshake`] plus encryption errors.
pub fn start_session(
    identity: &IdentityKeys,
    bundle: &sg_proto::bundle::IdentityPublicBundle,
    first_plaintext: &[u8],
) -> SgResult<(Vec<u8>, RatchetState)> {
    let initiation = initiate_handshake(identity, bundle)?;
    let (header, associated_data, mut ratchet) = initiation.into_session()?;
    let envelope = ratchet.encrypt(first_plaintext, &associated_data)?;
    Ok((initial_message_encode(&header, &envelope), ratchet))
}

/// Accepts a complete initial message, authenticates its first Double Ratchet
/// envelope under the handshake associated data, and only then removes the
/// named one-time prekey from `rotation`.
///
/// A wrong key, a stripped one-time prekey flag, a tampered ciphertext or a
/// tampered header fails authentication and leaves the one-time prekey in
/// place. A missing or empty first envelope returns
/// [`SgError::MalformedInitialMessage`].
///
/// # Errors
/// Returns the handshake errors, [`SgError::MalformedInitialMessage`] for bad
/// framing or an empty body, and ratchet decryption errors for a failed first
/// message.
pub fn accept_session(
    identity: &IdentityKeys,
    rotation: &mut PreKeyRotation,
    pq_signed_prekey: &PqSignedPreKey,
    initial_message: &[u8],
    now: u64,
) -> SgResult<(Vec<u8>, RatchetState, Option<u32>)> {
    let (header, body) = initial_message_split(initial_message)?;
    if body.is_empty() {
        return Err(SgError::MalformedInitialMessage);
    }
    let acceptance = compute_acceptance(identity, rotation, pq_signed_prekey, &header, now)?;
    let signed_prekey_secret = rotation
        .signed_prekey_secret(header.signed_prekey_id, now)
        .ok_or(SgError::PreKeyMismatch)?
        .clone();
    let mut ratchet = RatchetState::responder(
        acceptance.shared_secret(),
        signed_prekey_secret,
        acceptance.associated_data(),
    )?;
    let plaintext = ratchet.decrypt(body, acceptance.associated_data())?;
    let consumed = acceptance.consumed_one_time_prekey_id();
    if let Some(id) = consumed {
        rotation
            .consume_one_time_prekey(id)
            .ok_or(SgError::PreKeyMismatch)?;
    }
    Ok((plaintext, ratchet, consumed))
}
