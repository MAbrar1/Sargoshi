//! @summary Stable engine helper test vectors: safety number, QR payload, recovery phrase, backup key and Vault derivation (SG:ENG-14).
#![forbid(unsafe_code)]

use sg_crypto::argon2id::Argon2idParams;
use sg_crypto::recovery::{
    backup_entropy_from_phrase, backup_key_from_entropy, backup_key_from_phrase,
    backup_phrase_from_entropy,
};
use sg_crypto::safety::{SafetyNumberParty, safety_number, safety_qr_payload};
use sg_crypto::secret::SecretKey;
use sg_crypto::vault::{
    VaultSubkey, derive_vault_subkey, generate_vault_kdf_blob, vault_pin_key, vault_unlock_key,
};
use sg_proto::SgError;
use sg_proto::vault::{VAULT_KDF_BLOB_LEN, VaultKdfBlob};
use sg_testvec::vectors_match;

const SAFETY_NUMBER_VECTOR: &str =
    "44224 30553 54871 18996 53828 99204 73926 98412 66331 91150 26015 00492";
const SAFETY_QR_VECTOR: &str = "sargoshi:verify:v1:6163636f756e742d616c696365:1111111111111111111111111111111111111111111111111111111111111111";
const ZERO_PHRASE: &str = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art";
const BACKUP_KEY_VECTOR: &str = "cc1b09826d60167a9ceaaca159033870feb07dde827c3fedd66285de3a6a29c3";
const VAULT_BLOB_VECTOR: &str =
    "5347564b011010101010101010101010101010101000004c00000000020000000100000020";
const VAULT_PIN_KEY_VECTOR: &str =
    "77c64dc8bbafde0e956c4b49a275f8e8c373c99188fb18a377cff343cf45c47b";
const VAULT_UNLOCK_KEY_VECTOR: &str =
    "6da0fc480029d215df3d256e877c8fa33b9d70f6c4ae234e023a90c36518db0b";
const VAULT_DB_KEY_VECTOR: &str =
    "943a415bb063ff308f4f7d741c8622a0d9b2906e5ac32ae6003a719e78c7bdad";
const VAULT_WRAP_KEY_VECTOR: &str =
    "973a0f7ae3ad24ba5286f77a94e8baf5b83a54f7bf30543193c4c70b5b556190";
const VAULT_INDEX_KEY_VECTOR: &str =
    "bae18b2899a75c96d5b63ae883f8e8ac756f72da8a5f9842bb306a65aac3c1b3";

fn decode_hex<const N: usize>(hex: &str) -> [u8; N] {
    let mut out = [0_u8; N];
    let bytes = hex.as_bytes();
    let nibble = |byte: u8| match byte {
        b'0'..=b'9' => byte - b'0',
        b'a'..=b'f' => byte - b'a' + 10,
        _ => 0,
    };
    for index in 0..N {
        if let Some(slot) = out.get_mut(index) {
            let high = bytes.get(index * 2).copied().unwrap_or(b'0');
            let low = bytes.get(index * 2 + 1).copied().unwrap_or(b'0');
            *slot = (nibble(high) << 4) | nibble(low);
        }
    }
    out
}

#[test]
fn safety_number_and_qr_vectors_are_stable() {
    let alice = SafetyNumberParty::new(b"account-alice".to_vec(), [0x11_u8; 32]);
    let bob = SafetyNumberParty::new(b"account-bob".to_vec(), [0x22_u8; 32]);
    assert!(alice.is_ok() && bob.is_ok());
    if let (Ok(alice), Ok(bob)) = (alice, bob) {
        let number = safety_number(&alice, &bob);
        assert!(vectors_match(
            SAFETY_NUMBER_VECTOR.as_bytes(),
            number.as_bytes()
        ));
        let qr = safety_qr_payload(&alice);
        assert!(qr.is_ok());
        if let Ok(qr) = qr {
            assert!(vectors_match(SAFETY_QR_VECTOR.as_bytes(), qr.as_bytes()));
        }
    }
}

#[test]
fn recovery_phrase_and_backup_key_vectors_are_stable() {
    let entropy = [0_u8; 32];
    let phrase = backup_phrase_from_entropy(&entropy);
    assert!(phrase.is_ok());
    if let Ok(phrase) = phrase {
        assert!(vectors_match(ZERO_PHRASE.as_bytes(), phrase.as_bytes()));
        let parsed = backup_entropy_from_phrase(phrase.as_str());
        assert!(parsed.is_ok());
        if let Ok(parsed) = parsed {
            assert!(vectors_match(&entropy, parsed.as_ref()));
        }
        let key = backup_key_from_phrase(phrase.as_str());
        assert!(key.is_ok());
        if let Ok(key) = key {
            let expected = decode_hex::<32>(BACKUP_KEY_VECTOR);
            assert!(vectors_match(&expected, key.expose_secret()));
        }
    }
    let direct = backup_key_from_entropy(&entropy);
    assert!(direct.is_ok());
    if let Ok(direct) = direct {
        let expected = decode_hex::<32>(BACKUP_KEY_VECTOR);
        assert!(vectors_match(&expected, direct.expose_secret()));
    }
    let bad = ZERO_PHRASE.replace(" art", " abandon");
    assert_eq!(
        backup_key_from_phrase(&bad).err(),
        Some(SgError::MalformedRecoveryPhrase)
    );
}

#[test]
fn vault_derivation_vectors_are_stable() {
    let expected_blob = decode_hex::<{ VAULT_KDF_BLOB_LEN }>(VAULT_BLOB_VECTOR);
    let blob = VaultKdfBlob::decode(&expected_blob);
    assert!(blob.is_ok());
    if let Ok(blob) = blob {
        assert!(vectors_match(&expected_blob, &blob.encode()));
        let pin_key = vault_pin_key(b"123456", &blob);
        assert!(pin_key.is_ok());
        if let Ok(pin_key) = pin_key {
            let expected = decode_hex::<32>(VAULT_PIN_KEY_VECTOR);
            assert!(vectors_match(&expected, pin_key.expose_secret()));
            let hw = [0x33_u8; 32];
            let unlock = vault_unlock_key(&pin_key, &hw, &blob);
            assert!(unlock.is_ok());
            if let Ok(unlock) = unlock {
                let expected = decode_hex::<32>(VAULT_UNLOCK_KEY_VECTOR);
                assert!(vectors_match(&expected, unlock.expose_secret()));
            }
        }
    }
    let vmk = SecretKey::from_bytes([0x55_u8; 32]);
    for (purpose, expected_hex) in [
        (VaultSubkey::Database, VAULT_DB_KEY_VECTOR),
        (VaultSubkey::Wrap, VAULT_WRAP_KEY_VECTOR),
        (VaultSubkey::Index, VAULT_INDEX_KEY_VECTOR),
    ] {
        let derived = derive_vault_subkey(&vmk, purpose);
        assert!(derived.is_ok());
        if let Ok(derived) = derived {
            let expected = decode_hex::<32>(expected_hex);
            assert!(vectors_match(&expected, derived.expose_secret()));
        }
    }
    let generated = generate_vault_kdf_blob(Argon2idParams::default());
    assert!(generated.is_ok());
}
