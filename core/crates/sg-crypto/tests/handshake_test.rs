//! @summary Tests for the hybrid PQXDH handshake, downgrade rejection and key derivation (SG:ENG-12).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::handshake::{accept_handshake, derive_pqxdh_key, initiate_handshake};
use sg_crypto::identity::{IdentityKeys, PqSignedPreKey};
use sg_crypto::prekeys::PreKeyRotation;
use sg_crypto::secret::SecretKey;
use sg_proto::SgError;
use sg_proto::bundle::IdentityPublicBundle;
use sg_proto::initial::{initial_header_encode, initial_message_split};

struct Fixture {
    alice: IdentityKeys,
    bob: IdentityKeys,
    rotation: PreKeyRotation,
    pq: PqSignedPreKey,
    bundle: IdentityPublicBundle,
}

fn build_fixture() -> Result<Fixture, SgError> {
    let alice = IdentityKeys::from_seed([0x11_u8; 32])?;
    let bob = IdentityKeys::from_seed([0x22_u8; 32])?;
    let rotation = PreKeyRotation::initialize(&bob, 3, 100, 1_000)?;
    let pq = PqSignedPreKey::generate(&bob, 4)?;
    let mut bundle = rotation.publish_bundle(&bob, Some(pq.public_record()));
    bundle.one_time_prekey = rotation.one_time_prekey_public_records().into_iter().next();
    Ok(Fixture {
        alice,
        bob,
        rotation,
        pq,
        bundle,
    })
}

fn hex_nibble(byte: u8) -> u8 {
    match byte {
        b'0'..=b'9' => byte - b'0',
        b'a'..=b'f' => byte - b'a' + 10,
        b'A'..=b'F' => byte - b'A' + 10,
        _ => 0,
    }
}

fn decode_hex<const N: usize>(hex: &str) -> [u8; N] {
    let bytes = hex.as_bytes();
    assert_eq!(bytes.len(), N * 2);
    let mut out = [0_u8; N];
    for (index, [high, low]) in bytes.as_chunks::<2>().0.iter().enumerate() {
        if let Some(slot) = out.get_mut(index) {
            *slot = (hex_nibble(*high) << 4) | hex_nibble(*low);
        }
    }
    out
}

#[test]
fn hybrid_handshake_with_one_time_prekey_agrees_and_consumes_it() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        assert_eq!(fixture.bundle.one_time_prekey.map(|opk| opk.id), Some(100));
        let initiation = initiate_handshake(&fixture.alice, &fixture.bundle);
        assert!(initiation.is_ok());
        if let Ok(initiation) = initiation {
            let header = initiation.header().clone();
            assert_eq!(header.signed_prekey_id, 3);
            assert_eq!(header.pq_signed_prekey_id, 4);
            assert_eq!(header.one_time_prekey_id, Some(100));
            assert_eq!(
                header.signing_key,
                *fixture.alice.signing_public_key().as_bytes()
            );
            assert_eq!(header.dh_key, *fixture.alice.dh_public_key().as_bytes());
            assert_eq!(
                header.dh_signature,
                *fixture.alice.dh_signature().as_bytes()
            );

            let acceptance = accept_handshake(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &header,
                2_000,
            );
            assert!(acceptance.is_ok());
            if let Ok(acceptance) = acceptance {
                assert_eq!(
                    initiation.shared_secret().expose_secret(),
                    acceptance.shared_secret().expose_secret()
                );
                assert_eq!(initiation.associated_data(), acceptance.associated_data());

                let mut expected_ad = Vec::new();
                expected_ad.extend_from_slice(fixture.alice.dh_public_key().as_bytes());
                expected_ad.extend_from_slice(fixture.bob.dh_public_key().as_bytes());
                expected_ad.extend_from_slice(fixture.pq.encapsulation_key_bytes());
                assert_eq!(acceptance.associated_data(), expected_ad.as_slice());
                assert_eq!(acceptance.consumed_one_time_prekey_id(), Some(100));
                assert_eq!(fixture.rotation.one_time_prekey_count(), 99);
                assert_eq!(
                    acceptance.initiator_signing_key().as_bytes(),
                    fixture.alice.signing_public_key().as_bytes()
                );
            }

            // Replaying the same initial message must fail because the OPK is gone.
            assert!(matches!(
                accept_handshake(
                    &fixture.bob,
                    &mut fixture.rotation,
                    &fixture.pq,
                    &header,
                    2_000
                ),
                Err(SgError::PreKeyMismatch)
            ));
        }
    }
}

#[test]
fn hybrid_handshake_without_one_time_prekey_agrees() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        fixture.bundle.one_time_prekey = None;
        let initiation = initiate_handshake(&fixture.alice, &fixture.bundle);
        assert!(initiation.is_ok());
        if let Ok(initiation) = initiation {
            let header = initiation.header().clone();
            assert_eq!(header.one_time_prekey_id, None);
            let acceptance = accept_handshake(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &header,
                2_000,
            );
            assert!(acceptance.is_ok());
            if let Ok(acceptance) = acceptance {
                assert_eq!(
                    initiation.shared_secret().expose_secret(),
                    acceptance.shared_secret().expose_secret()
                );
                assert_eq!(acceptance.consumed_one_time_prekey_id(), None);
                assert_eq!(fixture.rotation.one_time_prekey_count(), 100);
            }
        }
    }
}

#[test]
fn downgrade_without_post_quantum_prekey_is_rejected() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(fixture) = fixture {
        let mut classical = fixture.bundle.clone();
        classical.pq_signed_prekey = None;
        assert!(matches!(
            initiate_handshake(&fixture.alice, &classical),
            Err(SgError::DowngradeDetected)
        ));

        let mut bad_signature = fixture.bundle.clone();
        if let Some(pq) = bad_signature.pq_signed_prekey.as_mut() {
            pq.signature[0] ^= 0x01;
        }
        assert!(matches!(
            initiate_handshake(&fixture.alice, &bad_signature),
            Err(SgError::InvalidSignature)
        ));
    }
}

#[test]
fn unsigned_prekey_ids_are_untrusted_and_mismatch_is_rejected() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        let mut changed_ids = fixture.bundle.clone();
        changed_ids.signed_prekey.id = 99;
        if let Some(pq) = changed_ids.pq_signed_prekey.as_mut() {
            pq.id = 98;
        }
        // The blueprint signatures cover only public keys, so verification passes.
        assert!(sg_crypto::identity::verify_bundle(&changed_ids).is_ok());
        let initiation = initiate_handshake(&fixture.alice, &changed_ids);
        assert!(initiation.is_ok());
        if let Ok(initiation) = initiation {
            let header = initiation.header().clone();
            assert_eq!(header.signed_prekey_id, 99);
            assert_eq!(header.pq_signed_prekey_id, 98);
            assert!(matches!(
                accept_handshake(
                    &fixture.bob,
                    &mut fixture.rotation,
                    &fixture.pq,
                    &header,
                    2_000
                ),
                Err(SgError::PreKeyMismatch)
            ));
        }
    }
}

#[test]
fn tampered_header_is_rejected_or_gives_a_different_key() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        let initiation = initiate_handshake(&fixture.alice, &fixture.bundle);
        assert!(initiation.is_ok());
        if let Ok(initiation) = initiation {
            let original = initiation.header().clone();
            let original_secret = *initiation.shared_secret().expose_secret();

            let mut bad_signature = original.clone();
            bad_signature.dh_signature[0] ^= 0x01;
            assert!(matches!(
                accept_handshake(
                    &fixture.bob,
                    &mut fixture.rotation,
                    &fixture.pq,
                    &bad_signature,
                    2_000
                ),
                Err(SgError::InvalidSignature)
            ));

            let mut bad_spk_id = original.clone();
            bad_spk_id.signed_prekey_id = 77;
            assert!(matches!(
                accept_handshake(
                    &fixture.bob,
                    &mut fixture.rotation,
                    &fixture.pq,
                    &bad_spk_id,
                    2_000
                ),
                Err(SgError::PreKeyMismatch)
            ));

            let mut bad_opk_id = original.clone();
            bad_opk_id.one_time_prekey_id = Some(9_999);
            assert!(matches!(
                accept_handshake(
                    &fixture.bob,
                    &mut fixture.rotation,
                    &fixture.pq,
                    &bad_opk_id,
                    2_000
                ),
                Err(SgError::PreKeyMismatch)
            ));

            let mut tampered_ct = original.clone();
            tampered_ct.kem_ciphertext[0] ^= 0x01;
            let accepted = accept_handshake(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &tampered_ct,
                2_000,
            );
            assert!(accepted.is_ok());
            if let Ok(accepted) = accepted {
                assert_ne!(accepted.shared_secret().expose_secret(), &original_secret);
            }

            // Stripping the optional OPK flag changes the shared secret.
            // accept_session rejects that change on the first ratchet message;
            // this handshake-only check sees only the different shared secret.
            let mut stripped = original;
            stripped.one_time_prekey_id = None;
            let accepted = accept_handshake(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &stripped,
                2_000,
            );
            assert!(accepted.is_ok());
            if let Ok(accepted) = accepted {
                assert_ne!(accepted.shared_secret().expose_secret(), &original_secret);
            }
        }
    }
}

#[test]
fn hybrid_key_derivation_matches_fixed_vectors() {
    let dh1 = SecretKey::from_bytes([0x01_u8; 32]);
    let dh2 = SecretKey::from_bytes([0x02_u8; 32]);
    let dh3 = SecretKey::from_bytes([0x03_u8; 32]);
    let dh4 = SecretKey::from_bytes([0x04_u8; 32]);
    let kem = SecretKey::from_bytes([0x05_u8; 32]);

    let with_opk = derive_pqxdh_key(&dh1, &dh2, &dh3, Some(&dh4), &kem);
    assert!(with_opk.is_ok());
    if let Ok(key) = with_opk {
        let expected =
            decode_hex::<32>("53AE18FAD6CC034C83EDD3F22B9C9BAAD2CD9630BE94C795DE90098C563F90B3");
        assert_eq!(key.expose_secret(), &expected);
    }

    let without_opk = derive_pqxdh_key(&dh1, &dh2, &dh3, None, &kem);
    assert!(without_opk.is_ok());
    if let Ok(key) = without_opk {
        let expected =
            decode_hex::<32>("E492C154227D409C5D8CF558CAF49D1BE8A3DB4AD85A81F3F52DE4BD470A9EB7");
        assert_eq!(key.expose_secret(), &expected);
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(16))]

    #[test]
    fn random_header_mutation_never_accepts_the_original_key(
        index in 0_usize..1_500,
        xor_byte in 1_u8..=255,
    ) {
        let fixture = build_fixture();
        prop_assume!(fixture.is_ok());
        if let Ok(mut fixture) = fixture {
            let initiation = initiate_handshake(&fixture.alice, &fixture.bundle);
            prop_assume!(initiation.is_ok());
            if let Ok(initiation) = initiation {
                let original_secret = *initiation.shared_secret().expose_secret();
                let mut encoded = initial_header_encode(initiation.header());
                let actual_index = index % encoded.len();
                if let Some(byte) = encoded.get_mut(actual_index) {
                    *byte ^= xor_byte;
                }
                match initial_message_split(&encoded) {
                    Err(error) => prop_assert_eq!(error, SgError::MalformedInitialMessage),
                    Ok((header, body)) => {
                        prop_assert!(body.is_empty());
                        let accepted = accept_handshake(
                            &fixture.bob,
                            &mut fixture.rotation,
                            &fixture.pq,
                            &header,
                            2_000,
                        );
                        if let Ok(accepted) = accepted {
                            prop_assert_ne!(accepted.shared_secret().expose_secret(), &original_secret);
                        }
                    }
                }
            }
        }
    }
}
