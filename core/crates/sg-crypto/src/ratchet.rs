//! @summary Double Ratchet with skipped-key limits, replay rejection, state serialisation and header encryption (SG:ENG-13).

use std::collections::BTreeMap;

use hmac::{Hmac, KeyInit as HmacKeyInit, Mac};
use sg_proto::SgError;
use sg_proto::envelope::{
    ENVELOPE_ENCRYPTED_HEADER_LEN, ENVELOPE_HEADER_LEN, ENVELOPE_VERSION, Envelope, RatchetHeader,
    envelope_decode, envelope_encode_encrypted_header, envelope_encode_plain,
    ratchet_header_decode, ratchet_header_encode,
};
use sha2::Sha256;
use zeroize::{Zeroize, Zeroizing};

use crate::aead::{chacha20poly1305_decrypt, chacha20poly1305_encrypt};
use crate::asymmetric::{X25519PublicKey, X25519SecretKey};
use crate::kdf::hkdf_sha256;
use crate::secret::SecretKey;
use crate::{NONCE_LEN, PADDING_BLOCK, SgResult};

/// Maximum number of message keys skipped in one chain step.
pub const MAX_SKIP: u32 = 1_000;
/// Maximum number of skipped message keys held for one session.
pub const MAX_CACHED_MESSAGE_KEYS: usize = 2_000;
/// HKDF info label for the Double Ratchet root and chain key derivation.
pub const KDF_ROOT_INFO: &[u8] = b"Sargoshi/DR/v1/root";
/// HKDF info label for message key and nonce expansion.
pub const KDF_MESSAGE_INFO: &[u8] = b"Sargoshi/DR/v1/message";
/// HKDF info label for the optional header encryption key.
pub const HEADER_KEY_INFO: &[u8] = b"Sargoshi/DR/v1/header";
/// Magic bytes at the start of a serialised ratchet state.
pub const RATCHET_STATE_MAGIC: [u8; 4] = *b"SGDR";
/// Current serialised ratchet state format version.
pub const RATCHET_STATE_VERSION: u8 = 1;

/// Hook for a future sparse post-quantum ratchet.
///
/// The default methods do nothing. The sparse ML-KEM-768 ratchet is not
/// implemented in this build; the hook marks where it will run and keeps the
/// classical Double Ratchet boundary stable for later phases.
pub trait PqRatchetHook {
    /// Called before a message is encrypted.
    ///
    /// # Errors
    /// Returns an error when a future PQ rekey cannot proceed.
    fn before_send(&mut self) -> SgResult<()> {
        Ok(())
    }

    /// Called before a message is decrypted.
    ///
    /// # Errors
    /// Returns an error when a future PQ rekey cannot proceed.
    fn before_receive(&mut self) -> SgResult<()> {
        Ok(())
    }
}

/// No-op implementation of [`PqRatchetHook`] used until the sparse PQ ratchet exists.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct DefaultPqRatchetHook;

impl PqRatchetHook for DefaultPqRatchetHook {}

/// A skipped message key entry: remote ratchet public key and message number.
type SkippedKey = ([u8; 32], u32);

/// A symmetric ratchet chain key and its next message number.
struct ChainKey {
    key: SecretKey,
    index: u32,
}

impl ChainKey {
    fn new(key: SecretKey) -> Self {
        Self { key, index: 0 }
    }
}

/// Double Ratchet session state.
///
/// The type owns root, chain, header and skipped message secrets. It zeroizes
/// secret fields on drop and deliberately has no `Debug`, `Display` or `Clone`.
pub struct RatchetState {
    root_key: SecretKey,
    dh_self: X25519SecretKey,
    dh_remote: Option<X25519PublicKey>,
    sending_chain: Option<ChainKey>,
    receiving_chain: Option<ChainKey>,
    previous_chain_length: u32,
    skipped: BTreeMap<SkippedKey, SecretKey>,
    header_key: SecretKey,
}

fn random_x25519_secret() -> SgResult<X25519SecretKey> {
    let mut bytes = [0_u8; 32];
    getrandom::fill(&mut bytes).map_err(|_| SgError::RandomnessUnavailable)?;
    let key = X25519SecretKey::from_bytes(bytes);
    bytes.zeroize();
    Ok(key)
}

fn random_nonce() -> SgResult<[u8; NONCE_LEN]> {
    let mut nonce = [0_u8; NONCE_LEN];
    getrandom::fill(&mut nonce).map_err(|_| SgError::RandomnessUnavailable)?;
    Ok(nonce)
}

fn concat_ad(associated_data: &[u8], header_bytes: &[u8; ENVELOPE_HEADER_LEN]) -> Vec<u8> {
    let mut aad = Vec::with_capacity(associated_data.len().saturating_add(header_bytes.len()));
    aad.extend_from_slice(associated_data);
    aad.extend_from_slice(header_bytes);
    aad
}

fn derive_header_key(shared_secret: &SecretKey, associated_data: &[u8]) -> SgResult<SecretKey> {
    let mut out = [0_u8; 32];
    hkdf_sha256(
        associated_data,
        shared_secret.expose_secret(),
        HEADER_KEY_INFO,
        &mut out,
    )?;
    let key = SecretKey::from_bytes(out);
    out.zeroize();
    Ok(key)
}

/// Derives the new root key and sending or receiving chain key:
/// `HKDF-SHA256(salt=root_key, ikm=dh_output, info="Sargoshi/DR/v1/root")`
/// expanded to 64 bytes.
///
/// # Errors
/// Returns an HKDF error if the fixed 64-byte output cannot be produced.
pub fn kdf_rk(root_key: &SecretKey, dh_output: &SecretKey) -> SgResult<(SecretKey, SecretKey)> {
    let mut out = [0_u8; 64];
    hkdf_sha256(
        root_key.expose_secret(),
        dh_output.expose_secret(),
        KDF_ROOT_INFO,
        &mut out,
    )?;
    let mut root = [0_u8; 32];
    let mut chain = [0_u8; 32];
    root.copy_from_slice(&out[..32]);
    chain.copy_from_slice(&out[32..]);
    out.zeroize();
    let root_key = SecretKey::from_bytes(root);
    root.zeroize();
    let chain_key = SecretKey::from_bytes(chain);
    chain.zeroize();
    Ok((root_key, chain_key))
}

fn hmac_sha256_32(key: &SecretKey, data: &[u8]) -> SgResult<SecretKey> {
    let mut mac = Hmac::<Sha256>::new_from_slice(key.expose_secret())
        .map_err(|_| SgError::InvalidKeyLength)?;
    mac.update(data);
    let mut tag = mac.finalize().into_bytes();
    let mut bytes = [0_u8; 32];
    bytes.copy_from_slice(tag.as_slice());
    tag.as_mut_slice().zeroize();
    let key = SecretKey::from_bytes(bytes);
    bytes.zeroize();
    Ok(key)
}

/// Advances one chain key:
/// `HKDF_CK` uses `HMAC-SHA256(chain_key, 0x01)` as the message key seed and
/// `HMAC-SHA256(chain_key, 0x02)` as the next chain key.
///
/// # Errors
/// Returns an error if the HMAC key cannot be loaded.
pub fn kdf_ck(chain_key: &SecretKey) -> SgResult<(SecretKey, SecretKey)> {
    let seed = hmac_sha256_32(chain_key, &[0x01])?;
    let next = hmac_sha256_32(chain_key, &[0x02])?;
    Ok((seed, next))
}

/// Expands a message key seed into a 32-byte ChaCha20-Poly1305 key and a
/// 12-byte nonce with HKDF-SHA256 and info `Sargoshi/DR/v1/message`.
///
/// # Errors
/// Returns an HKDF error if the fixed 44-byte output cannot be produced.
pub fn expand_message_key(seed: &SecretKey) -> SgResult<(SecretKey, [u8; NONCE_LEN])> {
    let mut out = [0_u8; 44];
    hkdf_sha256(&[], seed.expose_secret(), KDF_MESSAGE_INFO, &mut out)?;
    let mut key_bytes = [0_u8; 32];
    let mut nonce = [0_u8; NONCE_LEN];
    key_bytes.copy_from_slice(&out[..32]);
    nonce.copy_from_slice(&out[32..]);
    out.zeroize();
    let key = SecretKey::from_bytes(key_bytes);
    key_bytes.zeroize();
    Ok((key, nonce))
}

/// Pads plaintext with zero bytes and a big-endian 32-bit length suffix to the
/// next multiple of [`PADDING_BLOCK`] bytes (160).
///
/// # Errors
/// Returns [`SgError::InvalidParameters`] when the plaintext cannot fit in the
/// 32-bit suffix or the padded length overflows.
pub fn pad_message(plaintext: &[u8]) -> SgResult<Vec<u8>> {
    let suffix_len = 4_usize;
    let length = u32::try_from(plaintext.len()).map_err(|_| SgError::InvalidParameters)?;
    let minimum = plaintext
        .len()
        .checked_add(suffix_len)
        .ok_or(SgError::InvalidParameters)?;
    let padded_len = minimum
        .checked_add(PADDING_BLOCK - 1)
        .ok_or(SgError::InvalidParameters)?
        / PADDING_BLOCK
        * PADDING_BLOCK;
    let mut out = vec![0_u8; padded_len];
    if let Some(destination) = out.get_mut(..plaintext.len()) {
        destination.copy_from_slice(plaintext);
    }
    if let Some(suffix) = out.get_mut(padded_len - suffix_len..) {
        suffix.copy_from_slice(&length.to_be_bytes());
    }
    Ok(out)
}

/// Removes the padding added by [`pad_message`] and checks every pad byte.
///
/// # Errors
/// Returns [`SgError::DecryptionFailed`] for a malformed padded block or an
/// out-of-range length suffix.
pub fn unpad_message(padded: &[u8]) -> SgResult<Vec<u8>> {
    if padded.len() < 4 || !padded.len().is_multiple_of(PADDING_BLOCK) {
        return Err(SgError::DecryptionFailed);
    }
    let mut length_bytes = [0_u8; 4];
    let suffix = padded
        .get(padded.len() - 4..)
        .ok_or(SgError::DecryptionFailed)?;
    length_bytes.copy_from_slice(suffix);
    let length =
        usize::try_from(u32::from_be_bytes(length_bytes)).map_err(|_| SgError::DecryptionFailed)?;
    let padding_end = padded
        .len()
        .checked_sub(4)
        .ok_or(SgError::DecryptionFailed)?;
    if length > padding_end {
        return Err(SgError::DecryptionFailed);
    }
    let pad = padded
        .get(length..padding_end)
        .ok_or(SgError::DecryptionFailed)?;
    if pad.iter().any(|byte| *byte != 0) {
        return Err(SgError::DecryptionFailed);
    }
    let plaintext = padded.get(..length).ok_or(SgError::DecryptionFailed)?;
    Ok(plaintext.to_vec())
}

fn decrypt_payload(seed: &SecretKey, aad: &[u8], ciphertext: &[u8]) -> SgResult<Vec<u8>> {
    let (key, nonce) = expand_message_key(seed)?;
    let padded = chacha20poly1305_decrypt(&key, &nonce, aad, ciphertext)?;
    unpad_message(&padded)
}

fn step_chain(chain: &ChainKey) -> SgResult<(SecretKey, ChainKey)> {
    let next_index = chain
        .index
        .checked_add(1)
        .ok_or(SgError::InvalidParameters)?;
    let (seed, next_key) = kdf_ck(&chain.key)?;
    Ok((
        seed,
        ChainKey {
            key: next_key,
            index: next_index,
        },
    ))
}

impl RatchetState {
    /// Initialises the initiator side after a PQXDH handshake.
    ///
    /// The initiator uses its handshake ephemeral secret as the first local
    /// ratchet key and the responder signed prekey as the first remote ratchet
    /// key. It derives the first sending chain with `KDF_RK`.
    ///
    /// # Errors
    /// Returns an agreement, HKDF or randomness error.
    pub fn initiator(
        shared_secret: &SecretKey,
        ephemeral_secret: X25519SecretKey,
        remote_signed_prekey: X25519PublicKey,
        associated_data: &[u8],
    ) -> SgResult<Self> {
        let dh_output = ephemeral_secret.diffie_hellman(&remote_signed_prekey)?;
        let (root_key, sending_chain) = kdf_rk(shared_secret, &dh_output)?;
        let header_key = derive_header_key(shared_secret, associated_data)?;
        Ok(Self {
            root_key,
            dh_self: ephemeral_secret,
            dh_remote: Some(remote_signed_prekey),
            sending_chain: Some(ChainKey::new(sending_chain)),
            receiving_chain: None,
            previous_chain_length: 0,
            skipped: BTreeMap::new(),
            header_key,
        })
    }

    /// Initialises the responder side after a PQXDH handshake.
    ///
    /// The responder uses its signed prekey secret as the first local ratchet
    /// key. Its first decrypt performs the DH ratchet with the initiator
    /// ephemeral key and creates a fresh responder ratchet key and sending
    /// chain.
    ///
    /// # Errors
    /// Returns an HKDF error when the header key cannot be derived.
    pub fn responder(
        shared_secret: &SecretKey,
        signed_prekey_secret: X25519SecretKey,
        associated_data: &[u8],
    ) -> SgResult<Self> {
        let root_key = SecretKey::from_bytes(*shared_secret.expose_secret());
        let header_key = derive_header_key(shared_secret, associated_data)?;
        Ok(Self {
            root_key,
            dh_self: signed_prekey_secret,
            dh_remote: None,
            sending_chain: None,
            receiving_chain: None,
            previous_chain_length: 0,
            skipped: BTreeMap::new(),
            header_key,
        })
    }

    /// Returns the number of cached skipped message keys.
    #[must_use]
    pub fn skipped_key_count(&self) -> usize {
        self.skipped.len()
    }

    /// Returns the local ratchet public key.
    #[must_use]
    pub fn dh_public_key(&self) -> X25519PublicKey {
        self.dh_self.public_key()
    }

    /// Returns the current sending chain message number.
    #[must_use]
    pub const fn sending_message_number(&self) -> u32 {
        match &self.sending_chain {
            Some(chain) => chain.index,
            None => 0,
        }
    }

    /// Returns the current receiving chain message number.
    #[must_use]
    pub const fn receiving_message_number(&self) -> u32 {
        match &self.receiving_chain {
            Some(chain) => chain.index,
            None => 0,
        }
    }

    /// Returns the previous sending chain length carried in new headers.
    #[must_use]
    pub const fn previous_chain_length(&self) -> u32 {
        self.previous_chain_length
    }

    /// Encrypts a message with a plain header.
    ///
    /// The plaintext is padded to a multiple of 160 bytes. The AEAD associated
    /// data is `associated_data || header_bytes`. One message key is consumed.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when no sending chain exists or
    /// the plaintext is too large, or a crypto error.
    pub fn encrypt(&mut self, plaintext: &[u8], associated_data: &[u8]) -> SgResult<Vec<u8>> {
        self.encrypt_inner(plaintext, associated_data, false)
    }

    /// Encrypts a message with an encrypted header.
    ///
    /// The outer envelope hides the ratchet key, previous chain length and
    /// message number under the session header key. The decrypted plain header
    /// is still the AEAD associated data suffix for the message body.
    ///
    /// # Errors
    /// Returns the same errors as [`RatchetState::encrypt`] plus
    /// [`SgError::RandomnessUnavailable`] when the header nonce cannot be read.
    pub fn encrypt_with_encrypted_header(
        &mut self,
        plaintext: &[u8],
        associated_data: &[u8],
    ) -> SgResult<Vec<u8>> {
        self.encrypt_inner(plaintext, associated_data, true)
    }

    fn encrypt_inner(
        &mut self,
        plaintext: &[u8],
        associated_data: &[u8],
        encrypt_header: bool,
    ) -> SgResult<Vec<u8>> {
        let chain = self
            .sending_chain
            .as_ref()
            .ok_or(SgError::InvalidParameters)?;
        let header = RatchetHeader {
            version: ENVELOPE_VERSION,
            ratchet_key: *self.dh_self.public_key().as_bytes(),
            previous_chain_length: self.previous_chain_length,
            message_number: chain.index,
        };
        let header_bytes = ratchet_header_encode(&header);
        let aad = concat_ad(associated_data, &header_bytes);
        let padded = pad_message(plaintext)?;
        let (seed, next_chain) = step_chain(chain)?;
        let (message_key, nonce) = expand_message_key(&seed)?;
        let ciphertext = chacha20poly1305_encrypt(&message_key, &nonce, &aad, &padded)?;
        let envelope = if encrypt_header {
            let header_nonce = random_nonce()?;
            let encrypted_header = chacha20poly1305_encrypt(
                &self.header_key,
                &header_nonce,
                associated_data,
                &header_bytes,
            )?;
            let header_array: [u8; ENVELOPE_ENCRYPTED_HEADER_LEN] = encrypted_header
                .as_slice()
                .try_into()
                .map_err(|_| SgError::InvalidParameters)?;
            envelope_encode_encrypted_header(&header_nonce, &header_array, &ciphertext)
        } else {
            envelope_encode_plain(&header, &ciphertext)
        };
        self.sending_chain = Some(next_chain);
        Ok(envelope)
    }

    /// Decrypts one envelope, handling out-of-order skipped keys, replays and
    /// DH ratchet steps.
    ///
    /// A failed authentication leaves the state unchanged, including skipped
    /// keys and counters. A replay of a message whose key was already used
    /// returns [`SgError::ReplayDetected`].
    ///
    /// # Errors
    /// Returns [`SgError::MalformedEnvelope`] for bad framing,
    /// [`SgError::DecryptionFailed`] for failed authentication or bad padding,
    /// [`SgError::ReplayDetected`] for reused headers and
    /// [`SgError::SkippedKeyLimit`] when the skipped-key limit would be exceeded.
    pub fn decrypt(&mut self, envelope: &[u8], associated_data: &[u8]) -> SgResult<Vec<u8>> {
        let decoded = envelope_decode(envelope)?;
        let (header, ciphertext) = match decoded {
            Envelope::Plain { header, ciphertext } => (header, ciphertext),
            Envelope::EncryptedHeader {
                nonce,
                encrypted_header,
                ciphertext,
            } => {
                let header_bytes = chacha20poly1305_decrypt(
                    &self.header_key,
                    &nonce,
                    associated_data,
                    encrypted_header,
                )?;
                let header = ratchet_header_decode(&header_bytes)?;
                (header, ciphertext)
            }
        };
        let header_bytes = ratchet_header_encode(&header);
        let aad = concat_ad(associated_data, &header_bytes);
        let key = (header.ratchet_key, header.message_number);

        if let Some(seed) = self.skipped.get(&key) {
            let plaintext = decrypt_payload(seed, &aad, ciphertext)?;
            self.skipped.remove(&key);
            return Ok(plaintext);
        }

        match self.dh_remote {
            Some(remote) if remote.as_bytes() == &header.ratchet_key => {
                self.decrypt_current_chain(&header, &aad, ciphertext)
            }
            _ => self.decrypt_new_chain(&header, &aad, ciphertext),
        }
    }

    fn decrypt_current_chain(
        &mut self,
        header: &RatchetHeader,
        aad: &[u8],
        ciphertext: &[u8],
    ) -> SgResult<Vec<u8>> {
        let chain = self
            .receiving_chain
            .as_ref()
            .ok_or(SgError::DecryptionFailed)?;
        if header.message_number < chain.index {
            return Err(SgError::ReplayDetected);
        }
        let skip_count = header.message_number - chain.index;
        if skip_count > MAX_SKIP {
            return Err(SgError::SkippedKeyLimit);
        }
        let pending_count = usize::try_from(skip_count).map_err(|_| SgError::SkippedKeyLimit)?;
        if self.skipped.len().saturating_add(pending_count) > MAX_CACHED_MESSAGE_KEYS {
            return Err(SgError::SkippedKeyLimit);
        }

        let mut next_chain = ChainKey {
            key: SecretKey::from_bytes(*chain.key.expose_secret()),
            index: chain.index,
        };
        let mut skipped = Vec::with_capacity(pending_count);
        for _ in 0..skip_count {
            let (seed, following) = step_chain(&next_chain)?;
            let key = (header.ratchet_key, next_chain.index);
            if self.skipped.contains_key(&key) {
                return Err(SgError::ReplayDetected);
            }
            skipped.push((key, seed));
            next_chain = following;
        }
        let (seed, after_target) = step_chain(&next_chain)?;
        let plaintext = decrypt_payload(&seed, aad, ciphertext)?;

        for (key, value) in skipped {
            self.skipped.insert(key, value);
        }
        self.receiving_chain = Some(after_target);
        Ok(plaintext)
    }

    fn decrypt_new_chain(
        &mut self,
        header: &RatchetHeader,
        aad: &[u8],
        ciphertext: &[u8],
    ) -> SgResult<Vec<u8>> {
        let old_ns = self.sending_message_number();
        let mut skipped = Vec::new();
        if let (Some(old_remote), Some(old_chain)) = (self.dh_remote, self.receiving_chain.as_ref())
        {
            if header.previous_chain_length < old_chain.index {
                return Err(SgError::ReplayDetected);
            }
            let old_skip = header.previous_chain_length - old_chain.index;
            if old_skip > MAX_SKIP {
                return Err(SgError::SkippedKeyLimit);
            }
            let old_pending = usize::try_from(old_skip).map_err(|_| SgError::SkippedKeyLimit)?;
            if self.skipped.len().saturating_add(old_pending) > MAX_CACHED_MESSAGE_KEYS {
                return Err(SgError::SkippedKeyLimit);
            }
            let mut next_chain = ChainKey {
                key: SecretKey::from_bytes(*old_chain.key.expose_secret()),
                index: old_chain.index,
            };
            for _ in 0..old_skip {
                let (seed, following) = step_chain(&next_chain)?;
                let key = (*old_remote.as_bytes(), next_chain.index);
                if self.skipped.contains_key(&key) {
                    return Err(SgError::ReplayDetected);
                }
                skipped.push((key, seed));
                next_chain = following;
            }
        } else if header.previous_chain_length != 0 {
            return Err(SgError::ReplayDetected);
        }

        let new_remote = X25519PublicKey::from_bytes(header.ratchet_key);
        let dh_receive = self.dh_self.diffie_hellman(&new_remote)?;
        let (root_after_receive, receiving_chain_key) = kdf_rk(&self.root_key, &dh_receive)?;
        let new_self = random_x25519_secret()?;
        let dh_send = new_self.diffie_hellman(&new_remote)?;
        let (new_root, sending_chain_key) = kdf_rk(&root_after_receive, &dh_send)?;

        if header.message_number > MAX_SKIP {
            return Err(SgError::SkippedKeyLimit);
        }
        let new_pending =
            usize::try_from(header.message_number).map_err(|_| SgError::SkippedKeyLimit)?;
        if self
            .skipped
            .len()
            .saturating_add(skipped.len())
            .saturating_add(new_pending)
            > MAX_CACHED_MESSAGE_KEYS
        {
            return Err(SgError::SkippedKeyLimit);
        }

        let mut next_chain = ChainKey::new(receiving_chain_key);
        let mut new_skipped = Vec::with_capacity(new_pending);
        for _ in 0..header.message_number {
            let (seed, following) = step_chain(&next_chain)?;
            let key = (header.ratchet_key, next_chain.index);
            if self.skipped.contains_key(&key)
                || skipped.iter().any(|(pending_key, _)| *pending_key == key)
            {
                return Err(SgError::ReplayDetected);
            }
            new_skipped.push((key, seed));
            next_chain = following;
        }
        let (seed, after_target) = step_chain(&next_chain)?;
        let plaintext = decrypt_payload(&seed, aad, ciphertext)?;

        for (key, value) in skipped {
            self.skipped.insert(key, value);
        }
        for (key, value) in new_skipped {
            self.skipped.insert(key, value);
        }
        self.root_key = new_root;
        self.dh_self = new_self;
        self.dh_remote = Some(new_remote);
        self.sending_chain = Some(ChainKey::new(sending_chain_key));
        self.receiving_chain = Some(after_target);
        self.previous_chain_length = old_ns;
        Ok(plaintext)
    }

    /// Serialises the full ratchet state into a zeroizing byte buffer.
    ///
    /// Layout: magic `SGDR`, version 1, flags, root key, local DH secret,
    /// header key, optional remote DH public key, sending number, receiving
    /// number, previous chain length, optional sending chain, optional
    /// receiving chain, skipped count and skipped entries.
    #[must_use]
    pub fn serialize(&self) -> Zeroizing<Vec<u8>> {
        let flags = u8::from(self.dh_remote.is_some())
            | (u8::from(self.sending_chain.is_some()) << 1)
            | (u8::from(self.receiving_chain.is_some()) << 2);
        let mut out = Zeroizing::new(Vec::new());
        out.extend_from_slice(&RATCHET_STATE_MAGIC);
        out.push(RATCHET_STATE_VERSION);
        out.push(flags);
        out.extend_from_slice(self.root_key.expose_secret());
        out.extend_from_slice(self.dh_self.expose_secret());
        out.extend_from_slice(self.header_key.expose_secret());
        if let Some(remote) = &self.dh_remote {
            out.extend_from_slice(remote.as_bytes());
        }
        let ns = self.sending_message_number();
        let nr = self.receiving_message_number();
        out.extend_from_slice(&ns.to_be_bytes());
        out.extend_from_slice(&nr.to_be_bytes());
        out.extend_from_slice(&self.previous_chain_length.to_be_bytes());
        if let Some(chain) = &self.sending_chain {
            out.extend_from_slice(chain.key.expose_secret());
        }
        if let Some(chain) = &self.receiving_chain {
            out.extend_from_slice(chain.key.expose_secret());
        }
        let count = u32::try_from(self.skipped.len()).unwrap_or(u32::MAX);
        out.extend_from_slice(&count.to_be_bytes());
        for ((ratchet_key, number), seed) in &self.skipped {
            out.extend_from_slice(ratchet_key);
            out.extend_from_slice(&number.to_be_bytes());
            out.extend_from_slice(seed.expose_secret());
        }
        out
    }

    /// Parses a serialised ratchet state and rejects malformed framing,
    /// reserved flags, trailing bytes, duplicate skipped keys and counts above
    /// the protocol limits.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedRatchetState`] for any framing mismatch.
    pub fn deserialize(bytes: &[u8]) -> SgResult<Self> {
        let mut offset = 0_usize;
        let magic = read_array::<4>(bytes, &mut offset)?;
        if magic != RATCHET_STATE_MAGIC {
            return Err(SgError::MalformedRatchetState);
        }
        let version = read_u8(bytes, &mut offset)?;
        let flags = read_u8(bytes, &mut offset)?;
        if version != RATCHET_STATE_VERSION || flags & !0x07 != 0 {
            return Err(SgError::MalformedRatchetState);
        }
        let has_remote = flags & 0x01 != 0;
        let has_sending = flags & 0x02 != 0;
        let has_receiving = flags & 0x04 != 0;

        let root_key = read_secret(bytes, &mut offset)?;
        let dh_self = read_x25519_secret(bytes, &mut offset)?;
        let header_key = read_secret(bytes, &mut offset)?;
        let dh_remote = if has_remote {
            Some(X25519PublicKey::from_bytes(read_array::<32>(
                bytes,
                &mut offset,
            )?))
        } else {
            None
        };
        let ns = read_u32(bytes, &mut offset)?;
        let nr = read_u32(bytes, &mut offset)?;
        let previous_chain_length = read_u32(bytes, &mut offset)?;
        if (!has_sending && ns != 0) || (!has_receiving && nr != 0) {
            return Err(SgError::MalformedRatchetState);
        }
        let sending_chain = if has_sending {
            Some(ChainKey {
                key: read_secret(bytes, &mut offset)?,
                index: ns,
            })
        } else {
            None
        };
        let receiving_chain = if has_receiving {
            Some(ChainKey {
                key: read_secret(bytes, &mut offset)?,
                index: nr,
            })
        } else {
            None
        };
        let count = read_u32(bytes, &mut offset)?;
        let count_usize = usize::try_from(count).map_err(|_| SgError::MalformedRatchetState)?;
        if count_usize > MAX_CACHED_MESSAGE_KEYS {
            return Err(SgError::MalformedRatchetState);
        }
        let mut skipped = BTreeMap::new();
        for _ in 0..count_usize {
            let ratchet_key = read_array::<32>(bytes, &mut offset)?;
            let number = read_u32(bytes, &mut offset)?;
            let seed = read_secret(bytes, &mut offset)?;
            let key = (ratchet_key, number);
            if skipped.insert(key, seed).is_some() {
                return Err(SgError::MalformedRatchetState);
            }
        }
        if offset != bytes.len() {
            return Err(SgError::MalformedRatchetState);
        }
        Ok(Self {
            root_key,
            dh_self,
            dh_remote,
            sending_chain,
            receiving_chain,
            previous_chain_length,
            skipped,
            header_key,
        })
    }
}

fn read_u8(bytes: &[u8], offset: &mut usize) -> SgResult<u8> {
    let value = *bytes.get(*offset).ok_or(SgError::MalformedRatchetState)?;
    *offset = offset
        .checked_add(1)
        .ok_or(SgError::MalformedRatchetState)?;
    Ok(value)
}

fn read_array<const N: usize>(bytes: &[u8], offset: &mut usize) -> SgResult<[u8; N]> {
    let end = offset
        .checked_add(N)
        .ok_or(SgError::MalformedRatchetState)?;
    let slice = bytes
        .get(*offset..end)
        .ok_or(SgError::MalformedRatchetState)?;
    let array = slice
        .try_into()
        .map_err(|_| SgError::MalformedRatchetState)?;
    *offset = end;
    Ok(array)
}

fn read_u32(bytes: &[u8], offset: &mut usize) -> SgResult<u32> {
    Ok(u32::from_be_bytes(read_array::<4>(bytes, offset)?))
}

fn read_secret(bytes: &[u8], offset: &mut usize) -> SgResult<SecretKey> {
    let mut array = read_array::<32>(bytes, offset)?;
    let key = SecretKey::from_bytes(array);
    array.zeroize();
    Ok(key)
}

fn read_x25519_secret(bytes: &[u8], offset: &mut usize) -> SgResult<X25519SecretKey> {
    let mut array = read_array::<32>(bytes, offset)?;
    let key = X25519SecretKey::from_bytes(array);
    array.zeroize();
    Ok(key)
}
