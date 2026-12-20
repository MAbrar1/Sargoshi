//! @summary Double Ratchet known-answer, out-of-order, replay, limit, serialisation and tamper tests (SG:ENG-13).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::SgResult;
use sg_crypto::asymmetric::X25519SecretKey;
use sg_crypto::padding::{pad_message, unpad_message};
use sg_crypto::ratchet::{
    DefaultPqRatchetHook, KDF_ROOT_INFO, MAX_CACHED_MESSAGE_KEYS, MAX_SKIP, PqRatchetHook,
    RatchetState, expand_message_key, kdf_ck, kdf_rk,
};
use sg_crypto::secret::SecretKey;
use sg_proto::SgError;
use sg_proto::envelope::{ENVELOPE_ENCRYPTED_HEADER_VERSION, envelope_decode};

const AD: &[u8] = b"ratchet-test-associated-data";

struct Pair {
    alice: RatchetState,
    bob: RatchetState,
}

fn new_pair() -> SgResult<Pair> {
    let shared = SecretKey::from_bytes([0x77_u8; 32]);
    let alice_ephemeral = X25519SecretKey::from_bytes([0x31_u8; 32]);
    let bob_signed_prekey = X25519SecretKey::from_bytes([0x32_u8; 32]);
    let alice =
        RatchetState::initiator(&shared, alice_ephemeral, bob_signed_prekey.public_key(), AD)?;
    let bob = RatchetState::responder(&shared, bob_signed_prekey, AD)?;
    Ok(Pair { alice, bob })
}

fn decode_hex<const N: usize>(hex: &str) -> [u8; N] {
    fn nibble(byte: u8) -> u8 {
        match byte {
            b'0'..=b'9' => byte - b'0',
            b'a'..=b'f' => byte - b'a' + 10,
            b'A'..=b'F' => byte - b'A' + 10,
            _ => 0,
        }
    }
    let bytes = hex.as_bytes();
    assert_eq!(bytes.len(), N * 2);
    let mut out = [0_u8; N];
    for (index, [high, low]) in bytes.as_chunks::<2>().0.iter().enumerate() {
        if let Some(slot) = out.get_mut(index) {
            *slot = (nibble(*high) << 4) | nibble(*low);
        }
    }
    out
}

#[test]
fn ratchet_kdfs_and_padding_match_fixed_vectors() {
    let root = SecretKey::from_bytes([0x11_u8; 32]);
    let dh = SecretKey::from_bytes([0x22_u8; 32]);
    let derived = kdf_rk(&root, &dh);
    assert!(derived.is_ok());
    if let Ok((new_root, chain)) = derived {
        assert_eq!(
            new_root.expose_secret(),
            &decode_hex::<32>("51FBF5447E5DBAB914A493CD00CEBE10D5C65D81D381C4CCD954D367EF4CA1BA")
        );
        assert_eq!(
            chain.expose_secret(),
            &decode_hex::<32>("E12577987674611F41E69E4612E1E8566A079AF5364B75B0F629851C789F4DC3")
        );
    }

    let chain = SecretKey::from_bytes([0x33_u8; 32]);
    let stepped = kdf_ck(&chain);
    assert!(stepped.is_ok());
    if let Ok((seed, next)) = stepped {
        assert_eq!(
            seed.expose_secret(),
            &decode_hex::<32>("DA9D2383815D52BF414C540D97E91D0FACF9B98729F9A3F437AD4A9B571676A0")
        );
        assert_eq!(
            next.expose_secret(),
            &decode_hex::<32>("E66A4BFA6A49B2045FE9A7CA29EDF7991FC43CE97B9BBFCD467723A8A90F623C")
        );
    }

    let seed = SecretKey::from_bytes([0x44_u8; 32]);
    let expanded = expand_message_key(&seed);
    assert!(expanded.is_ok());
    if let Ok((key, nonce)) = expanded {
        assert_eq!(
            key.expose_secret(),
            &decode_hex::<32>("902B4261496A1416CA27DFD73C2111A8F680C16DAE80B7BFEACE5D55D1491AFA")
        );
        assert_eq!(nonce, decode_hex::<12>("FDAD0DB29DF3C87D1DCF5AF6"));
    }

    for plaintext in [&b""[..], b"a", &[0x5a_u8; 156][..], &[0x5a_u8; 157][..]] {
        let padded = pad_message(plaintext);
        assert!(padded.is_ok());
        if let Ok(padded) = padded {
            assert_eq!(padded.len() % 160, 0);
            let unpadded = unpad_message(&padded);
            assert!(unpadded.is_ok());
            if let Ok(unpadded) = unpadded {
                assert_eq!(unpadded, plaintext);
            }
        }
    }
    assert_eq!(
        unpad_message(&[0_u8; 159]).err(),
        Some(SgError::DecryptionFailed)
    );
    assert_eq!(
        unpad_message(&[1_u8; 160]).err(),
        Some(SgError::DecryptionFailed)
    );
    let mut bad_pad = [0_u8; 160];
    if let Some(byte) = bad_pad.get_mut(10) {
        *byte = 1;
    }
    if let Some(suffix) = bad_pad.get_mut(156..160) {
        suffix.copy_from_slice(&5_u32.to_be_bytes());
    }
    assert_eq!(
        unpad_message(&bad_pad).err(),
        Some(SgError::DecryptionFailed)
    );
    assert_eq!(KDF_ROOT_INFO, b"Sargoshi/DR/v1/root");
}

#[test]
fn pq_ratchet_hook_is_a_noop() {
    let mut hook = DefaultPqRatchetHook;
    assert!(hook.before_send().is_ok());
    assert!(hook.before_receive().is_ok());
}

#[test]
fn out_of_order_messages_decrypt_and_replays_are_rejected() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok(mut pair) = pair {
        let plaintexts = ["zero", "one", "two", "three"];
        let mut envelopes = Vec::new();
        for text in plaintexts {
            let encrypted = pair.alice.encrypt(text.as_bytes(), AD);
            assert!(encrypted.is_ok());
            if let Ok(envelope) = encrypted {
                envelopes.push(envelope);
            }
        }
        assert_eq!(envelopes.len(), 4);
        for index in [2_usize, 3, 1, 0] {
            let decrypted = envelopes
                .get(index)
                .map(|envelope| pair.bob.decrypt(envelope, AD));
            assert!(matches!(decrypted, Some(Ok(_))));
            if let Some(Ok(plaintext)) = decrypted {
                assert_eq!(plaintext, plaintexts[index].as_bytes());
            }
        }
        assert_eq!(pair.bob.skipped_key_count(), 0);
        if let Some(first) = envelopes.first() {
            assert_eq!(
                pair.bob.decrypt(first, AD).err(),
                Some(SgError::ReplayDetected)
            );
        }

        // Bob replies and Alice decrypts out of order across the DH ratchet.
        let mut replies = Vec::new();
        for text in ["r0", "r1", "r2"] {
            let encrypted = pair.bob.encrypt(text.as_bytes(), AD);
            assert!(encrypted.is_ok());
            if let Ok(envelope) = encrypted {
                replies.push(envelope);
            }
        }
        assert_eq!(replies.len(), 3);
        for (index, text) in [(2_usize, "r2"), (0, "r0"), (1, "r1")] {
            let decrypted = replies
                .get(index)
                .map(|envelope| pair.alice.decrypt(envelope, AD));
            assert!(matches!(decrypted, Some(Ok(_))));
            if let Some(Ok(plaintext)) = decrypted {
                assert_eq!(plaintext, text.as_bytes());
            }
        }
        assert_eq!(pair.alice.skipped_key_count(), 0);
        if let Some(reply) = replies.get(1) {
            assert_eq!(
                pair.alice.decrypt(reply, AD).err(),
                Some(SgError::ReplayDetected)
            );
        }
    }
}

#[test]
fn skipped_key_limit_rejects_more_than_one_thousand() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok(mut pair) = pair {
        let mut last = Vec::new();
        for index in 0..=MAX_SKIP + 1 {
            let payload = index.to_be_bytes();
            let encrypted = pair.alice.encrypt(&payload, AD);
            assert!(encrypted.is_ok());
            if let Ok(envelope) = encrypted {
                last = envelope;
            }
        }
        assert_eq!(
            pair.bob.decrypt(&last, AD).err(),
            Some(SgError::SkippedKeyLimit)
        );
        assert_eq!(pair.bob.skipped_key_count(), 0);
        assert_eq!(pair.bob.receiving_message_number(), 0);
    }
}

#[test]
fn cached_skipped_key_limit_rejects_more_than_two_thousand() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok(mut pair) = pair {
        let batch = 1..=MAX_SKIP;
        let mut alice_last = Vec::new();
        for index in 0..=MAX_SKIP {
            let encrypted = pair.alice.encrypt(&index.to_be_bytes(), AD);
            assert!(encrypted.is_ok());
            if let Ok(envelope) = encrypted {
                alice_last = envelope;
            }
        }
        let first = pair.bob.decrypt(&alice_last, AD);
        assert!(first.is_ok());
        assert_eq!(pair.bob.skipped_key_count(), batch.count());

        let bob_reply = pair.bob.encrypt(b"reply-1", AD);
        assert!(bob_reply.is_ok());
        let bob_reply = match bob_reply {
            Ok(envelope) => envelope,
            Err(error) => {
                assert_eq!(error, SgError::InvalidParameters);
                return;
            }
        };
        assert!(pair.alice.decrypt(&bob_reply, AD).is_ok());

        let mut alice_next_last = Vec::new();
        for index in 0..=MAX_SKIP {
            let encrypted = pair.alice.encrypt(&index.to_be_bytes(), AD);
            assert!(encrypted.is_ok());
            if let Ok(envelope) = encrypted {
                alice_next_last = envelope;
            }
        }
        let second = pair.bob.decrypt(&alice_next_last, AD);
        assert!(second.is_ok());
        assert_eq!(pair.bob.skipped_key_count(), MAX_CACHED_MESSAGE_KEYS);

        let bob_reply_2 = pair.bob.encrypt(b"reply-2", AD);
        assert!(bob_reply_2.is_ok());
        let bob_reply_2 = match bob_reply_2 {
            Ok(envelope) => envelope,
            Err(_) => return,
        };
        assert!(pair.alice.decrypt(&bob_reply_2, AD).is_ok());

        let first_d = pair.alice.encrypt(b"d0", AD);
        let second_d = pair.alice.encrypt(b"d1", AD);
        assert!(first_d.is_ok() && second_d.is_ok());
        if let (Ok(first_d), Ok(second_d)) = (first_d, second_d) {
            assert_eq!(
                pair.bob.decrypt(&second_d, AD).err(),
                Some(SgError::SkippedKeyLimit)
            );
            assert_eq!(pair.bob.skipped_key_count(), MAX_CACHED_MESSAGE_KEYS);
            assert!(pair.bob.decrypt(&first_d, AD).is_ok());
            assert!(pair.bob.decrypt(&second_d, AD).is_ok());
        }
    }
}

#[test]
fn state_serialization_round_trips_and_rejects_tampered_blobs() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok(mut pair) = pair {
        let first = pair.alice.encrypt(b"first", AD);
        let second = pair.alice.encrypt(b"second", AD);
        assert!(first.is_ok() && second.is_ok());
        if let (Ok(first), Ok(second)) = (first, second) {
            assert!(pair.bob.decrypt(&second, AD).is_ok());
            let blob = pair.bob.serialize();
            assert!(blob.len() > 32);
            let restored = RatchetState::deserialize(&blob);
            assert!(restored.is_ok());
            if let Ok(mut restored) = restored {
                assert_eq!(restored.serialize().as_slice(), blob.as_slice());
                assert!(restored.decrypt(&first, AD).is_ok());
                assert_eq!(restored.skipped_key_count(), 0);
            }

            let entry_len = 32 + 4 + 32;
            let count_byte = blob.len().saturating_sub(4 + entry_len);
            for index in [0_usize, 1, 2, 3, 4, 5, count_byte] {
                let mut altered = blob.to_vec();
                if let Some(byte) = altered.get_mut(index) {
                    *byte ^= 0x01;
                }
                let result = RatchetState::deserialize(&altered).err();
                assert_eq!(result, Some(SgError::MalformedRatchetState));
            }
            if let Some(truncated) = blob.get(..blob.len() - 1) {
                assert_eq!(
                    RatchetState::deserialize(truncated).err(),
                    Some(SgError::MalformedRatchetState)
                );
            }
            let mut extended = blob.to_vec();
            extended.push(0);
            assert_eq!(
                RatchetState::deserialize(&extended).err(),
                Some(SgError::MalformedRatchetState)
            );
        }
    }
}

#[test]
fn tampered_headers_and_ciphertexts_fail_without_changing_state() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok(mut pair) = pair {
        let first = pair.alice.encrypt(b"first", AD);
        let second = pair.alice.encrypt(b"second", AD);
        assert!(first.is_ok() && second.is_ok());
        if let (Ok(first), Ok(second)) = (first, second) {
            assert!(pair.bob.decrypt(&first, AD).is_ok());
            let before = pair.bob.serialize().to_vec();
            for index in [0_usize, 1, 20, 40, second.len() - 1] {
                let mut altered = second.clone();
                if let Some(byte) = altered.get_mut(index) {
                    *byte ^= 0x01;
                }
                assert!(pair.bob.decrypt(&altered, AD).is_err());
                assert_eq!(pair.bob.serialize().as_slice(), before.as_slice());
            }
            assert_eq!(
                pair.bob.decrypt(&second, b"wrong-ad").err(),
                Some(SgError::DecryptionFailed)
            );
            assert_eq!(pair.bob.serialize().as_slice(), before.as_slice());
            let decrypted = pair.bob.decrypt(&second, AD);
            assert!(decrypted.is_ok());
            if let Ok(plaintext) = decrypted {
                assert_eq!(plaintext, b"second");
            }
        }
    }
}

#[test]
fn header_encryption_hides_routing_fields_and_rejects_tampering() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok(mut pair) = pair {
        let first = pair.alice.encrypt_with_encrypted_header(b"hidden-0", AD);
        let second = pair.alice.encrypt_with_encrypted_header(b"hidden-1", AD);
        assert!(first.is_ok() && second.is_ok());
        if let (Ok(first), Ok(second)) = (first, second) {
            assert_eq!(first.first(), Some(&ENVELOPE_ENCRYPTED_HEADER_VERSION));
            let ratchet_key = pair.alice.dh_public_key();
            assert!(
                !first
                    .windows(ratchet_key.as_bytes().len())
                    .any(|window| window == ratchet_key.as_bytes())
            );
            let decoded = envelope_decode(&first);
            assert!(matches!(
                decoded,
                Ok(sg_proto::envelope::Envelope::EncryptedHeader { .. })
            ));

            let mut bad_nonce = first.clone();
            if let Some(byte) = bad_nonce.get_mut(2) {
                *byte ^= 0x01;
            }
            let before = pair.bob.serialize().to_vec();
            assert!(pair.bob.decrypt(&bad_nonce, AD).is_err());
            assert_eq!(pair.bob.serialize().as_slice(), before.as_slice());

            let late = pair.bob.decrypt(&second, AD);
            assert!(late.is_ok());
            if let Ok(plaintext) = late {
                assert_eq!(plaintext, b"hidden-1");
            }
            let early = pair.bob.decrypt(&first, AD);
            assert!(early.is_ok());
            if let Ok(plaintext) = early {
                assert_eq!(plaintext, b"hidden-0");
            }
            assert_eq!(
                pair.bob.decrypt(&first, AD).err(),
                Some(SgError::ReplayDetected)
            );
        }
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(8))]

    #[test]
    fn random_out_of_order_reverse_delivery_and_replay(
        count in 1_usize..=12,
    ) {
        let pair = new_pair();
        prop_assume!(pair.is_ok());
        if let Ok(mut pair) = pair {
            let mut envelopes = Vec::new();
            for index in 0..count {
                let payload = (index as u32).to_be_bytes();
                let encrypted = pair.alice.encrypt(&payload, AD);
                prop_assume!(encrypted.is_ok());
                if let Ok(envelope) = encrypted {
                    envelopes.push(envelope);
                }
            }
            for index in (0..count).rev() {
                let decrypted = envelopes
                    .get(index)
                    .map(|envelope| pair.bob.decrypt(envelope, AD));
                prop_assert!(matches!(decrypted, Some(Ok(_))));
                if let Some(Ok(plaintext)) = decrypted {
                    prop_assert_eq!(plaintext, (index as u32).to_be_bytes());
                }
            }
            if let Some(first) = envelopes.first() {
                prop_assert_eq!(pair.bob.decrypt(first, AD).err(), Some(SgError::ReplayDetected));
            }
            prop_assert_eq!(pair.bob.skipped_key_count(), 0);
        }
    }

    #[test]
    fn arbitrary_state_bytes_never_panic_and_reencode_canonically(
        bytes in proptest::collection::vec(any::<u8>(), 0..512),
    ) {
        match RatchetState::deserialize(&bytes) {
            Ok(state) => {
                let serialized = state.serialize();
                prop_assert_eq!(serialized.as_slice(), bytes.as_slice());
            }
            Err(error) => prop_assert_eq!(error, SgError::MalformedRatchetState),
        }
    }

    #[test]
    fn mutating_any_envelope_byte_is_rejected(
        index in 0_usize..256,
        xor_byte in 1_u8..=255,
    ) {
        let pair = new_pair();
        prop_assume!(pair.is_ok());
        if let Ok(mut pair) = pair {
            let encrypted = pair.alice.encrypt(b"property-tamper", AD);
            prop_assume!(encrypted.is_ok());
            if let Ok(envelope) = encrypted {
                let mut altered = envelope.clone();
                let actual = index % altered.len();
                if let Some(byte) = altered.get_mut(actual) {
                    *byte ^= xor_byte;
                }
                let before = pair.bob.serialize().to_vec();
                let result = pair.bob.decrypt(&altered, AD);
                prop_assert!(result.is_err());
                let after = pair.bob.serialize();
                prop_assert_eq!(after.as_slice(), before.as_slice());
                prop_assert!(pair.bob.decrypt(&envelope, AD).is_ok());
            }
        }
    }
}
