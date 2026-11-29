//! Behavioural tests of the B5 helpers: padding, safety numbers, recovery phrases, Argon2id
//! parameters and the key hierarchy. Known-answer and specification conformance tests live in
//! the sg-testvectors crate.
#![allow(
    clippy::expect_used,
    clippy::indexing_slicing,
    reason = "test helpers: a failed expectation or index is the intended test failure"
)]

use proptest::prelude::*;
use sg_common::constants::{
    ARGON2_MAX_ITERATIONS, ARGON2_MAX_MEMORY_KIB, ARGON2_MAX_PARALLELISM, ARGON2_MIN_ITERATIONS,
    ARGON2_MIN_MEMORY_KIB, KDF_BLOB_LEN, MAX_ACCOUNT_ID_BYTES, MAX_PADDED_PLAINTEXT_BYTES,
    PADDING_BLOCK_BYTES, SAFETY_NUMBER_QR_LEN,
};
use sg_crypto::CryptoError;
use sg_crypto::SecretBytes;
use sg_crypto::argon::{
    Argon2Params, KdfBlob, SecretKind, check_passphrase_strength, check_secret_strength,
    derive_pin_key,
};
use sg_crypto::derive::{
    derive_backup_master_key, derive_vault_recovery_key, derive_vault_subkeys,
    derive_vault_unlock_key,
};
use sg_crypto::padding::{pad, padded_len, unpad};
use sg_crypto::recovery::RecoveryEntropy;
use sg_crypto::safety_number::{SafetyIdentity, SafetyNumber};

// ---------------------------------------------------------------- padding

#[test]
fn padding_lengths_follow_the_rule_at_every_boundary() {
    // The 4-byte length suffix counts toward the block: 156 bytes fit one block, 157 need two.
    for (plaintext, total) in [
        (0, 160),
        (1, 160),
        (155, 160),
        (156, 160),
        (157, 320),
        (316, 320),
        (317, 480),
    ] {
        assert_eq!(padded_len(plaintext), Some(total), "plaintext {plaintext}");
        assert_eq!(pad(&vec![7u8; plaintext]).expect("pad").len(), total);
    }
    assert_eq!(padded_len(usize::MAX), None);
}

proptest! {
    #[test]
    fn padding_round_trips_and_is_always_block_aligned(data in proptest::collection::vec(any::<u8>(), 0..2_000)) {
        let padded = pad(&data).unwrap();
        prop_assert_eq!(padded.len() % PADDING_BLOCK_BYTES, 0);
        prop_assert!(padded.len() >= data.len() + 4);
        prop_assert!(padded.len() < data.len() + 4 + PADDING_BLOCK_BYTES);
        prop_assert_eq!(unpad(&padded).unwrap(), data.as_slice());
    }

    #[test]
    fn unpad_never_panics_and_only_accepts_what_pad_produces(junk in proptest::collection::vec(any::<u8>(), 0..700)) {
        if let Ok(plaintext) = unpad(&junk) {
            let repadded = pad(plaintext).unwrap();
            prop_assert_eq!(repadded.as_slice(), junk.as_slice());
        }
    }
}

#[test]
fn unpad_rejects_every_non_canonical_form() {
    let padded = pad(b"hello").expect("pad").to_vec();
    assert_eq!(unpad(&padded), Ok(b"hello".as_slice()));
    // Not a multiple of the block size, empty, or one byte short.
    assert_eq!(unpad(&[]), Err(CryptoError::InvalidPadding));
    assert_eq!(
        unpad(&padded[..padded.len() - 1]),
        Err(CryptoError::InvalidPadding)
    );
    // A non-zero padding byte.
    let mut dirty = padded.clone();
    dirty[100] = 1;
    assert_eq!(unpad(&dirty), Err(CryptoError::InvalidPadding));
    // A length that claims more than the body holds.
    let mut too_long = padded.clone();
    let n = too_long.len();
    too_long[n - 4..].copy_from_slice(&u32::MAX.to_be_bytes());
    assert_eq!(unpad(&too_long), Err(CryptoError::InvalidPadding));
    // Padding longer than necessary (an extra whole block) is rejected, so each plaintext has
    // exactly one padded form.
    let mut extra_block = padded[..padded.len() - 4].to_vec();
    extra_block.resize(padded.len() + PADDING_BLOCK_BYTES - 4, 0);
    extra_block.extend_from_slice(&5u32.to_be_bytes());
    assert_eq!(unpad(&extra_block), Err(CryptoError::InvalidPadding));
}

#[test]
fn padding_limits_the_plaintext_size() {
    assert!(pad(&vec![0u8; MAX_PADDED_PLAINTEXT_BYTES]).is_ok());
    assert_eq!(
        pad(&vec![0u8; MAX_PADDED_PLAINTEXT_BYTES + 1]).err(),
        Some(CryptoError::InvalidLength)
    );
}

#[test]
fn padding_hides_the_length_of_short_messages() {
    let sizes: std::collections::HashSet<usize> = (1..=100)
        .map(|n| pad(&vec![0u8; n]).expect("pad").len())
        .collect();
    assert_eq!(
        sizes.len(),
        1,
        "every message up to 156 bytes has the same padded size"
    );
}

// ---------------------------------------------------------------- safety number

fn id<'a>(key: &'a [u8; 32], account: &'a [u8]) -> SafetyIdentity<'a> {
    SafetyIdentity {
        identity_public: key,
        account_id: account,
    }
}

#[test]
fn a_safety_number_is_sixty_digits_in_twelve_groups_of_five() {
    let (ka, kb) = ([1u8; 32], [2u8; 32]);
    let n = SafetyNumber::compute(&id(&ka, b"alice"), &id(&kb, b"bob")).expect("compute");
    let digits = n.digits();
    assert_eq!(digits.len(), 60);
    assert!(digits.bytes().all(|b| b.is_ascii_digit()));
    assert_eq!(n.groups().len(), 12);
    assert!(n.groups().iter().all(|g| g.len() == 5));
    let shown = n.display();
    assert_eq!(shown.len(), 12 * 5 + 11);
    assert_eq!(shown.replace(' ', ""), digits);
}

#[test]
fn both_people_see_the_same_number_whoever_is_local() {
    let (ka, kb) = ([3u8; 32], [4u8; 32]);
    let ab = SafetyNumber::compute(&id(&ka, b"alice"), &id(&kb, b"bob")).expect("compute");
    let ba = SafetyNumber::compute(&id(&kb, b"bob"), &id(&ka, b"alice")).expect("compute");
    assert_eq!(ab, ba);
    assert_eq!(ab.digits(), ba.digits());
}

#[test]
fn the_number_changes_when_any_input_changes() {
    let (ka, kb) = ([5u8; 32], [6u8; 32]);
    let base = SafetyNumber::compute(&id(&ka, b"alice"), &id(&kb, b"bob")).expect("compute");
    let mut other_key = kb;
    other_key[31] ^= 1;
    for variant in [
        SafetyNumber::compute(&id(&ka, b"alice"), &id(&other_key, b"bob")),
        SafetyNumber::compute(&id(&ka, b"alice"), &id(&kb, b"bob2")),
        SafetyNumber::compute(&id(&ka, b"alicf"), &id(&kb, b"bob")),
        SafetyNumber::compute(&id(&kb, b"alice"), &id(&ka, b"bob")), // keys swapped between accounts
    ] {
        assert_ne!(variant.expect("compute").digits(), base.digits());
    }
}

#[test]
fn the_account_identifier_is_length_prefixed_so_boundaries_cannot_shift() {
    // "ab" || "c" and "a" || "bc" must not collide even though the concatenated bytes are equal.
    let k = [9u8; 32];
    let other = [8u8; 32];
    let one = SafetyNumber::compute(&id(&k, b"ab"), &id(&other, b"c")).expect("compute");
    let two = SafetyNumber::compute(&id(&k, b"a"), &id(&other, b"bc")).expect("compute");
    assert_ne!(one, two);
}

#[test]
fn qr_payloads_match_exactly_the_same_number() {
    let (ka, kb) = ([7u8; 32], [8u8; 32]);
    let n = SafetyNumber::compute(&id(&ka, b"alice"), &id(&kb, b"bob")).expect("compute");
    let payload = n.qr_payload();
    assert_eq!(payload.len(), SAFETY_NUMBER_QR_LEN);
    assert_eq!(payload[0], 1);
    assert!(n.matches_qr_payload(&payload));
    let theirs = SafetyNumber::compute(&id(&kb, b"bob"), &id(&ka, b"alice")).expect("compute");
    assert!(
        theirs.matches_qr_payload(&payload),
        "the other person's number matches the scanned code"
    );
    for i in 0..payload.len() {
        let mut bad = payload;
        bad[i] ^= 1;
        assert!(!n.matches_qr_payload(&bad), "byte {i}");
    }
    assert!(!n.matches_qr_payload(&payload[..60]));
    assert!(!n.matches_qr_payload(&[]));
}

#[test]
fn an_oversized_account_identifier_is_refused() {
    let k = [1u8; 32];
    let long = vec![b'x'; MAX_ACCOUNT_ID_BYTES + 1];
    assert_eq!(
        SafetyNumber::compute(&id(&k, &long), &id(&k, b"b")).err(),
        Some(CryptoError::InvalidLength)
    );
    assert!(SafetyNumber::compute(&id(&k, &long[..MAX_ACCOUNT_ID_BYTES]), &id(&k, b"b")).is_ok());
}

// ---------------------------------------------------------------- recovery phrase

#[test]
fn a_generated_phrase_has_24_words_and_round_trips() {
    let entropy = RecoveryEntropy::generate().expect("rng");
    let phrase = entropy.to_phrase().expect("phrase");
    assert_eq!(phrase.split(' ').count(), 24);
    assert!(phrase.bytes().all(|b| b.is_ascii_lowercase() || b == b' '));
    assert_eq!(
        RecoveryEntropy::from_phrase(&phrase).expect("parse"),
        entropy
    );
    assert_ne!(RecoveryEntropy::generate().expect("rng"), entropy);
}

#[test]
fn typing_tolerance_covers_case_and_whitespace() {
    let entropy = RecoveryEntropy::generate().expect("rng");
    let phrase = entropy.to_phrase().expect("phrase").to_string();
    let shouted = phrase.to_uppercase();
    let spaced = phrase.replace(' ', "  \t ");
    let lines = format!("\n  {}\r\n", phrase.replace(' ', "\n"));
    for variant in [&shouted, &spaced, &lines] {
        assert_eq!(
            RecoveryEntropy::from_phrase(variant).expect("parse"),
            entropy
        );
    }
}

#[test]
fn bad_phrases_are_rejected() {
    let phrase = RecoveryEntropy::generate()
        .expect("rng")
        .to_phrase()
        .expect("phrase")
        .to_string();
    let words: Vec<&str> = phrase.split(' ').collect();
    let bad = [
        words[..23].join(" "),       // too few
        format!("{phrase} abandon"), // too many
        words
            .iter()
            .map(|_| "abandon")
            .collect::<Vec<_>>()
            .join(" "), // valid words, bad checksum
        phrase.replacen(words[0], "notaword", 1), // not in the list
        String::new(),
        "é ".repeat(24),
    ];
    for b in &bad {
        assert_eq!(
            RecoveryEntropy::from_phrase(b).err(),
            Some(CryptoError::InvalidRecoveryPhrase),
            "{b}"
        );
    }
    // Swapping two different words almost always breaks the checksum; find one that does.
    let mut swapped = words.clone();
    swapped.swap(0, 23);
    if swapped != words {
        let joined = swapped.join(" ");
        if let Ok(parsed) = RecoveryEntropy::from_phrase(&joined) {
            assert_ne!(
                parsed.expose().as_slice(),
                RecoveryEntropy::from_phrase(&phrase)
                    .expect("parse")
                    .expose()
                    .as_slice()
            );
        }
    }
}

#[test]
fn recovery_entropy_never_prints() {
    let entropy = RecoveryEntropy::from_bytes([0x41; 32]);
    assert_eq!(format!("{entropy:?}"), "RecoveryEntropy(redacted)");
}

// ---------------------------------------------------------------- Argon2id parameters and policy

#[test]
fn parameters_are_bounded_on_both_sides() {
    assert!(Argon2Params::new(ARGON2_MIN_MEMORY_KIB, ARGON2_MIN_ITERATIONS, 1).is_ok());
    assert!(
        Argon2Params::new(
            ARGON2_MAX_MEMORY_KIB,
            ARGON2_MAX_ITERATIONS,
            ARGON2_MAX_PARALLELISM
        )
        .is_ok()
    );
    for (m, t, p) in [
        (ARGON2_MIN_MEMORY_KIB - 1, 2, 1), // below the OWASP memory minimum
        (ARGON2_MIN_MEMORY_KIB, 1, 1),     // below the OWASP iteration minimum
        (ARGON2_MIN_MEMORY_KIB, 2, 0),     // no lanes
        (7 * 1024, 5, 1),                  // an equivalent OWASP trade-off is still refused
        (ARGON2_MAX_MEMORY_KIB + 1, 2, 1), // above the ceiling
        (ARGON2_MIN_MEMORY_KIB, ARGON2_MAX_ITERATIONS + 1, 1),
        (ARGON2_MIN_MEMORY_KIB, 2, ARGON2_MAX_PARALLELISM + 1),
        (u32::MAX, u32::MAX, u32::MAX),
    ] {
        assert_eq!(
            Argon2Params::new(m, t, p),
            Err(CryptoError::InvalidKdfParameters),
            "{m} {t} {p}"
        );
    }
    assert_eq!(Argon2Params::OWASP_MINIMUM.memory_kib(), 19_456);
}

#[test]
fn the_kdf_blob_round_trips_and_parses_strictly() {
    let blob =
        KdfBlob::generate(Argon2Params::new(32 * 1024, 3, 2).expect("params")).expect("blob");
    let bytes = blob.to_bytes();
    assert_eq!(bytes.len(), KDF_BLOB_LEN);
    assert_eq!(KdfBlob::from_bytes(&bytes), Ok(blob));
    for cut in 0..bytes.len() {
        assert!(KdfBlob::from_bytes(&bytes[..cut]).is_err(), "cut {cut}");
    }
    let mut longer = bytes.to_vec();
    longer.push(0);
    assert!(KdfBlob::from_bytes(&longer).is_err());
    let mut wrong_version = bytes;
    wrong_version[0] = 9;
    assert_eq!(
        KdfBlob::from_bytes(&wrong_version),
        Err(CryptoError::UnsupportedVersion)
    );
    // A corrupted blob can never demand more than the ceiling or less than the floor.
    let mut huge = bytes;
    huge[1..5].copy_from_slice(&u32::MAX.to_be_bytes());
    assert_eq!(
        KdfBlob::from_bytes(&huge),
        Err(CryptoError::InvalidKdfParameters)
    );
    let mut weak = bytes;
    weak[5..9].copy_from_slice(&1u32.to_be_bytes());
    assert_eq!(
        KdfBlob::from_bytes(&weak),
        Err(CryptoError::InvalidKdfParameters)
    );
}

#[test]
fn salts_are_random() {
    let p = Argon2Params::OWASP_MINIMUM;
    assert_ne!(
        KdfBlob::generate(p).expect("blob").salt(),
        KdfBlob::generate(p).expect("blob").salt()
    );
}

#[test]
fn the_secret_policy_matches_the_specification() {
    assert_eq!(check_secret_strength("12345"), Err(CryptoError::WeakSecret));
    assert_eq!(check_secret_strength("123456"), Ok(SecretKind::Pin));
    assert_eq!(check_secret_strength(""), Err(CryptoError::WeakSecret));
    assert_eq!(
        check_secret_strength("abc1234"),
        Err(CryptoError::WeakSecret)
    ); // 7 characters
    assert_eq!(
        check_secret_strength("abc12345"),
        Ok(SecretKind::Passphrase)
    );
    assert_eq!(
        check_secret_strength("éééééééé"),
        Ok(SecretKind::Passphrase)
    ); // 8 characters, 16 bytes
    assert_eq!(
        check_secret_strength("ééééééé"),
        Err(CryptoError::WeakSecret)
    ); // 7 characters, 14 bytes
    assert_eq!(check_passphrase_strength("12345678"), Ok(()));
    assert_eq!(
        check_passphrase_strength("1234567"),
        Err(CryptoError::WeakSecret)
    );
}

fn quick_blob() -> KdfBlob {
    KdfBlob::new(Argon2Params::OWASP_MINIMUM, [7u8; 16])
}

#[test]
fn pin_keys_are_deterministic_and_depend_on_every_input() {
    let kdf = quick_blob();
    let key = derive_pin_key("246810", &kdf).expect("derive");
    assert_eq!(derive_pin_key("246810", &kdf).expect("derive"), key);
    assert_ne!(derive_pin_key("246811", &kdf).expect("derive"), key);
    assert_ne!(
        derive_pin_key(
            "246810",
            &KdfBlob::new(Argon2Params::OWASP_MINIMUM, [8u8; 16])
        )
        .expect("derive"),
        key
    );
    let heavier = KdfBlob::new(
        Argon2Params::new(ARGON2_MIN_MEMORY_KIB, 3, 1).expect("params"),
        [7u8; 16],
    );
    assert_ne!(derive_pin_key("246810", &heavier).expect("derive"), key);
}

#[test]
fn weak_secrets_never_reach_the_kdf() {
    assert_eq!(
        derive_pin_key("1234", &quick_blob()).err(),
        Some(CryptoError::WeakSecret)
    );
}

#[test]
fn composed_and_decomposed_text_derive_the_same_key() {
    // "é" as one code point versus "e" plus a combining accent: the same text on different phones.
    let composed = "caf\u{e9} cr\u{e8}me";
    let decomposed = "cafe\u{301} cre\u{300}me";
    assert_ne!(composed, decomposed);
    assert_eq!(
        derive_pin_key(composed, &quick_blob()).expect("derive"),
        derive_pin_key(decomposed, &quick_blob()).expect("derive")
    );
}

// ---------------------------------------------------------------- key hierarchy

#[test]
fn the_backup_key_needs_the_phrase_and_the_passphrase() {
    let phrase = RecoveryEntropy::from_bytes([3u8; 32]);
    let kdf = quick_blob();
    let plain = derive_backup_master_key(&phrase, None).expect("derive");
    let with =
        derive_backup_master_key(&phrase, Some(("a long passphrase", &kdf))).expect("derive");
    assert_ne!(plain, with, "a passphrase changes the key");
    assert_eq!(
        derive_backup_master_key(&phrase, Some(("a long passphrase", &kdf))).expect("derive"),
        with
    );
    assert_ne!(
        derive_backup_master_key(&phrase, Some(("another passphrase", &kdf))).expect("derive"),
        with
    );
    let other_phrase = RecoveryEntropy::from_bytes([4u8; 32]);
    assert_ne!(
        derive_backup_master_key(&other_phrase, None).expect("derive"),
        plain
    );
    assert_eq!(
        derive_backup_master_key(&phrase, Some(("short", &kdf))).err(),
        Some(CryptoError::WeakSecret)
    );
}

#[test]
fn every_derived_key_has_its_own_domain() {
    let entropy = RecoveryEntropy::from_bytes([5u8; 32]);
    let backup = derive_backup_master_key(&entropy, None).expect("derive");
    let vault_recovery = derive_vault_recovery_key(&entropy).expect("derive");
    assert_ne!(
        backup, vault_recovery,
        "the same phrase never yields the same key for different purposes"
    );

    let vmk = SecretBytes::new([6u8; 32]);
    let sub = derive_vault_subkeys(&vmk).expect("derive");
    assert_ne!(sub.database, sub.file_wrap);
    assert_ne!(sub.database, sub.index);
    assert_ne!(sub.file_wrap, sub.index);
    for k in [&sub.database, &sub.file_wrap, &sub.index] {
        assert_ne!(k, &vmk);
    }
    assert!(!format!("{sub:?}").contains("06"));
}

#[test]
fn the_unlock_key_depends_on_the_pin_key_the_hardware_key_and_the_salt() {
    let (pin, hw) = (SecretBytes::new([1u8; 32]), SecretBytes::new([2u8; 32]));
    let base = derive_vault_unlock_key(&pin, &hw, b"salt").expect("derive");
    assert_eq!(
        derive_vault_unlock_key(&pin, &hw, b"salt").expect("derive"),
        base
    );
    assert_ne!(
        derive_vault_unlock_key(&SecretBytes::new([9u8; 32]), &hw, b"salt").expect("derive"),
        base
    );
    assert_ne!(
        derive_vault_unlock_key(&pin, &SecretBytes::new([9u8; 32]), b"salt").expect("derive"),
        base
    );
    assert_ne!(
        derive_vault_unlock_key(&pin, &hw, b"other").expect("derive"),
        base
    );
    // Swapping the two inputs must not give the same key.
    assert_ne!(
        derive_vault_unlock_key(&hw, &pin, b"salt").expect("derive"),
        base
    );
}
