//! @summary Padding bucket boundary, malformed padding and property tests (SG:ENG-14).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::padding::{pad_message, padded_length, unpad_message};
use sg_proto::SgError;

#[test]
fn padding_rounds_to_160_byte_buckets() {
    for (input_len, expected_len) in [
        (0_usize, 160_usize),
        (1, 160),
        (155, 160),
        (156, 160),
        (157, 320),
        (160, 320),
        (316, 320),
        (317, 480),
    ] {
        let plaintext = vec![0x5a_u8; input_len];
        let padded = pad_message(&plaintext);
        assert!(padded.is_ok());
        if let Ok(padded) = padded {
            assert_eq!(padded.len(), expected_len);
            assert_eq!(padded_length(input_len), Ok(expected_len));
            assert_eq!(padded.len() % 160, 0);
            assert_eq!(
                padded.get(padded.len() - 4..),
                Some(
                    u32::try_from(input_len)
                        .unwrap_or(u32::MAX)
                        .to_be_bytes()
                        .as_slice()
                )
            );
            assert_eq!(unpad_message(&padded), Ok(plaintext));
        }
    }
    assert_eq!(padded_length(usize::MAX), Err(SgError::InvalidParameters));
}

#[test]
fn malformed_padding_is_rejected() {
    assert_eq!(unpad_message(&[]), Err(SgError::DecryptionFailed));
    assert_eq!(unpad_message(&[0_u8; 159]), Err(SgError::DecryptionFailed));
    assert_eq!(unpad_message(&[1_u8; 160]), Err(SgError::DecryptionFailed));
    let mut bad_pad = [0_u8; 160];
    if let Some(byte) = bad_pad.get_mut(10) {
        *byte = 1;
    }
    if let Some(suffix) = bad_pad.get_mut(156..160) {
        suffix.copy_from_slice(&5_u32.to_be_bytes());
    }
    assert_eq!(unpad_message(&bad_pad), Err(SgError::DecryptionFailed));
    let mut too_long = [0_u8; 160];
    if let Some(suffix) = too_long.get_mut(156..160) {
        suffix.copy_from_slice(&157_u32.to_be_bytes());
    }
    assert_eq!(unpad_message(&too_long), Err(SgError::DecryptionFailed));
    let mut non_canonical = [0_u8; 320];
    if let Some(suffix) = non_canonical.get_mut(316..320) {
        suffix.copy_from_slice(&5_u32.to_be_bytes());
    }
    assert_eq!(
        unpad_message(&non_canonical),
        Err(SgError::DecryptionFailed)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn arbitrary_plaintexts_round_trip(plaintext in proptest::collection::vec(any::<u8>(), 0..=4096)) {
        let padded = pad_message(&plaintext);
        prop_assert!(padded.is_ok());
        if let Ok(padded) = padded {
            prop_assert_eq!(padded.len() % 160, 0);
            prop_assert!(padded.len() >= plaintext.len() + 4);
            prop_assert_eq!(unpad_message(&padded), Ok(plaintext));
        }
    }
}
