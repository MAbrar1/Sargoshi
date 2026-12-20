//! @summary Property and framing tests for the identity bundle parser (SG:ENG-11).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_proto::SgError;
use sg_proto::bundle::{
    BUNDLE_BASE_LEN, BUNDLE_DH_KEY_LEN, BUNDLE_MAGIC, BUNDLE_OPK_LEN, BUNDLE_PQ_KEY_LEN,
    BUNDLE_PQ_SPK_LEN, BUNDLE_SIGNATURE_LEN, BUNDLE_SIGNING_KEY_LEN, BUNDLE_SPK_LEN,
    BUNDLE_VERSION, IdentityPublicBundle, OneTimePreKeyPublic, PqSignedPreKeyPublic,
    SignedPreKeyPublic, bundle_decode, bundle_encode,
};

fn sample_bundle(with_pq: bool, with_opk: bool) -> IdentityPublicBundle {
    IdentityPublicBundle {
        signing_key: [0x11_u8; BUNDLE_SIGNING_KEY_LEN],
        dh_key: [0x22_u8; BUNDLE_DH_KEY_LEN],
        dh_signature: [0x33_u8; BUNDLE_SIGNATURE_LEN],
        signed_prekey: SignedPreKeyPublic {
            id: 7,
            public_key: [0x44_u8; BUNDLE_DH_KEY_LEN],
            created_at: 1_700_000_000,
            signature: [0x55_u8; BUNDLE_SIGNATURE_LEN],
        },
        pq_signed_prekey: with_pq.then_some(PqSignedPreKeyPublic {
            id: 8,
            encapsulation_key: [0x66_u8; BUNDLE_PQ_KEY_LEN],
            signature: [0x77_u8; BUNDLE_SIGNATURE_LEN],
        }),
        one_time_prekey: with_opk.then_some(OneTimePreKeyPublic {
            id: 9,
            public_key: [0x88_u8; BUNDLE_DH_KEY_LEN],
        }),
    }
}

#[test]
fn bundle_layout_is_fixed_and_round_trips_all_flag_combinations() {
    for (with_pq, with_opk) in [(false, false), (true, false), (false, true), (true, true)] {
        let bundle = sample_bundle(with_pq, with_opk);
        let encoded = bundle_encode(&bundle);
        let expected_len = BUNDLE_BASE_LEN
            + if with_pq { BUNDLE_PQ_SPK_LEN } else { 0 }
            + if with_opk { BUNDLE_OPK_LEN } else { 0 };
        assert_eq!(encoded.len(), expected_len);
        assert_eq!(&encoded[..4], BUNDLE_MAGIC.as_slice());
        assert_eq!(encoded[4], BUNDLE_VERSION);
        let expected_flags = u8::from(with_pq) | (u8::from(with_opk) << 1);
        assert_eq!(encoded[5], expected_flags);
        assert_eq!(bundle_decode(&encoded), Ok(bundle));
    }
    assert_eq!(BUNDLE_SPK_LEN, 108);
}

#[test]
fn bundle_parser_rejects_bad_header_length_and_flags() {
    let bundle = sample_bundle(true, true);
    let encoded = bundle_encode(&bundle);

    for index in 0..4 {
        let mut bad = encoded.clone();
        bad[index] ^= 0x01;
        assert_eq!(bundle_decode(&bad), Err(SgError::MalformedBundle));
    }
    let mut bad_version = encoded.clone();
    bad_version[4] = 2;
    assert_eq!(bundle_decode(&bad_version), Err(SgError::MalformedBundle));
    let mut reserved_flag = encoded.clone();
    reserved_flag[5] |= 0x80;
    assert_eq!(bundle_decode(&reserved_flag), Err(SgError::MalformedBundle));

    let missing_flags = sample_bundle(false, false);
    let short_encoded = bundle_encode(&missing_flags);
    let mut wrong_len = short_encoded.clone();
    wrong_len.push(0);
    assert_eq!(bundle_decode(&wrong_len), Err(SgError::MalformedBundle));
    assert_eq!(
        bundle_decode(&short_encoded[..short_encoded.len() - 1]),
        Err(SgError::MalformedBundle)
    );
    assert_eq!(
        bundle_decode(&short_encoded[..BUNDLE_VERSION as usize]),
        Err(SgError::MalformedBundle)
    );
    assert_eq!(bundle_decode(&[]), Err(SgError::MalformedBundle));
    assert_eq!(
        bundle_decode(&encoded[..encoded.len() - 1]),
        Err(SgError::MalformedBundle)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(32))]

    #[test]
    fn bundle_round_trips_arbitrary_fields(
        signing_key in any::<[u8; 32]>(),
        dh_key in any::<[u8; 32]>(),
        dh_signature in any::<[u8; 32]>(),
        spk_id in any::<u32>(),
        spk_key in any::<[u8; 32]>(),
        spk_created in any::<u64>(),
        spk_signature in any::<[u8; 32]>(),
        pq_present in any::<bool>(),
        pq_ek_first in any::<u8>(),
        opk_present in any::<bool>(),
        opk_id in any::<u32>(),
        opk_key in any::<[u8; 32]>(),
    ) {
        let mut dh_signature_64 = [0_u8; BUNDLE_SIGNATURE_LEN];
        let (first, _) = dh_signature_64.split_at_mut(32);
        first.copy_from_slice(&dh_signature);
        let mut spk_signature_64 = [0_u8; BUNDLE_SIGNATURE_LEN];
        let (first, _) = spk_signature_64.split_at_mut(32);
        first.copy_from_slice(&spk_signature);
        let mut encapsulation_key = [0_u8; BUNDLE_PQ_KEY_LEN];
        if let Some(first) = encapsulation_key.first_mut() {
            *first = pq_ek_first;
        }
        let bundle = IdentityPublicBundle {
            signing_key,
            dh_key,
            dh_signature: dh_signature_64,
            signed_prekey: SignedPreKeyPublic {
                id: spk_id,
                public_key: spk_key,
                created_at: spk_created,
                signature: spk_signature_64,
            },
            pq_signed_prekey: pq_present.then(|| PqSignedPreKeyPublic {
                id: spk_id.wrapping_add(1),
                encapsulation_key,
                signature: [0x5a_u8; BUNDLE_SIGNATURE_LEN],
            }),
            one_time_prekey: opk_present.then_some(OneTimePreKeyPublic {
                id: opk_id,
                public_key: opk_key,
            }),
        };
        let encoded = bundle_encode(&bundle);
        prop_assert_eq!(bundle_decode(&encoded), Ok(bundle));
    }

    #[test]
    fn arbitrary_bytes_decode_only_when_canonical(bytes in prop::collection::vec(any::<u8>(), 0..=1600)) {
        if let Ok(bundle) = bundle_decode(&bytes) {
            prop_assert_eq!(bundle_encode(&bundle), bytes);
        }
    }

    #[test]
    fn mutating_any_byte_never_panics_and_reencoding_is_canonical(
        bytes in prop::collection::vec(any::<u8>(), BUNDLE_BASE_LEN..=BUNDLE_BASE_LEN + BUNDLE_PQ_SPK_LEN + BUNDLE_OPK_LEN),
        index_seed in any::<usize>(),
        value in any::<u8>(),
    ) {
        let mut mutated = bytes;
        let index = index_seed % mutated.len();
        mutated[index] ^= value;
        if let Ok(bundle) = bundle_decode(&mutated) {
            prop_assert_eq!(bundle_encode(&bundle), mutated);
        }
    }
}
