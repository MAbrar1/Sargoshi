//! @summary Recovery phrase checksum, fixed-vector and backup key derivation tests (SG:ENG-14).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::recovery::backup_wordlist;
use sg_crypto::recovery::{
    BACKUP_KEY_INFO, backup_entropy_from_phrase, backup_key_from_entropy, backup_key_from_phrase,
    backup_phrase_from_entropy, backup_phrase_generate,
};
use sg_proto::SgError;

const ZERO_PHRASE: &str = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art";
const ZERO_BACKUP_KEY: &str = "cc1b09826d60167a9ceaaca159033870feb07dde827c3fedd66285de3a6a29c3";

fn decode_hex<const N: usize>(hex: &str) -> [u8; N] {
    let mut out = [0_u8; N];
    let bytes = hex.as_bytes();
    for index in 0..N {
        let high = bytes.get(index * 2).copied().unwrap_or(b'0');
        let low = bytes.get(index * 2 + 1).copied().unwrap_or(b'0');
        let nibble = |byte: u8| match byte {
            b'0'..=b'9' => byte - b'0',
            b'a'..=b'f' => byte - b'a' + 10,
            _ => 0,
        };
        if let Some(slot) = out.get_mut(index) {
            *slot = (nibble(high) << 4) | nibble(low);
        }
    }
    out
}

#[test]
fn zero_entropy_matches_the_bip39_vector_and_backup_key() {
    let entropy = [0_u8; 32];
    let phrase = backup_phrase_from_entropy(&entropy);
    assert!(phrase.is_ok());
    if let Ok(phrase) = phrase {
        assert_eq!(phrase.as_str(), ZERO_PHRASE);
        assert_eq!(phrase.split_whitespace().count(), 24);
        let parsed = backup_entropy_from_phrase(phrase.as_str());
        assert!(parsed.is_ok());
        if let Ok(parsed) = parsed {
            assert_eq!(parsed.as_ref(), &entropy);
        }
        let key = backup_key_from_phrase(phrase.as_str());
        assert!(key.is_ok());
        if let Ok(key) = key {
            assert_eq!(key.expose_secret(), &decode_hex::<32>(ZERO_BACKUP_KEY));
        }
    }
    let direct = backup_key_from_entropy(&entropy);
    assert!(direct.is_ok());
    if let Ok(direct) = direct {
        assert_eq!(direct.expose_secret(), &decode_hex::<32>(ZERO_BACKUP_KEY));
    }
    assert_eq!(BACKUP_KEY_INFO, b"Sargoshi/Backup/v1");
}

#[test]
fn wordlist_has_2048_sorted_english_words() {
    let list = backup_wordlist();
    assert_eq!(list.len(), 2048);
    assert_eq!(list[0], "abandon");
    assert_eq!(list[2047], "zoo");
    assert!(list.windows(2).all(|pair| pair[0] < pair[1]));
}

#[test]
fn generated_phrase_is_valid_and_round_trips_entropy() {
    let phrase = backup_phrase_generate();
    assert!(phrase.is_ok());
    if let Ok(phrase) = phrase {
        assert_eq!(phrase.split_whitespace().count(), 24);
        let entropy = backup_entropy_from_phrase(phrase.as_str());
        assert!(entropy.is_ok());
        let key = backup_key_from_phrase(phrase.as_str());
        assert!(key.is_ok());
        if let (Ok(entropy), Ok(key)) = (entropy, key) {
            let again = backup_phrase_from_entropy(&entropy);
            assert!(again.is_ok());
            if let Ok(again) = again {
                assert_eq!(again.as_str(), phrase.as_str());
            }
            let direct = backup_key_from_entropy(&entropy);
            assert!(direct.is_ok());
            if let Ok(direct) = direct {
                assert_eq!(key.expose_secret(), direct.expose_secret());
            }
        }
    }
}

#[test]
fn malformed_phrases_and_checksum_errors_are_rejected() {
    let bad_checksum = ZERO_PHRASE.replace(" art", " abandon");
    let unknown_word = ZERO_PHRASE.replace("art", "notaword");
    let too_short = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about";
    let uppercase = ZERO_PHRASE.to_uppercase();
    let empty = "";
    for bad in [
        bad_checksum.as_str(),
        unknown_word.as_str(),
        too_short,
        uppercase.as_str(),
        empty,
        "not a valid phrase at all",
    ] {
        assert_eq!(
            backup_entropy_from_phrase(bad).err(),
            Some(SgError::MalformedRecoveryPhrase)
        );
        assert_eq!(
            backup_key_from_phrase(bad).err(),
            Some(SgError::MalformedRecoveryPhrase)
        );
    }
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(32))]

    #[test]
    fn arbitrary_entropy_round_trips_through_phrase(entropy in any::<[u8; 32]>()) {
        let phrase = backup_phrase_from_entropy(&entropy);
        prop_assert!(phrase.is_ok());
        if let Ok(phrase) = phrase {
            prop_assert_eq!(phrase.split_whitespace().count(), 24);
            prop_assert_eq!(backup_entropy_from_phrase(phrase.as_str()).map(|e| *e), Ok(entropy));
            let from_phrase = backup_key_from_phrase(phrase.as_str());
            let from_entropy = backup_key_from_entropy(&entropy);
            prop_assert!(from_phrase.is_ok() && from_entropy.is_ok());
            if let (Ok(from_phrase), Ok(from_entropy)) = (from_phrase, from_entropy) {
                prop_assert_eq!(from_phrase.expose_secret(), from_entropy.expose_secret());
            }
        }
    }

    #[test]
    fn arbitrary_phrases_never_panic(text in any::<String>()) {
        match backup_key_from_phrase(&text) {
            Ok(key) => prop_assert_eq!(key.expose_secret().len(), 32),
            Err(error) => prop_assert_eq!(error, SgError::MalformedRecoveryPhrase),
        }
    }
}
