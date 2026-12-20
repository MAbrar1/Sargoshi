//! @summary Framing and property tests for the safety number QR payload parser (SG:ENG-14).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_proto::SgError;
use sg_proto::safety::{
    SAFETY_QR_MAX_ACCOUNT_ID_LEN, SAFETY_QR_PREFIX, SafetyQrPayload, safety_qr_decode,
    safety_qr_encode,
};

#[test]
fn qr_payload_has_the_fixed_layout_and_round_trips() {
    let payload = SafetyQrPayload::new(b"account-alice".to_vec(), [0x11_u8; 32]);
    assert!(payload.is_ok());
    if let Ok(payload) = payload {
        let expected = format!(
            "{SAFETY_QR_PREFIX}6163636f756e742d616c696365:{}",
            "11".repeat(32)
        );
        let encoded = safety_qr_encode(&payload);
        assert_eq!(encoded.as_deref(), Ok(expected.as_str()));
        assert_eq!(safety_qr_decode(&expected), Ok(payload));
    }
}

#[test]
fn qr_parser_rejects_bad_prefix_hex_and_lengths() {
    let good = format!("{SAFETY_QR_PREFIX}6162:{}", "11".repeat(32));
    assert!(safety_qr_decode(&good).is_ok());
    for bad in [
        String::new(),
        "sargoshi:verify:v2:6162:1111".to_string(),
        format!("{SAFETY_QR_PREFIX}:{}", "11".repeat(32)),
        format!("{SAFETY_QR_PREFIX}6:{}", "11".repeat(32)),
        format!("{SAFETY_QR_PREFIX}zz:{}", "11".repeat(32)),
        format!("{SAFETY_QR_PREFIX}6162:{}", "1".repeat(63)),
        format!("{SAFETY_QR_PREFIX}6162:{}", "GG".repeat(32)),
        format!("{SAFETY_QR_PREFIX}6162:{}:00", "11".repeat(32)),
        format!("{SAFETY_QR_PREFIX}6162:{}", "AA".repeat(32)),
        format!(
            "{SAFETY_QR_PREFIX}{}:{}",
            "61".repeat(SAFETY_QR_MAX_ACCOUNT_ID_LEN + 1),
            "11".repeat(32)
        ),
    ] {
        assert_eq!(safety_qr_decode(&bad), Err(SgError::MalformedSafetyQr));
    }
    assert_eq!(
        SafetyQrPayload::new(Vec::new(), [0_u8; 32]),
        Err(SgError::MalformedSafetyQr)
    );
    assert_eq!(
        SafetyQrPayload::new(vec![0_u8; SAFETY_QR_MAX_ACCOUNT_ID_LEN + 1], [0_u8; 32]),
        Err(SgError::MalformedSafetyQr)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn qr_payload_round_trips_arbitrary_fields(
        account_id in proptest::collection::vec(any::<u8>(), 1..=SAFETY_QR_MAX_ACCOUNT_ID_LEN),
        identity_key in any::<[u8; 32]>(),
    ) {
        let payload = SafetyQrPayload::new(account_id, identity_key);
        prop_assert!(payload.is_ok());
        if let Ok(payload) = payload {
            let encoded = safety_qr_encode(&payload);
            prop_assert!(encoded.is_ok());
            if let Ok(encoded) = encoded {
                prop_assert_eq!(safety_qr_decode(&encoded), Ok(payload));
            }
        }
    }

    #[test]
    fn arbitrary_qr_strings_never_panic_and_reencode_canonically(
        payload in any::<String>(),
    ) {
        match safety_qr_decode(&payload) {
            Ok(decoded) => {
                let encoded = safety_qr_encode(&decoded);
                prop_assert_eq!(encoded, Ok(payload));
            }
            Err(error) => prop_assert_eq!(error, SgError::MalformedSafetyQr),
        }
    }
}
