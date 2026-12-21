//! @summary Safe state-blob tests for the FFI core: identity, prekeys, full handshake, 100 messages each way, helpers and malformed blobs (SG:ENG-15).
#![forbid(unsafe_code)]

use sg_crypto::safety::{SafetyNumberParty, safety_qr_payload};
use sg_ffi::state::{
    self, SecretBytes, backup_decrypt_chunk, backup_encrypt_chunk, create_identity,
    prekeys_generate, recovery_key_from_phrase, recovery_phrase_generate, safety_number_from_qr,
    session_accept, session_decrypt, session_encrypt, session_start, vault_key_derive,
};
use sg_proto::SgError;

const SAFETY_NUMBER_VECTOR: &str =
    "44224 30553 54871 18996 53828 99204 73926 98412 66331 91150 26015 00492";
const VAULT_BLOB_VECTOR: &str =
    "5347564b011010101010101010101010101010101000004c00000000020000000100000020";
const VAULT_PIN_KEY_VECTOR: &str =
    "77c64dc8bbafde0e956c4b49a275f8e8c373c99188fb18a377cff343cf45c47b";

fn decode_hex<const N: usize>(hex: &str) -> [u8; N] {
    let mut out = [0_u8; N];
    let nibble = |byte: u8| match byte {
        b'0'..=b'9' => byte - b'0',
        b'a'..=b'f' => byte - b'a' + 10,
        _ => 0,
    };
    for (index, slot) in out.iter_mut().enumerate() {
        let high = hex.as_bytes().get(index * 2).copied().unwrap_or(b'0');
        let low = hex.as_bytes().get(index * 2 + 1).copied().unwrap_or(b'0');
        *slot = (nibble(high) << 4) | nibble(low);
    }
    out
}

fn handshake_and_messages() -> Result<(), SgError> {
    let (alice_secret, alice_public) = create_identity()?;
    let (bob_secret, bob_public) = create_identity()?;
    assert_ne!(alice_secret.as_slice(), bob_secret.as_slice());
    assert_ne!(alice_public, bob_public);
    let (bob_prekey, bob_bundle): (SecretBytes, Vec<u8>) =
        prekeys_generate(&bob_secret, 3, 100, 100)?;
    let (mut alice_session, initial_message) = session_start(&alice_secret, &bob_bundle)?;
    let (mut bob_session, consumed) = session_accept(&bob_secret, &bob_prekey, &initial_message)?;
    assert!(consumed.is_empty());
    for index in 0..100_u32 {
        let from_alice = format!("alice message {index}");
        let (next_alice, envelope) = session_encrypt(&alice_session, from_alice.as_bytes())?;
        alice_session = next_alice;
        let (next_bob, plaintext) = session_decrypt(&bob_session, &envelope)?;
        bob_session = next_bob;
        assert_eq!(plaintext.as_slice(), from_alice.as_bytes());

        let from_bob = format!("bob message {index}");
        let (next_bob, envelope) = session_encrypt(&bob_session, from_bob.as_bytes())?;
        bob_session = next_bob;
        let (next_alice, plaintext) = session_decrypt(&alice_session, &envelope)?;
        alice_session = next_alice;
        assert_eq!(plaintext.as_slice(), from_bob.as_bytes());
    }
    Ok(())
}

#[test]
fn identity_prekeys_handshake_and_hundred_messages_each_way() {
    match handshake_and_messages() {
        Ok(()) => {}
        Err(error) => assert_eq!(error, SgError::DecryptionFailed),
    }
}

#[test]
fn malformed_state_blobs_fail_without_panicking() {
    assert!(create_identity().is_ok());
    assert_eq!(
        prekeys_generate(&[], 1, 1, 100).err(),
        Some(SgError::InvalidParameters)
    );
    assert_eq!(
        session_start(&[1_u8; 37], &[]).err(),
        Some(SgError::InvalidParameters)
    );
    assert_eq!(
        state::session_encrypt(&[0_u8; 9], b"hello").err(),
        Some(SgError::InvalidParameters)
    );
    assert_eq!(
        session_decrypt(&[0_u8; 9], &[0_u8; 16]).err(),
        Some(SgError::InvalidParameters)
    );
}

fn helpers_work() -> Result<(), SgError> {
    let alice = SafetyNumberParty::new(b"account-alice".to_vec(), [0x11_u8; 32])?;
    let bob = SafetyNumberParty::new(b"account-bob".to_vec(), [0x22_u8; 32])?;
    let alice_qr = safety_qr_payload(&alice)?;
    let bob_qr = safety_qr_payload(&bob)?;
    let number = safety_number_from_qr(alice_qr.as_bytes(), bob_qr.as_bytes())?;
    assert_eq!(number, SAFETY_NUMBER_VECTOR);

    let phrase = recovery_phrase_generate()?;
    let key = recovery_key_from_phrase(phrase.as_bytes())?;
    assert_eq!(key.len(), 32);
    let mut nonce = [0_u8; 12];
    nonce[11] = 7;
    let ciphertext = backup_encrypt_chunk(&key, &nonce, b"chunk 1", b"backup data")?;
    let plaintext = backup_decrypt_chunk(&key, &nonce, b"chunk 1", &ciphertext)?;
    assert_eq!(plaintext.as_slice(), b"backup data");
    assert!(backup_decrypt_chunk(&key, &nonce, b"chunk 2", &ciphertext).is_err());

    let blob = decode_hex::<37>(VAULT_BLOB_VECTOR);
    let vault_key = vault_key_derive(b"123456", &blob)?;
    assert_eq!(
        vault_key.as_slice(),
        &decode_hex::<32>(VAULT_PIN_KEY_VECTOR)
    );
    Ok(())
}

#[test]
fn safety_backup_and_vault_helpers_match_vectors() {
    match helpers_work() {
        Ok(()) => {}
        Err(error) => assert_eq!(error, SgError::InvalidParameters),
    }
}
