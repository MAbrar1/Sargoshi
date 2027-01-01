//! @summary Safe stateless FFI state blobs and operations for identity, prekeys, sessions, safety numbers, backup keys and Vault keys (SG:ENG-15).
use sg_crypto::aead::{chacha20poly1305_decrypt, chacha20poly1305_encrypt};
use sg_crypto::asymmetric::{Ed25519Signature, Ed25519VerifyingKey, X25519SecretKey};
use sg_crypto::handshake::{accept_session, initiate_handshake, pqxdh_associated_data};
use sg_crypto::identity::{IdentityKeys, OneTimePreKey, PqSignedPreKey, SignedPreKey};
use sg_crypto::mlkem::MlKem768DecapsulationKey;
use sg_crypto::prekeys::{OPK_TARGET_COUNT, PreKeyRotation};
use sg_crypto::ratchet::RatchetState;
use sg_crypto::recovery::{backup_key_from_phrase, backup_phrase_generate, backup_wordlist};
use sg_crypto::safety::{safety_number, safety_party_from_qr};
use sg_crypto::secret::SecretKey;
use sg_crypto::vault::vault_pin_key;
use sg_crypto::{KEY_LEN, NONCE_LEN, SgResult};
use sg_proto::SgError;
use sg_proto::bundle::{bundle_decode, bundle_encode};
use sg_proto::initial::{initial_message_encode, initial_message_split};
use sg_proto::vault::VaultKdfBlob;
use zeroize::{Zeroize, Zeroizing};

/// Secret or session bytes that zeroize when dropped inside Rust.
pub type SecretBytes = Zeroizing<Vec<u8>>;

const IDENTITY_MAGIC: [u8; 4] = *b"SGID";
const IDENTITY_VERSION: u8 = 1;
const IDENTITY_BLOB_LEN: usize = 4 + 1 + 32;
const IDENTITY_PUBLIC_MAGIC: [u8; 4] = *b"SGIP";
const IDENTITY_PUBLIC_VERSION: u8 = 1;
const IDENTITY_PUBLIC_LEN: usize = 4 + 1 + 32 + 32 + 64;

const PREKEY_MAGIC: [u8; 4] = *b"SGPK";
const PREKEY_VERSION: u8 = 1;
const PREKEY_FLAG_PREVIOUS: u8 = 0x01;
const PREKEY_BASE_LEN: usize = 4 + 1 + 1 + 4 + 8 + 32 + 4 + 64 + 4 + 4;
const PREKEY_PREVIOUS_LEN: usize = 4 + 8 + 32;
const PREKEY_OPK_LEN: usize = 4 + 32;

const SESSION_MAGIC: [u8; 4] = *b"SGSB";
const SESSION_VERSION: u8 = 1;

struct Cursor<'a> {
    bytes: &'a [u8],
    offset: usize,
}

impl<'a> Cursor<'a> {
    fn new(bytes: &'a [u8]) -> Self {
        Self { bytes, offset: 0 }
    }

    fn read<const N: usize>(&mut self) -> SgResult<[u8; N]> {
        let end = self
            .offset
            .checked_add(N)
            .ok_or(SgError::InvalidParameters)?;
        let slice = self
            .bytes
            .get(self.offset..end)
            .ok_or(SgError::InvalidParameters)?;
        let array: [u8; N] = slice.try_into().map_err(|_| SgError::InvalidParameters)?;
        self.offset = end;
        Ok(array)
    }

    fn read_u8(&mut self) -> SgResult<u8> {
        let value = *self
            .bytes
            .get(self.offset)
            .ok_or(SgError::InvalidParameters)?;
        self.offset = self
            .offset
            .checked_add(1)
            .ok_or(SgError::InvalidParameters)?;
        Ok(value)
    }

    fn read_u32(&mut self) -> SgResult<u32> {
        Ok(u32::from_be_bytes(self.read::<4>()?))
    }

    fn read_u64(&mut self) -> SgResult<u64> {
        Ok(u64::from_be_bytes(self.read::<8>()?))
    }

    fn read_secret(&mut self) -> SgResult<[u8; 32]> {
        self.read::<32>()
    }

    fn read_slice(&mut self, len: usize) -> SgResult<&'a [u8]> {
        let end = self
            .offset
            .checked_add(len)
            .ok_or(SgError::InvalidParameters)?;
        let slice = self
            .bytes
            .get(self.offset..end)
            .ok_or(SgError::InvalidParameters)?;
        self.offset = end;
        Ok(slice)
    }

    fn remaining(&self) -> &'a [u8] {
        self.bytes.get(self.offset..).unwrap_or(&[])
    }

    fn finish(&self) -> SgResult<()> {
        if self.offset == self.bytes.len() {
            Ok(())
        } else {
            Err(SgError::InvalidParameters)
        }
    }
}

fn unix_time() -> u64 {
    std::time::SystemTime::now()
        .duration_since(std::time::UNIX_EPOCH)
        .map(|duration| duration.as_secs())
        .unwrap_or(0)
}

fn encode_identity_secret(seed: &[u8; 32]) -> SecretBytes {
    let mut out = Zeroizing::new(Vec::with_capacity(IDENTITY_BLOB_LEN));
    out.extend_from_slice(&IDENTITY_MAGIC);
    out.push(IDENTITY_VERSION);
    out.extend_from_slice(seed);
    out
}

fn decode_identity_secret(blob: &[u8]) -> SgResult<IdentityKeys> {
    let mut cursor = Cursor::new(blob);
    if cursor.read::<4>()? != IDENTITY_MAGIC || cursor.read_u8()? != IDENTITY_VERSION {
        return Err(SgError::InvalidParameters);
    }
    let mut seed = cursor.read_secret()?;
    cursor.finish()?;
    let identity = IdentityKeys::from_seed(seed);
    seed.zeroize();
    identity
}

fn encode_identity_public(identity: &IdentityKeys) -> Vec<u8> {
    let mut out = Vec::with_capacity(IDENTITY_PUBLIC_LEN);
    out.extend_from_slice(&IDENTITY_PUBLIC_MAGIC);
    out.push(IDENTITY_PUBLIC_VERSION);
    out.extend_from_slice(identity.signing_public_key().as_bytes());
    out.extend_from_slice(identity.dh_public_key().as_bytes());
    out.extend_from_slice(identity.dh_signature().as_bytes());
    out
}

fn encode_prekey_secrets(rotation: &PreKeyRotation, pq: &PqSignedPreKey) -> SgResult<SecretBytes> {
    let flags = u8::from(rotation.previous_signed_prekey().is_some());
    let opk_count =
        u32::try_from(rotation.one_time_prekeys().len()).map_err(|_| SgError::InvalidParameters)?;
    let capacity = PREKEY_BASE_LEN
        + if flags == 0 { 0 } else { PREKEY_PREVIOUS_LEN }
        + usize::try_from(opk_count)
            .map_err(|_| SgError::InvalidParameters)?
            .saturating_mul(PREKEY_OPK_LEN);
    let mut out = Zeroizing::new(Vec::with_capacity(capacity));
    out.extend_from_slice(&PREKEY_MAGIC);
    out.push(PREKEY_VERSION);
    out.push(flags);
    let spk = rotation.current_signed_prekey();
    out.extend_from_slice(&spk.id().to_be_bytes());
    out.extend_from_slice(&spk.created_at().to_be_bytes());
    out.extend_from_slice(spk.secret_key().expose_secret());
    out.extend_from_slice(&pq.id().to_be_bytes());
    let pq_seed = pq.decapsulation_key().to_seed();
    out.extend_from_slice(pq_seed.as_ref());
    out.extend_from_slice(&rotation.next_opk_id().to_be_bytes());
    out.extend_from_slice(&opk_count.to_be_bytes());
    if let Some((previous, retired_at)) = rotation.previous_signed_prekey() {
        out.extend_from_slice(&previous.id().to_be_bytes());
        out.extend_from_slice(&retired_at.to_be_bytes());
        out.extend_from_slice(previous.secret_key().expose_secret());
    }
    for opk in rotation.one_time_prekeys() {
        out.extend_from_slice(&opk.id().to_be_bytes());
        out.extend_from_slice(opk.secret_key().expose_secret());
    }
    Ok(out)
}

fn decode_prekey_secrets(
    identity: &IdentityKeys,
    blob: &[u8],
) -> SgResult<(PreKeyRotation, PqSignedPreKey)> {
    let mut cursor = Cursor::new(blob);
    if cursor.read::<4>()? != PREKEY_MAGIC || cursor.read_u8()? != PREKEY_VERSION {
        return Err(SgError::InvalidParameters);
    }
    let flags = cursor.read_u8()?;
    if flags & !PREKEY_FLAG_PREVIOUS != 0 {
        return Err(SgError::InvalidParameters);
    }
    let spk_id = cursor.read_u32()?;
    let spk_created_at = cursor.read_u64()?;
    let mut spk_secret = cursor.read_secret()?;
    let current_signed_prekey = SignedPreKey::from_secret(
        identity,
        X25519SecretKey::from_bytes(spk_secret),
        spk_id,
        spk_created_at,
    )?;
    spk_secret.zeroize();

    let pq_id = cursor.read_u32()?;
    let pq_seed = cursor.read::<64>()?;
    let pq_key = MlKem768DecapsulationKey::from_seed(pq_seed);
    let pq = PqSignedPreKey::from_decapsulation_key(identity, pq_id, pq_key)?;

    let next_opk_id = cursor.read_u32()?;
    let opk_count = cursor.read_u32()?;
    let opk_count_usize = usize::try_from(opk_count).map_err(|_| SgError::InvalidParameters)?;
    if opk_count_usize > OPK_TARGET_COUNT {
        return Err(SgError::InvalidParameters);
    }

    let previous_signed_prekey = if flags & PREKEY_FLAG_PREVIOUS != 0 {
        let previous_id = cursor.read_u32()?;
        let retired_at = cursor.read_u64()?;
        let mut previous_secret = cursor.read_secret()?;
        let previous = SignedPreKey::from_secret(
            identity,
            X25519SecretKey::from_bytes(previous_secret),
            previous_id,
            retired_at,
        )?;
        previous_secret.zeroize();
        Some((previous, retired_at))
    } else {
        None
    };

    let mut one_time_prekeys = Vec::with_capacity(opk_count_usize);
    for _ in 0..opk_count_usize {
        let id = cursor.read_u32()?;
        let mut secret = cursor.read_secret()?;
        let key = X25519SecretKey::from_bytes(secret);
        secret.zeroize();
        one_time_prekeys.push(OneTimePreKey::from_secret(id, key));
    }
    cursor.finish()?;
    let rotation = PreKeyRotation::from_parts(
        current_signed_prekey,
        previous_signed_prekey,
        one_time_prekeys,
        next_opk_id,
    )?;
    Ok((rotation, pq))
}

fn encode_session_blob(associated_data: &[u8], state: &RatchetState) -> SgResult<SecretBytes> {
    let ad_len = u32::try_from(associated_data.len()).map_err(|_| SgError::InvalidParameters)?;
    let state_bytes = state.serialize();
    let mut out = Zeroizing::new(Vec::with_capacity(
        4 + 1 + 4 + associated_data.len() + state_bytes.len(),
    ));
    out.extend_from_slice(&SESSION_MAGIC);
    out.push(SESSION_VERSION);
    out.extend_from_slice(&ad_len.to_be_bytes());
    out.extend_from_slice(associated_data);
    out.extend_from_slice(state_bytes.as_slice());
    Ok(out)
}

fn decode_session_blob(blob: &[u8]) -> SgResult<(Vec<u8>, RatchetState)> {
    let mut cursor = Cursor::new(blob);
    if cursor.read::<4>()? != SESSION_MAGIC || cursor.read_u8()? != SESSION_VERSION {
        return Err(SgError::InvalidParameters);
    }
    let ad_len = usize::try_from(cursor.read_u32()?).map_err(|_| SgError::InvalidParameters)?;
    let associated_data = cursor.read_slice(ad_len)?.to_vec();
    let state = RatchetState::deserialize(cursor.remaining())?;
    Ok((associated_data, state))
}

/// Creates a new identity seed blob and its public identity blob.
///
/// # Errors
/// Returns an error when the operating system random source fails.
pub fn create_identity() -> SgResult<(SecretBytes, Vec<u8>)> {
    let mut seed = [0_u8; 32];
    getrandom::fill(&mut seed).map_err(|_| SgError::RandomnessUnavailable)?;
    let identity = IdentityKeys::from_seed(seed)?;
    let secret_blob = encode_identity_secret(&seed);
    seed.zeroize();
    let public_blob = encode_identity_public(&identity);
    Ok((secret_blob, public_blob))
}

/// Generates a signed prekey, an ML-KEM-768 post-quantum signed prekey and
/// `opk_count` one-time prekeys, returning the encrypted-storage secrets blob
/// and the public upload bundle (without a one-time prekey).
///
/// # Errors
/// Returns a key generation error or [`SgError::InvalidParameters`] for bad
/// counts or malformed identity blobs.
pub fn prekeys_generate(
    identity_secret: &[u8],
    spk_id: u32,
    opk_start_id: u32,
    opk_count: u32,
) -> SgResult<(SecretBytes, Vec<u8>)> {
    let identity = decode_identity_secret(identity_secret)?;
    let opk_count_usize = usize::try_from(opk_count).map_err(|_| SgError::InvalidParameters)?;
    let rotation = PreKeyRotation::initialize_with_count(
        &identity,
        spk_id,
        opk_start_id,
        opk_count_usize,
        unix_time(),
    )?;
    let pq = PqSignedPreKey::generate(&identity, spk_id)?;
    let bundle = rotation.publish_bundle(&identity, Some(pq.public_record()));
    let bundle_bytes = bundle_encode(&bundle);
    let secret_blob = encode_prekey_secrets(&rotation, &pq)?;
    Ok((secret_blob, bundle_bytes))
}

/// Starts a PQXDH session to `remote_bundle`, attaches an empty first Double
/// Ratchet message, and returns the session blob and the initial message.
///
/// # Errors
/// Returns bundle, handshake, ratchet or randomness errors.
pub fn session_start(
    identity_secret: &[u8],
    remote_bundle: &[u8],
) -> SgResult<(SecretBytes, Vec<u8>)> {
    let identity = decode_identity_secret(identity_secret)?;
    let bundle = sg_proto::bundle::bundle_decode(remote_bundle)?;
    let initiation = initiate_handshake(&identity, &bundle)?;
    let (header, associated_data, mut ratchet) = initiation.into_session()?;
    let envelope = ratchet.encrypt(&[], &associated_data)?;
    let initial_message = initial_message_encode(&header, &envelope);
    let session_blob = encode_session_blob(&associated_data, &ratchet)?;
    Ok((session_blob, initial_message))
}

/// Accepts an initial message and returns the responder session blob and the
/// big-endian u32 list of consumed one-time prekey ids. The one-time prekey is
/// consumed only after the first Double Ratchet message authenticates.
///
/// # Errors
/// Returns handshake, prekey, ratchet or malformed-blob errors.
pub fn session_accept(
    identity_secret: &[u8],
    prekey_secrets: &[u8],
    initial_message: &[u8],
) -> SgResult<(SecretBytes, Vec<u8>)> {
    let identity = decode_identity_secret(identity_secret)?;
    let (mut rotation, pq) = decode_prekey_secrets(&identity, prekey_secrets)?;
    let (header, _) = initial_message_split(initial_message)?;
    let associated_data = pqxdh_associated_data(
        &sg_crypto::asymmetric::X25519PublicKey::from_bytes(header.dh_key),
        &identity.dh_public_key(),
        pq.encapsulation_key_bytes(),
    );
    let (_, ratchet, consumed) =
        accept_session(&identity, &mut rotation, &pq, initial_message, unix_time())?;
    let mut consumed_bytes = Vec::with_capacity(if consumed.is_some() { 4 } else { 0 });
    if let Some(id) = consumed {
        consumed_bytes.extend_from_slice(&id.to_be_bytes());
    }
    let session_blob = encode_session_blob(&associated_data, &ratchet)?;
    Ok((session_blob, consumed_bytes))
}

/// Encrypts one plaintext with the session and returns the new session blob
/// and the envelope.
///
/// # Errors
/// Returns malformed-state, ratchet or encryption errors.
pub fn session_encrypt(session_blob: &[u8], plaintext: &[u8]) -> SgResult<(SecretBytes, Vec<u8>)> {
    let (associated_data, mut ratchet) = decode_session_blob(session_blob)?;
    let envelope = ratchet.encrypt(plaintext, &associated_data)?;
    let next_blob = encode_session_blob(&associated_data, &ratchet)?;
    Ok((next_blob, envelope))
}

/// Decrypts one envelope with the session and returns the new session blob and
/// plaintext.
///
/// # Errors
/// Returns malformed-state, replay, skipped-key, ratchet or decryption errors.
pub fn session_decrypt(
    session_blob: &[u8],
    envelope: &[u8],
) -> SgResult<(SecretBytes, Zeroizing<Vec<u8>>)> {
    let (associated_data, mut ratchet) = decode_session_blob(session_blob)?;
    let plaintext = ratchet.decrypt(envelope, &associated_data)?;
    let next_blob = encode_session_blob(&associated_data, &ratchet)?;
    Ok((next_blob, Zeroizing::new(plaintext)))
}

/// Parses two safety QR payloads (UTF-8) and returns the 60-digit safety
/// number as UTF-8 bytes.
///
/// # Errors
/// Returns [`SgError::MalformedSafetyQr`] for an invalid payload.
pub fn safety_number_from_qr(local_party: &[u8], remote_party: &[u8]) -> SgResult<String> {
    let local_text = std::str::from_utf8(local_party).map_err(|_| SgError::MalformedSafetyQr)?;
    let remote_text = std::str::from_utf8(remote_party).map_err(|_| SgError::MalformedSafetyQr)?;
    let local = safety_party_from_qr(local_text)?;
    let remote = safety_party_from_qr(remote_text)?;
    Ok(safety_number(&local, &remote))
}

/// Generates a fresh 24-word English BIP-39 recovery phrase.
///
/// # Errors
/// Returns [`SgError::RandomnessUnavailable`] or [`SgError::InvalidParameters`].
pub fn recovery_phrase_generate() -> SgResult<Zeroizing<String>> {
    backup_phrase_generate()
}

/// Returns the English BIP-39 word list as space-separated words.
pub fn recovery_wordlist() -> String {
    backup_wordlist().join(" ")
}

/// Derives the 32-byte backup key from a UTF-8 recovery phrase.
///
/// # Errors
/// Returns [`SgError::MalformedRecoveryPhrase`] for an invalid phrase.
pub fn recovery_key_from_phrase(phrase: &[u8]) -> SgResult<SecretBytes> {
    let text = std::str::from_utf8(phrase).map_err(|_| SgError::MalformedRecoveryPhrase)?;
    let key = backup_key_from_phrase(text)?;
    Ok(Zeroizing::new(key.expose_secret().to_vec()))
}

fn chunk_key(key: &[u8]) -> SgResult<SecretKey> {
    let source: [u8; KEY_LEN] = key.try_into().map_err(|_| SgError::InvalidKeyLength)?;
    Ok(SecretKey::from_bytes(source))
}

fn chunk_nonce(nonce: &[u8]) -> SgResult<[u8; NONCE_LEN]> {
    nonce.try_into().map_err(|_| SgError::InvalidNonceLength)
}

/// Signs arbitrary bytes with the device identity Ed25519 signing key.
///
/// # Errors
/// Returns an invalid blob, length or signing error.
pub fn sign_message(identity_secret: &[u8], message: &[u8]) -> SgResult<Vec<u8>> {
    let identity = decode_identity_secret(identity_secret)?;
    let signature = identity.sign_message(message)?;
    Ok(signature.as_bytes().to_vec())
}

/// Verifies an Ed25519 signature over arbitrary bytes with a raw 32-byte public key.
///
/// # Errors
/// Returns an invalid key, signature length or verification error.
pub fn verify_message(public_key: &[u8], message: &[u8], signature: &[u8]) -> SgResult<()> {
    let key = Ed25519VerifyingKey::from_slice(public_key)?;
    let signature = Ed25519Signature::from_slice(signature)?;
    key.verify_strict(message, &signature)
}

/// Returns the 32-byte Ed25519 identity signing key from a v1 `SGKB` bundle.
///
/// # Errors
/// Returns a malformed bundle error when the bundle cannot be decoded.
pub fn bundle_signing_key(bundle: &[u8]) -> SgResult<Vec<u8>> {
    let parsed = bundle_decode(bundle)?;
    Ok(parsed.signing_key.to_vec())
}

/// Creates an encrypted backup archive under a 32-byte backup key and monotonic
/// snapshot counter.
///
/// # Errors
/// Returns key, counter or archive errors.
pub fn backup_archive_create(key: &[u8], counter: u64, payload: &[u8]) -> SgResult<Vec<u8>> {
    let key = chunk_key(key)?;
    sg_backup::create_archive(&key, payload, counter)
}

/// Restores an encrypted backup archive under a 32-byte backup key.
///
/// # Errors
/// Returns key, decryption or archive errors.
pub fn backup_archive_restore(key: &[u8], archive: &[u8]) -> SgResult<SecretBytes> {
    let key = chunk_key(key)?;
    let payload = Zeroizing::new(sg_backup::restore_archive(&key, archive)?);
    Ok(payload)
}

/// Encrypts one backup chunk with ChaCha20-Poly1305 under a 32-byte key and
/// 12-byte nonce with caller-supplied associated data.
///
/// # Errors
/// Returns key, nonce or AEAD errors.
pub fn backup_encrypt_chunk(
    key: &[u8],
    nonce: &[u8],
    aad: &[u8],
    plaintext: &[u8],
) -> SgResult<Vec<u8>> {
    let key = chunk_key(key)?;
    let nonce = chunk_nonce(nonce)?;
    chacha20poly1305_encrypt(&key, &nonce, aad, plaintext)
}

/// Decrypts one backup chunk with ChaCha20-Poly1305.
///
/// # Errors
/// Returns key, nonce or decryption errors.
pub fn backup_decrypt_chunk(
    key: &[u8],
    nonce: &[u8],
    aad: &[u8],
    ciphertext: &[u8],
) -> SgResult<Zeroizing<Vec<u8>>> {
    let key = chunk_key(key)?;
    let nonce = chunk_nonce(nonce)?;
    Ok(Zeroizing::new(chacha20poly1305_decrypt(
        &key, &nonce, aad, ciphertext,
    )?))
}

/// Derives the 32-byte Vault PIN key from a PIN and a 37-byte `VaultKdfBlob`.
///
/// # Errors
/// Returns blob, parameter, salt or output-length errors.
pub fn vault_key_derive(pin: &[u8], blob: &[u8]) -> SgResult<SecretBytes> {
    let blob = VaultKdfBlob::decode(blob)?;
    let key = vault_pin_key(pin, &blob)?;
    Ok(Zeroizing::new(key.expose_secret().to_vec()))
}

#[cfg(test)]
mod tests {
    use sg_crypto::asymmetric::Ed25519Signature;
    use sg_crypto::identity::IdentityKeys;

    use super::{
        backup_archive_create, backup_archive_restore, bundle_signing_key, create_identity,
        prekeys_generate, sign_message, verify_message,
    };

    #[test]
    fn sign_message_matches_identity_signing_key() -> Result<(), String> {
        let (secret, _public) = create_identity().map_err(|error| format!("{error:?}"))?;
        let Some(seed_slice) = secret.get(5..37) else {
            return Err("identity secret is too short".to_owned());
        };
        let seed: [u8; 32] = seed_slice
            .try_into()
            .map_err(|_| "identity seed length".to_owned())?;
        let identity = IdentityKeys::from_seed(seed).map_err(|error| format!("{error:?}"))?;
        let message = b"Sargoshi/DeviceApproval/v1approval-1:approve";
        let signature = sign_message(&secret, message).map_err(|error| format!("{error:?}"))?;
        let parsed =
            Ed25519Signature::from_slice(&signature).map_err(|error| format!("{error:?}"))?;
        identity
            .signing_public_key()
            .verify_strict(message, &parsed)
            .map_err(|error| format!("{error:?}"))?;
        Ok(())
    }

    #[test]
    fn verify_message_accepts_real_signature_and_rejects_tampering() -> Result<(), String> {
        let (secret, public) = create_identity().map_err(|error| format!("{error:?}"))?;
        let public_key = public
            .get(5..37)
            .ok_or_else(|| "identity public blob is too short".to_owned())?;
        let message = b"Sargoshi/RemoteWipe/v1wipe-1:dev-target:dev-trusted";
        let signature = sign_message(&secret, message).map_err(|error| format!("{error:?}"))?;
        verify_message(public_key, message, &signature)
            .map_err(|error| format!("valid signature rejected: {error:?}"))?;
        let tampered = b"Sargoshi/RemoteWipe/v1wipe-2:dev-target:dev-trusted";
        if verify_message(public_key, tampered, &signature).is_ok() {
            return Err("tampered message must not verify".to_owned());
        }
        if verify_message(public_key, message, &[0_u8; 64]).is_ok() {
            return Err("forged signature must not verify".to_owned());
        }
        let (_prekey_secret, bundle) =
            prekeys_generate(&secret, 1, 1, 1).map_err(|error| format!("{error:?}"))?;
        let extracted = bundle_signing_key(&bundle).map_err(|error| format!("{error:?}"))?;
        if extracted.as_slice() != public_key {
            return Err("bundle signing key differs from identity key".to_owned());
        }
        Ok(())
    }

    #[test]
    fn backup_archive_roundtrip_rejects_wrong_key() -> Result<(), String> {
        let key = [7_u8; 32];
        let payload = vec![1_u8, 2, 3, 4];
        let archive =
            backup_archive_create(&key, 3, &payload).map_err(|error| format!("{error:?}"))?;
        let restored =
            backup_archive_restore(&key, &archive).map_err(|error| format!("{error:?}"))?;
        if restored.as_slice() != payload.as_slice() {
            return Err("restored payload differs".to_owned());
        }
        if backup_archive_restore(&[8_u8; 32], &archive).is_ok() {
            return Err("wrong key was accepted".to_owned());
        }
        Ok(())
    }
}
