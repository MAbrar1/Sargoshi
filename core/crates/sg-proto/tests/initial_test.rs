//! @summary Property and framing tests for the initial handshake message parser (SG:ENG-12).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_proto::SgError;
use sg_proto::initial::{
    INITIAL_DH_KEY_LEN, INITIAL_EPHEMERAL_KEY_LEN, INITIAL_HEADER_BASE_LEN, INITIAL_HEADER_OPK_LEN,
    INITIAL_KEM_CIPHERTEXT_LEN, INITIAL_MAGIC, INITIAL_SIGNATURE_LEN, INITIAL_SIGNING_KEY_LEN,
    INITIAL_VERSION, InitialMessageHeader, initial_header_encode, initial_message_encode,
    initial_message_split,
};

fn sample_header(with_opk: bool) -> InitialMessageHeader {
    InitialMessageHeader {
        signing_key: [0x11_u8; INITIAL_SIGNING_KEY_LEN],
        dh_key: [0x22_u8; INITIAL_DH_KEY_LEN],
        dh_signature: [0x33_u8; INITIAL_SIGNATURE_LEN],
        ephemeral_key: [0x44_u8; INITIAL_EPHEMERAL_KEY_LEN],
        kem_ciphertext: [0x55_u8; INITIAL_KEM_CIPHERTEXT_LEN],
        signed_prekey_id: 7,
        pq_signed_prekey_id: 8,
        one_time_prekey_id: with_opk.then_some(9),
    }
}

#[test]
fn initial_header_layout_is_fixed_and_round_trips() {
    for (with_opk, body) in [
        (false, &b""[..]),
        (true, &b""[..]),
        (false, &b"body"[..]),
        (true, &b"body"[..]),
    ] {
        let header = sample_header(with_opk);
        let header_bytes = initial_header_encode(&header);
        let expected_len =
            INITIAL_HEADER_BASE_LEN + if with_opk { INITIAL_HEADER_OPK_LEN } else { 0 };
        assert_eq!(header_bytes.len(), expected_len);
        assert_eq!(&header_bytes[..4], INITIAL_MAGIC.as_slice());
        assert_eq!(header_bytes[4], INITIAL_VERSION);
        assert_eq!(header_bytes[5], u8::from(with_opk));

        let encoded = initial_message_encode(&header, body);
        assert_eq!(encoded.len(), expected_len + body.len());
        assert_eq!(initial_message_split(&encoded), Ok((header.clone(), body)));
        assert_eq!(initial_message_split(&header_bytes), Ok((header, &b""[..])));
    }
}

#[test]
fn initial_parser_rejects_bad_header_and_short_inputs() {
    let header = sample_header(true);
    let encoded = initial_message_encode(&header, b"message");

    for index in 0..4 {
        let mut bad = encoded.clone();
        bad[index] ^= 0x01;
        assert_eq!(
            initial_message_split(&bad),
            Err(SgError::MalformedInitialMessage)
        );
    }
    let mut bad_version = encoded.clone();
    bad_version[4] = 2;
    assert_eq!(
        initial_message_split(&bad_version),
        Err(SgError::MalformedInitialMessage)
    );
    let mut reserved_flag = encoded.clone();
    reserved_flag[5] |= 0x80;
    assert_eq!(
        initial_message_split(&reserved_flag),
        Err(SgError::MalformedInitialMessage)
    );

    let without_opk = initial_header_encode(&sample_header(false));
    assert_eq!(
        initial_message_split(&without_opk[..without_opk.len() - 1]),
        Err(SgError::MalformedInitialMessage)
    );
    let with_opk = initial_header_encode(&header);
    assert_eq!(
        initial_message_split(&with_opk[..with_opk.len() - 1]),
        Err(SgError::MalformedInitialMessage)
    );
    assert_eq!(
        initial_message_split(&encoded[..INITIAL_HEADER_BASE_LEN]),
        Err(SgError::MalformedInitialMessage)
    );
    assert_eq!(
        initial_message_split(&[]),
        Err(SgError::MalformedInitialMessage)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(48))]

    #[test]
    fn arbitrary_bytes_never_panic_and_reencode_canonically(bytes in proptest::collection::vec(any::<u8>(), 0..2_000)) {
        match initial_message_split(&bytes) {
            Ok((header, body)) => {
                let reencoded = initial_message_encode(&header, body);
                prop_assert_eq!(reencoded, bytes);
            }
            Err(error) => prop_assert_eq!(error, SgError::MalformedInitialMessage),
        }
    }

    #[test]
    fn arbitrary_headers_round_trip(
        signing_key in any::<[u8; 32]>(),
        dh_key in any::<[u8; 32]>(),
        dh_signature in any::<[u8; 64]>(),
        ephemeral_key in any::<[u8; 32]>(),
        first_ciphertext_byte in any::<u8>(),
        signed_prekey_id in any::<u32>(),
        pq_signed_prekey_id in any::<u32>(),
        opk_choice in proptest::option::of(any::<u32>()),
        body in proptest::collection::vec(any::<u8>(), 0..64),
    ) {
        let mut kem_ciphertext = [0_u8; INITIAL_KEM_CIPHERTEXT_LEN];
        if let Some(first) = kem_ciphertext.first_mut() {
            *first = first_ciphertext_byte;
        }
        let header = InitialMessageHeader {
            signing_key,
            dh_key,
            dh_signature,
            ephemeral_key,
            kem_ciphertext,
            signed_prekey_id,
            pq_signed_prekey_id,
            one_time_prekey_id: opk_choice,
        };
        let encoded = initial_message_encode(&header, &body);
        prop_assert_eq!(initial_message_split(&encoded), Ok((header, body.as_slice())));
    }

    #[test]
    fn single_byte_mutations_are_rejected_or_different(
        index in 0_usize..(INITIAL_HEADER_BASE_LEN + INITIAL_HEADER_OPK_LEN),
        xor_byte in 1_u8..=255,
        with_opk in any::<bool>(),
    ) {
        let header = sample_header(with_opk);
        let mut encoded = initial_header_encode(&header);
        if let Some(byte) = encoded.get_mut(index) {
            *byte ^= xor_byte;
            let parsed = initial_message_split(&encoded);
            if let Ok((parsed_header, body)) = parsed {
                prop_assert!(body.is_empty());
                prop_assert_eq!(initial_header_encode(&parsed_header), encoded);
                prop_assert_ne!(parsed_header, header);
            } else {
                prop_assert_eq!(parsed, Err(SgError::MalformedInitialMessage));
            }
        }
    }
}
