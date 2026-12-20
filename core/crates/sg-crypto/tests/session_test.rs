//! @summary Handshake sessions with authenticated first messages under the handshake AD (SG:ENG-12, SG:ENG-13).
#![forbid(unsafe_code)]

use sg_crypto::handshake::{accept_handshake, accept_session, initiate_handshake, start_session};
use sg_crypto::identity::{IdentityKeys, PqSignedPreKey, verify_bundle};
use sg_crypto::prekeys::PreKeyRotation;
use sg_proto::SgError;
use sg_proto::bundle::IdentityPublicBundle;
use sg_proto::initial::{initial_header_encode, initial_message_encode, initial_message_split};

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

#[test]
fn authenticated_first_message_consumes_opk_and_replies_work() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        let started = start_session(&fixture.alice, &fixture.bundle, b"first message");
        assert!(started.is_ok());
        if let Ok((initial_message, mut alice)) = started {
            assert_eq!(fixture.rotation.one_time_prekey_count(), 100);
            let accepted = accept_session(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &initial_message,
                2_000,
            );
            assert!(accepted.is_ok());
            if let Ok((plaintext, mut bob, consumed)) = accepted {
                assert_eq!(plaintext, b"first message");
                assert_eq!(consumed, Some(100));
                assert_eq!(fixture.rotation.one_time_prekey_count(), 99);

                let reply = bob.encrypt(b"reply", b"reply-ad");
                assert!(reply.is_ok());
                if let Ok(reply) = reply {
                    let decrypted = alice.decrypt(&reply, b"reply-ad");
                    assert!(decrypted.is_ok());
                    if let Ok(plaintext) = decrypted {
                        assert_eq!(plaintext, b"reply");
                    }
                }
                let follow_up = alice.encrypt(b"follow up", AD);
                assert!(follow_up.is_ok());
                if let Ok(follow_up) = follow_up {
                    let decrypted = bob.decrypt(&follow_up, AD);
                    assert!(decrypted.is_ok());
                    if let Ok(plaintext) = decrypted {
                        assert_eq!(plaintext, b"follow up");
                    }
                }
            }
            assert_eq!(
                accept_session(
                    &fixture.bob,
                    &mut fixture.rotation,
                    &fixture.pq,
                    &initial_message,
                    2_000,
                )
                .err(),
                Some(SgError::PreKeyMismatch)
            );
        }
    }
}

const AD: &[u8] = b"session-ad";

fn assert_tamper_does_not_burn_opk(
    fixture: &mut Fixture,
    initial_message: &[u8],
    expected: SgError,
) {
    let before = fixture.rotation.one_time_prekey_count();
    let failed = accept_session(
        &fixture.bob,
        &mut fixture.rotation,
        &fixture.pq,
        initial_message,
        2_000,
    );
    assert_eq!(failed.err(), Some(expected));
    assert_eq!(fixture.rotation.one_time_prekey_count(), before);
}

#[test]
fn tampered_first_message_and_stripped_opk_flag_do_not_burn_opk() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        let original = start_session(&fixture.alice, &fixture.bundle, b"secret first");
        assert!(original.is_ok());
        if let Ok((initial_message, _)) = original {
            let mut tampered = initial_message.clone();
            if let Some(last) = tampered.last_mut() {
                *last ^= 0x01;
            }
            assert_tamper_does_not_burn_opk(&mut fixture, &tampered, SgError::DecryptionFailed);

            let parsed = initial_message_split(&initial_message);
            assert!(parsed.is_ok());
            if let Ok((header, body)) = parsed {
                let stripped_header = sg_proto::initial::InitialMessageHeader {
                    one_time_prekey_id: None,
                    ..header.clone()
                };
                let stripped = initial_message_encode(&stripped_header, body);
                assert_tamper_does_not_burn_opk(&mut fixture, &stripped, SgError::DecryptionFailed);

                let missing_body = initial_header_encode(&header);
                assert_tamper_does_not_burn_opk(
                    &mut fixture,
                    &missing_body,
                    SgError::MalformedInitialMessage,
                );

                let mut bad_kem = header;
                if let Some(byte) = bad_kem.kem_ciphertext.first_mut() {
                    *byte ^= 0x01;
                }
                let bad_kem_message = initial_message_encode(&bad_kem, body);
                assert_tamper_does_not_burn_opk(
                    &mut fixture,
                    &bad_kem_message,
                    SgError::DecryptionFailed,
                );
            }

            let accepted = accept_session(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &initial_message,
                2_000,
            );
            assert!(accepted.is_ok());
            if let Ok((plaintext, _, consumed)) = accepted {
                assert_eq!(plaintext, b"secret first");
                assert_eq!(consumed, Some(100));
                assert_eq!(fixture.rotation.one_time_prekey_count(), 99);
            }
        }
    }
}

#[test]
fn handshake_only_accept_still_consumes_opk() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        let initiation = initiate_handshake(&fixture.alice, &fixture.bundle);
        assert!(initiation.is_ok());
        if let Ok(initiation) = initiation {
            let header = initiation.header().clone();
            let accepted = accept_handshake(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &header,
                2_000,
            );
            assert!(accepted.is_ok());
            assert_eq!(fixture.rotation.one_time_prekey_count(), 99);
        }
    }
}

#[test]
fn downgrade_bundle_without_pq_prekey_is_rejected() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        fixture.bundle.pq_signed_prekey = None;
        assert_eq!(
            start_session(&fixture.alice, &fixture.bundle, b"hi").err(),
            Some(SgError::DowngradeDetected)
        );
        let initiation = initiate_handshake(&fixture.alice, &fixture.bundle);
        assert_eq!(initiation.err(), Some(SgError::DowngradeDetected));
    }
}

#[test]
fn invalid_signed_pq_encapsulation_key_is_rejected_by_bundle_verification() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(fixture) = fixture {
        let forged = fixture.bob.sign_pq_signed_prekey(4, [0xFF_u8; 1184]);
        assert!(forged.is_ok());
        if let Ok(forged) = forged {
            let mut bundle = fixture.bundle.clone();
            bundle.pq_signed_prekey = Some(forged);
            assert_eq!(
                verify_bundle(&bundle).err(),
                Some(SgError::InvalidPublicKey)
            );
            assert_eq!(
                start_session(&fixture.alice, &bundle, b"hi").err(),
                Some(SgError::InvalidPublicKey)
            );
        }
    }
}

#[test]
fn session_without_opk_succeeds_without_consuming() {
    let fixture = build_fixture();
    assert!(fixture.is_ok());
    if let Ok(mut fixture) = fixture {
        fixture.bundle.one_time_prekey = None;
        let started = start_session(&fixture.alice, &fixture.bundle, b"no opk");
        assert!(started.is_ok());
        if let Ok((initial_message, _)) = started {
            let accepted = accept_session(
                &fixture.bob,
                &mut fixture.rotation,
                &fixture.pq,
                &initial_message,
                2_000,
            );
            assert!(accepted.is_ok());
            if let Ok((plaintext, _, consumed)) = accepted {
                assert_eq!(plaintext, b"no opk");
                assert_eq!(consumed, None);
                assert_eq!(fixture.rotation.one_time_prekey_count(), 100);
            }
        }
    }
}
