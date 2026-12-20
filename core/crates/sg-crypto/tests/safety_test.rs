//! @summary Safety number fixed vectors, symmetry, QR payload and property tests (SG:ENG-14).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::safety::{
    SAFETY_NUMBER_DIGITS, SafetyNumberParty, safety_number, safety_party_from_qr, safety_qr_payload,
};
use sg_proto::SgError;
use sg_proto::safety::SAFETY_QR_PREFIX;

const EXPECTED_SAFETY_NUMBER: &str =
    "44224 30553 54871 18996 53828 99204 73926 98412 66331 91150 26015 00492";
const EXPECTED_QR: &str = "sargoshi:verify:v1:6163636f756e742d616c696365:1111111111111111111111111111111111111111111111111111111111111111";

#[test]
fn safety_number_matches_fixed_vector_and_is_symmetric() {
    let alice = SafetyNumberParty::new(b"account-alice".to_vec(), [0x11_u8; 32]);
    let bob = SafetyNumberParty::new(b"account-bob".to_vec(), [0x22_u8; 32]);
    assert!(alice.is_ok() && bob.is_ok());
    if let (Ok(alice), Ok(bob)) = (alice, bob) {
        let number = safety_number(&alice, &bob);
        assert_eq!(number, EXPECTED_SAFETY_NUMBER);
        assert_eq!(safety_number(&bob, &alice), number);
        let digits: String = number.chars().filter(char::is_ascii_digit).collect();
        assert_eq!(digits.len(), SAFETY_NUMBER_DIGITS);
        let groups: Vec<&str> = number.split(' ').collect();
        assert_eq!(groups.len(), 12);
        assert!(groups.iter().all(|group| group.len() == 5));
        let qr = safety_qr_payload(&alice);
        assert_eq!(qr.as_deref(), Ok(EXPECTED_QR));
        assert!(EXPECTED_QR.starts_with(SAFETY_QR_PREFIX));
        let parsed = safety_party_from_qr(EXPECTED_QR);
        assert_eq!(parsed, Ok(alice));
    }
}

#[test]
fn changing_identity_key_or_account_changes_the_number() {
    let alice = SafetyNumberParty::new(b"account-alice".to_vec(), [0x11_u8; 32]);
    let bob = SafetyNumberParty::new(b"account-bob".to_vec(), [0x22_u8; 32]);
    let other_key = SafetyNumberParty::new(b"account-bob".to_vec(), [0x23_u8; 32]);
    let other_account = SafetyNumberParty::new(b"account-carol".to_vec(), [0x22_u8; 32]);
    assert!(alice.is_ok() && bob.is_ok() && other_key.is_ok() && other_account.is_ok());
    if let (Ok(alice), Ok(bob), Ok(other_key), Ok(other_account)) =
        (alice, bob, other_key, other_account)
    {
        let base = safety_number(&alice, &bob);
        assert_ne!(safety_number(&alice, &other_key), base);
        assert_ne!(safety_number(&alice, &other_account), base);
    }
}

#[test]
fn invalid_safety_parties_and_qr_payloads_are_rejected() {
    assert_eq!(
        SafetyNumberParty::new(Vec::new(), [0_u8; 32]).err(),
        Some(SgError::MalformedSafetyQr)
    );
    assert_eq!(
        SafetyNumberParty::new(vec![0_u8; 257], [0_u8; 32]).err(),
        Some(SgError::MalformedSafetyQr)
    );
    assert_eq!(
        safety_party_from_qr("not-a-sargoshi-qr").err(),
        Some(SgError::MalformedSafetyQr)
    );
    assert_eq!(
        safety_party_from_qr("sargoshi:verify:v1:00:1111").err(),
        Some(SgError::MalformedSafetyQr)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(32))]

    #[test]
    fn arbitrary_parties_produce_valid_symmetric_numbers_and_qr(
        local_account in proptest::collection::vec(any::<u8>(), 1..=32),
        remote_account in proptest::collection::vec(any::<u8>(), 1..=32),
        local_key in any::<[u8; 32]>(),
        remote_key in any::<[u8; 32]>(),
    ) {
        let local = SafetyNumberParty::new(local_account, local_key);
        let remote = SafetyNumberParty::new(remote_account, remote_key);
        prop_assert!(local.is_ok() && remote.is_ok());
        if let (Ok(local), Ok(remote)) = (local, remote) {
            let number = safety_number(&local, &remote);
            prop_assert_eq!(&number, &safety_number(&remote, &local));
            let groups: Vec<&str> = number.split(' ').collect();
            prop_assert_eq!(groups.len(), 12);
            prop_assert!(groups.iter().all(|g| g.len() == 5 && g.chars().all(|c| c.is_ascii_digit())));
            let qr = safety_qr_payload(&local);
            prop_assert!(qr.is_ok());
            if let Ok(qr) = qr {
                prop_assert_eq!(safety_party_from_qr(&qr), Ok(local));
            }
        }
    }
}
