//! @summary Tests for identity keys, signed bundles, tampering and prekey rotation (SG:ENG-11).
#![forbid(unsafe_code)]

use std::collections::BTreeSet;

use proptest::prelude::*;
use sg_crypto::asymmetric::X25519SecretKey;
use sg_crypto::identity::{
    IdentityKeys, OneTimePreKey, SignedPreKey, VerifiedBundle, verify_bundle,
};
use sg_crypto::prekeys::{
    OPK_REPLENISH_THRESHOLD, OPK_TARGET_COUNT, PreKeyRotation, SPK_GRACE_INTERVAL_SECS,
    SPK_ROTATION_INTERVAL_SECS,
};
use sg_proto::SgError;
use sg_proto::bundle::{
    BUNDLE_DH_KEY_LEN, BUNDLE_PQ_KEY_LEN, BUNDLE_SIGNATURE_LEN, IdentityPublicBundle,
    bundle_decode, bundle_encode,
};

const SIGNED_BUNDLE_BYTES: usize = 32
    + BUNDLE_DH_KEY_LEN
    + BUNDLE_SIGNATURE_LEN
    + BUNDLE_DH_KEY_LEN
    + BUNDLE_SIGNATURE_LEN
    + BUNDLE_PQ_KEY_LEN
    + BUNDLE_SIGNATURE_LEN;

fn identity_for(seed: u8) -> Result<IdentityKeys, SgError> {
    IdentityKeys::from_seed([seed; 32])
}

fn signed_bundle(identity: &IdentityKeys) -> Result<IdentityPublicBundle, SgError> {
    let signed_prekey = SignedPreKey::generate(identity, 3, 1_700_000_000)?;
    let pq = identity.sign_pq_signed_prekey(4, [0xab_u8; BUNDLE_PQ_KEY_LEN])?;
    let one_time = OneTimePreKey::generate(5)?;
    let mut bundle = identity.publish_bundle(&signed_prekey, Some(pq));
    bundle.one_time_prekey = Some(one_time.public_record());
    Ok(bundle)
}

fn flip_signed_byte(bundle: &IdentityPublicBundle, index: usize) -> IdentityPublicBundle {
    let mut mutated = bundle.clone();
    let mut rest = index;
    if rest < 32 {
        mutated.signing_key[rest] ^= 0x01;
        return mutated;
    }
    rest -= 32;
    if rest < BUNDLE_DH_KEY_LEN {
        mutated.dh_key[rest] ^= 0x01;
        return mutated;
    }
    rest -= BUNDLE_DH_KEY_LEN;
    if rest < BUNDLE_SIGNATURE_LEN {
        mutated.dh_signature[rest] ^= 0x01;
        return mutated;
    }
    rest -= BUNDLE_SIGNATURE_LEN;
    if rest < BUNDLE_DH_KEY_LEN {
        mutated.signed_prekey.public_key[rest] ^= 0x01;
        return mutated;
    }
    rest -= BUNDLE_DH_KEY_LEN;
    if rest < BUNDLE_SIGNATURE_LEN {
        mutated.signed_prekey.signature[rest] ^= 0x01;
        return mutated;
    }
    rest -= BUNDLE_SIGNATURE_LEN;
    if let Some(pq) = mutated.pq_signed_prekey.as_mut() {
        if rest < BUNDLE_PQ_KEY_LEN {
            pq.encapsulation_key[rest] ^= 0x01;
            return mutated;
        }
        rest -= BUNDLE_PQ_KEY_LEN;
        if rest < BUNDLE_SIGNATURE_LEN {
            pq.signature[rest] ^= 0x01;
            return mutated;
        }
    }
    mutated
}

#[test]
fn identity_round_trip_bundle_signatures_and_verification() {
    let identity = identity_for(7);
    assert!(identity.is_ok());
    if let Ok(identity) = identity {
        let spk = SignedPreKey::generate(&identity, 3, 1_700_000_000);
        assert!(spk.is_ok());
        if let Ok(spk) = spk {
            let pq = identity.sign_pq_signed_prekey(4, [0xab_u8; BUNDLE_PQ_KEY_LEN]);
            let opk = OneTimePreKey::generate(5);
            assert!(pq.is_ok() && opk.is_ok());
            if let (Ok(pq), Ok(opk)) = (pq, opk) {
                let mut bundle = identity.publish_bundle(&spk, Some(pq.clone()));
                assert!(bundle.one_time_prekey.is_none());
                bundle.one_time_prekey = Some(opk.public_record());

                let encoded = bundle_encode(&bundle);
                assert_eq!(bundle_decode(&encoded), Ok(bundle.clone()));

                let verified = verify_bundle(&bundle);
                assert!(verified.is_ok());
                if let Ok(verified) = verified {
                    assert_eq!(
                        verified.signing_key.as_bytes(),
                        identity.signing_public_key().as_bytes()
                    );
                    assert_eq!(
                        verified.dh_public_key.as_bytes(),
                        identity.dh_public_key().as_bytes()
                    );
                    assert_eq!(verified.signed_prekey.id, 3);
                    assert_eq!(verified.signed_prekey.created_at, 1_700_000_000);
                    assert_eq!(
                        verified.signed_prekey.public_key.as_bytes(),
                        spk.secret_key().public_key().as_bytes()
                    );
                    assert_eq!(
                        verified.pq_signed_prekey.as_ref().map(|item| item.id),
                        Some(4)
                    );
                    assert_eq!(
                        verified
                            .pq_signed_prekey
                            .as_ref()
                            .map(|item| item.encapsulation_key.as_slice()),
                        Some([0xab_u8; BUNDLE_PQ_KEY_LEN].as_slice())
                    );
                    assert_eq!(verified.one_time_prekey.map(|item| item.id), Some(5));
                    assert_eq!(
                        verified.one_time_prekey.map(|item| item.public_key),
                        Some(opk.secret_key().public_key())
                    );

                    let peer = X25519SecretKey::from_bytes([0x99_u8; 32]);
                    let peer_side = peer.diffie_hellman(&verified.signed_prekey.public_key);
                    let local_side = spk.secret_key().diffie_hellman(&peer.public_key());
                    assert!(peer_side.is_ok() && local_side.is_ok());
                    if let (Ok(peer_side), Ok(local_side)) = (peer_side, local_side) {
                        assert_eq!(peer_side.expose_secret(), local_side.expose_secret());
                    }
                }
            }
        }
    }
}

#[test]
fn signed_bundle_field_edge_tampering_is_rejected() {
    let identity = identity_for(11);
    assert!(identity.is_ok());
    if let Ok(identity) = identity {
        let bundle = signed_bundle(&identity);
        assert!(bundle.is_ok());
        if let Ok(bundle) = bundle {
            assert!(verify_bundle(&bundle).is_ok());
            let field_ranges = [
                (0_usize, 32_usize),
                (32, 32 + BUNDLE_DH_KEY_LEN),
                (
                    32 + BUNDLE_DH_KEY_LEN,
                    32 + BUNDLE_DH_KEY_LEN + BUNDLE_SIGNATURE_LEN,
                ),
                (
                    32 + BUNDLE_DH_KEY_LEN + BUNDLE_SIGNATURE_LEN,
                    32 + 2 * BUNDLE_DH_KEY_LEN + BUNDLE_SIGNATURE_LEN,
                ),
                (
                    32 + 2 * BUNDLE_DH_KEY_LEN + BUNDLE_SIGNATURE_LEN,
                    32 + 2 * BUNDLE_DH_KEY_LEN + 2 * BUNDLE_SIGNATURE_LEN,
                ),
                (
                    32 + 2 * BUNDLE_DH_KEY_LEN + 2 * BUNDLE_SIGNATURE_LEN,
                    32 + 2 * BUNDLE_DH_KEY_LEN + 2 * BUNDLE_SIGNATURE_LEN + BUNDLE_PQ_KEY_LEN,
                ),
                (
                    32 + 2 * BUNDLE_DH_KEY_LEN + 2 * BUNDLE_SIGNATURE_LEN + BUNDLE_PQ_KEY_LEN,
                    SIGNED_BUNDLE_BYTES,
                ),
            ];
            for (start, end) in field_ranges {
                assert!(start < end && end <= SIGNED_BUNDLE_BYTES);
                let middle = start + (end - start) / 2;
                for index in [start, middle, end - 1] {
                    let mutated = flip_signed_byte(&bundle, index);
                    assert!(
                        verify_bundle(&mutated).is_err(),
                        "mutation at signed offset {index} must fail"
                    );
                }
            }
        }
    }
}

#[test]
fn encoded_wire_tampering_at_signed_offsets_is_rejected() {
    let identity = identity_for(12);
    assert!(identity.is_ok());
    if let Ok(identity) = identity {
        let bundle = signed_bundle(&identity);
        assert!(bundle.is_ok());
        if let Ok(bundle) = bundle {
            let encoded = bundle_encode(&bundle);
            for offset in [6_usize, 38, 70, 138, 178, 246, 1430] {
                let mut tampered = encoded.clone();
                tampered[offset] ^= 0x01;
                let decoded = bundle_decode(&tampered);
                match decoded {
                    Ok(decoded) => assert!(verify_bundle(&decoded).is_err()),
                    Err(error) => assert_eq!(error, SgError::MalformedBundle),
                }
            }
        }
    }
}

#[test]
fn rotation_round_trip_replenishes_and_rotates_signed_prekey() {
    let identity = identity_for(21);
    assert!(identity.is_ok());
    if let Ok(identity) = identity {
        let rotation = PreKeyRotation::initialize(&identity, 1, 1, 1_000);
        assert!(rotation.is_ok());
        if let Ok(mut rotation) = rotation {
            assert_eq!(rotation.one_time_prekey_count(), OPK_TARGET_COUNT);
            assert_eq!(rotation.current_signed_prekey().id(), 1);
            let ids: Vec<u32> = rotation
                .one_time_prekey_public_records()
                .iter()
                .map(|record| record.id)
                .collect();
            assert_eq!(ids.first(), Some(&1));
            assert_eq!(ids.last(), Some(&(OPK_TARGET_COUNT as u32)));
            assert_eq!(
                rotation.publish_bundle(&identity, None),
                identity.publish_bundle(rotation.current_signed_prekey(), None)
            );

            let first_bundle = rotation.publish_bundle(&identity, None);
            let first_encoded = bundle_encode(&first_bundle);
            assert!(verify_bundle(&first_bundle).is_ok());

            for id in 1..=76_u32 {
                assert!(rotation.consume_one_time_prekey(id).is_some());
            }
            assert!(rotation.consume_one_time_prekey(76).is_none());
            assert_eq!(rotation.one_time_prekey_count(), OPK_TARGET_COUNT - 76);
            assert!(rotation.one_time_prekey_count() < OPK_REPLENISH_THRESHOLD);

            let before_interval = 1_000 + SPK_ROTATION_INTERVAL_SECS - 1;
            let outcome = rotation.rotate_if_needed(&identity, before_interval);
            assert_eq!(
                outcome,
                Ok(sg_crypto::prekeys::RotationOutcome {
                    signed_prekey_rotated: false,
                    one_time_prekeys_created: 76,
                })
            );
            assert_eq!(rotation.one_time_prekey_count(), OPK_TARGET_COUNT);
            let refilled_ids: Vec<u32> = rotation
                .one_time_prekey_public_records()
                .iter()
                .map(|record| record.id)
                .collect();
            let unique: BTreeSet<u32> = refilled_ids.iter().copied().collect();
            assert_eq!(unique.len(), OPK_TARGET_COUNT);
            assert_eq!(unique.first(), Some(&77));
            assert_eq!(unique.last(), Some(&176));

            let boundary = 1_000 + SPK_ROTATION_INTERVAL_SECS;
            let outcome = rotation.rotate_if_needed(&identity, boundary);
            assert_eq!(
                outcome,
                Ok(sg_crypto::prekeys::RotationOutcome {
                    signed_prekey_rotated: true,
                    one_time_prekeys_created: 0,
                })
            );
            assert_eq!(rotation.current_signed_prekey().id(), 2);
            assert_eq!(rotation.current_signed_prekey().created_at(), boundary);
            assert!(rotation.signed_prekey_secret(1, boundary).is_some());
            assert!(rotation.signed_prekey_secret(2, boundary).is_some());

            let pq = identity.sign_pq_signed_prekey(7, [0x5c_u8; BUNDLE_PQ_KEY_LEN]);
            assert!(pq.is_ok());
            if let Ok(pq) = pq {
                let second_bundle = rotation.publish_bundle(&identity, Some(pq));
                assert_eq!(second_bundle.signed_prekey.id, 2);
                assert_eq!(
                    second_bundle.signing_key.as_slice(),
                    identity.signing_public_key().as_bytes().as_slice()
                );
                let encoded = bundle_encode(&second_bundle);
                assert_eq!(bundle_decode(&encoded), Ok(second_bundle.clone()));
                let verified: Result<VerifiedBundle, SgError> = verify_bundle(&second_bundle);
                assert!(verified.is_ok());
                if let Ok(verified) = verified {
                    assert_eq!(
                        verified.signing_key.as_bytes(),
                        identity.signing_public_key().as_bytes()
                    );
                    assert_eq!(verified.signed_prekey.id, 2);
                    assert!(verified.pq_signed_prekey.is_some());
                }
            }

            let last_grace_moment = boundary + SPK_GRACE_INTERVAL_SECS - 1;
            assert!(
                rotation
                    .signed_prekey_secret(1, last_grace_moment)
                    .is_some()
            );
            let grace_end = boundary + SPK_GRACE_INTERVAL_SECS;
            assert!(rotation.signed_prekey_secret(1, grace_end).is_none());
            assert!(rotation.signed_prekey_secret(2, grace_end).is_some());

            let next_boundary = boundary + SPK_ROTATION_INTERVAL_SECS;
            let outcome = rotation.rotate_if_needed(&identity, next_boundary);
            assert_eq!(
                outcome,
                Ok(sg_crypto::prekeys::RotationOutcome {
                    signed_prekey_rotated: true,
                    one_time_prekeys_created: 0,
                })
            );
            assert_eq!(rotation.current_signed_prekey().id(), 3);
            assert!(rotation.signed_prekey_secret(2, next_boundary).is_some());
            assert!(rotation.signed_prekey_secret(1, next_boundary).is_none());

            assert!(verify_bundle(&first_bundle).is_ok());
            let decoded_first = bundle_decode(&first_encoded);
            assert!(decoded_first.is_ok());
            if let Ok(decoded_first) = decoded_first {
                assert!(verify_bundle(&decoded_first).is_ok());
            }
        }
    }
}

#[test]
fn generated_identities_differ_and_seed_derivation_is_deterministic() {
    let first = IdentityKeys::generate();
    let second = IdentityKeys::generate();
    assert!(first.is_ok() && second.is_ok());
    if let (Ok(first), Ok(second)) = (first, second) {
        assert_ne!(
            first.signing_public_key().as_bytes(),
            second.signing_public_key().as_bytes()
        );
        assert_ne!(
            first.dh_public_key().as_bytes(),
            second.dh_public_key().as_bytes()
        );
    }
    let seeded_a = IdentityKeys::from_seed([9_u8; 32]);
    let seeded_b = IdentityKeys::from_seed([9_u8; 32]);
    let other = IdentityKeys::from_seed([10_u8; 32]);
    assert!(seeded_a.is_ok() && seeded_b.is_ok() && other.is_ok());
    if let (Ok(seeded_a), Ok(seeded_b), Ok(other)) = (seeded_a, seeded_b, other) {
        assert_eq!(
            seeded_a.signing_public_key().as_bytes(),
            seeded_b.signing_public_key().as_bytes()
        );
        assert_eq!(seeded_a.dh_public_key(), seeded_b.dh_public_key());
        assert_eq!(seeded_a.dh_signature(), seeded_b.dh_signature());
        assert_ne!(
            seeded_a.signing_public_key().as_bytes(),
            other.signing_public_key().as_bytes()
        );
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(24))]

    #[test]
    fn random_mutation_of_a_signed_bundle_byte_fails_verification(
        seed in any::<[u8; 32]>(),
        index_seed in any::<usize>(),
    ) {
        let identity = IdentityKeys::from_seed(seed);
        prop_assert!(identity.is_ok());
        if let Ok(identity) = identity {
            let bundle = signed_bundle(&identity);
            prop_assert!(bundle.is_ok());
            if let Ok(bundle) = bundle {
                prop_assert!(verify_bundle(&bundle).is_ok());
                let index = index_seed % SIGNED_BUNDLE_BYTES;
                let mutated = flip_signed_byte(&bundle, index);
                prop_assert!(verify_bundle(&mutated).is_err());
            }
        }
    }
}
