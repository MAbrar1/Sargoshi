//! @summary Framing and property tests for the ratchet envelope and header parser (SG:ENG-13).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_proto::SgError;
use sg_proto::envelope::{
    ENVELOPE_ENCRYPTED_HEADER_LEN, ENVELOPE_ENCRYPTED_HEADER_VERSION, ENVELOPE_HEADER_LEN,
    ENVELOPE_HEADER_NONCE_LEN, ENVELOPE_TAG_LEN, ENVELOPE_VERSION, Envelope, RatchetHeader,
    envelope_decode, envelope_encode_encrypted_header, envelope_encode_plain,
    ratchet_header_decode, ratchet_header_encode,
};

fn sample_header() -> RatchetHeader {
    RatchetHeader {
        version: ENVELOPE_VERSION,
        ratchet_key: [0x5a_u8; 32],
        previous_chain_length: 7,
        message_number: 9,
    }
}

#[test]
fn plain_header_and_envelope_have_the_fixed_layout() {
    let header = sample_header();
    let header_bytes = ratchet_header_encode(&header);
    assert_eq!(header_bytes.len(), ENVELOPE_HEADER_LEN);
    assert_eq!(header_bytes[0], ENVELOPE_VERSION);
    assert_eq!(&header_bytes[1..33], &[0x5a_u8; 32]);
    assert_eq!(&header_bytes[33..37], &7_u32.to_be_bytes());
    assert_eq!(&header_bytes[37..41], &9_u32.to_be_bytes());
    assert_eq!(ratchet_header_decode(&header_bytes), Ok(header));

    let ciphertext = [0x33_u8; 32];
    let envelope = envelope_encode_plain(&header, &ciphertext);
    assert_eq!(envelope.len(), ENVELOPE_HEADER_LEN + ciphertext.len());
    assert_eq!(
        envelope_decode(&envelope),
        Ok(Envelope::Plain {
            header,
            ciphertext: &ciphertext,
        })
    );
}

#[test]
fn encrypted_header_envelope_round_trips_and_hides_the_header() {
    let nonce = [0x11_u8; ENVELOPE_HEADER_NONCE_LEN];
    let encrypted_header = [0x22_u8; ENVELOPE_ENCRYPTED_HEADER_LEN];
    let ciphertext = [0x44_u8; 48];
    let envelope = envelope_encode_encrypted_header(&nonce, &encrypted_header, &ciphertext);
    assert_eq!(envelope[0], ENVELOPE_ENCRYPTED_HEADER_VERSION);
    assert_eq!(
        envelope_decode(&envelope),
        Ok(Envelope::EncryptedHeader {
            nonce,
            encrypted_header: &encrypted_header,
            ciphertext: &ciphertext,
        })
    );
}

#[test]
fn envelope_parser_rejects_bad_versions_and_short_inputs() {
    let header = sample_header();
    let plain = envelope_encode_plain(&header, &[0_u8; ENVELOPE_TAG_LEN]);
    let mut bad_version = plain.clone();
    if let Some(first) = bad_version.first_mut() {
        *first = 2;
    }
    assert_eq!(
        envelope_decode(&bad_version),
        Err(SgError::MalformedEnvelope)
    );
    for index in [1_usize, 3, 20, 40] {
        let mut changed = plain.clone();
        if let Some(byte) = changed.get_mut(index) {
            *byte ^= 0x01;
        }
        let decoded = envelope_decode(&changed);
        assert!(decoded.is_ok());
        if let Ok(Envelope::Plain { header: parsed, .. }) = decoded {
            assert_ne!(parsed, header);
        }
    }
    assert_eq!(envelope_decode(&[]), Err(SgError::MalformedEnvelope));
    assert_eq!(
        envelope_decode(&plain[..ENVELOPE_HEADER_LEN]),
        Err(SgError::MalformedEnvelope)
    );
    assert_eq!(
        envelope_decode(&plain[..plain.len() - 1]),
        Err(SgError::MalformedEnvelope)
    );

    let encrypted = envelope_encode_encrypted_header(
        &[0_u8; ENVELOPE_HEADER_NONCE_LEN],
        &[0_u8; ENVELOPE_ENCRYPTED_HEADER_LEN],
        &[0_u8; ENVELOPE_TAG_LEN],
    );
    assert_eq!(
        envelope_decode(&encrypted[..encrypted.len() - 1]),
        Err(SgError::MalformedEnvelope)
    );
    for bad_version in [0_u8, 2, 0x80, 0x82, 255] {
        let mut bad = encrypted.clone();
        if let Some(first) = bad.first_mut() {
            *first = bad_version;
        }
        assert_eq!(envelope_decode(&bad), Err(SgError::MalformedEnvelope));
    }
    assert_eq!(
        ratchet_header_decode(&[0_u8; ENVELOPE_HEADER_LEN - 1]),
        Err(SgError::MalformedEnvelope)
    );
    let mut header_bytes = ratchet_header_encode(&header);
    if let Some(first) = header_bytes.first_mut() {
        *first = ENVELOPE_ENCRYPTED_HEADER_VERSION;
    }
    assert_eq!(
        ratchet_header_decode(&header_bytes),
        Err(SgError::MalformedEnvelope)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn arbitrary_bytes_never_panic_and_reencode_canonically(
        bytes in proptest::collection::vec(any::<u8>(), 0..256),
    ) {
        match envelope_decode(&bytes) {
            Ok(Envelope::Plain { header, ciphertext }) => {
                prop_assert_eq!(envelope_encode_plain(&header, ciphertext), bytes);
            }
            Ok(Envelope::EncryptedHeader { nonce, encrypted_header, ciphertext }) => {
                let mut header_array = [0_u8; ENVELOPE_ENCRYPTED_HEADER_LEN];
                header_array.copy_from_slice(encrypted_header);
                prop_assert_eq!(
                    envelope_encode_encrypted_header(&nonce, &header_array, ciphertext),
                    bytes
                );
            }
            Err(error) => prop_assert_eq!(error, SgError::MalformedEnvelope),
        }
    }

    #[test]
    fn arbitrary_headers_round_trip(
        ratchet_key in any::<[u8; 32]>(),
        previous_chain_length in any::<u32>(),
        message_number in any::<u32>(),
        ciphertext in proptest::collection::vec(any::<u8>(), ENVELOPE_TAG_LEN..64),
    ) {
        let header = RatchetHeader {
            version: ENVELOPE_VERSION,
            ratchet_key,
            previous_chain_length,
            message_number,
        };
        let encoded = envelope_encode_plain(&header, &ciphertext);
        prop_assert_eq!(
            envelope_decode(&encoded),
            Ok(Envelope::Plain {
                header,
                ciphertext: ciphertext.as_slice(),
            })
        );
    }
}
