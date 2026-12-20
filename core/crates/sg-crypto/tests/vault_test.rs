//! @summary Vault Argon2id blob, unlock key and subkey fixed-vector tests (SG:ENG-14).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_crypto::argon2id::{ARGON2_OWASP_MIN_M_COST_KIB, Argon2idParams};
use sg_crypto::secret::SecretKey;
use sg_crypto::vault::{
    VAULT_DB_INFO, VAULT_INDEX_INFO, VAULT_UNLOCK_INFO, VAULT_WRAP_INFO, VaultSubkey,
    derive_vault_subkey, generate_vault_kdf_blob, vault_pin_key, vault_unlock_key,
    vault_unlock_key_from_pin,
};
use sg_proto::SgError;
use sg_proto::vault::{VAULT_KDF_BLOB_LEN, VaultKdfBlob};

const FIXED_PIN_KEY: &str = "77c64dc8bbafde0e956c4b49a275f8e8c373c99188fb18a377cff343cf45c47b";
const FIXED_UNLOCK_KEY: &str = "6da0fc480029d215df3d256e877c8fa33b9d70f6c4ae234e023a90c36518db0b";
const FIXED_DB_KEY: &str = "943a415bb063ff308f4f7d741c8622a0d9b2906e5ac32ae6003a719e78c7bdad";
const FIXED_WRAP_KEY: &str = "973a0f7ae3ad24ba5286f77a94e8baf5b83a54f7bf30543193c4c70b5b556190";
const FIXED_INDEX_KEY: &str = "bae18b2899a75c96d5b63ae883f8e8ac756f72da8a5f9842bb306a65aac3c1b3";
const FIXED_HW_KEY: [u8; 32] = [0x33_u8; 32];
const FIXED_PIN: &[u8] = b"123456";

fn fixed_blob() -> VaultKdfBlob {
    VaultKdfBlob::new([0x10_u8; 16], 19 * 1024, 2, 1, 32)
}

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
fn vault_pin_and_unlock_keys_match_fixed_vectors() {
    let blob = fixed_blob();
    let pin_key = vault_pin_key(FIXED_PIN, &blob);
    assert!(pin_key.is_ok());
    if let Ok(pin_key) = pin_key {
        assert_eq!(pin_key.expose_secret(), &decode_hex::<32>(FIXED_PIN_KEY));
        let unlock = vault_unlock_key(&pin_key, &FIXED_HW_KEY, &blob);
        assert!(unlock.is_ok());
        if let Ok(unlock) = unlock {
            assert_eq!(unlock.expose_secret(), &decode_hex::<32>(FIXED_UNLOCK_KEY));
        }
    }
    let combined = vault_unlock_key_from_pin(FIXED_PIN, &FIXED_HW_KEY, &blob);
    assert!(combined.is_ok());
    if let Ok(combined) = combined {
        assert_eq!(
            combined.expose_secret(),
            &decode_hex::<32>(FIXED_UNLOCK_KEY)
        );
    }
    assert_eq!(VAULT_UNLOCK_INFO, b"Sargoshi/Vault/unlock/v1");
}

#[test]
fn vault_subkeys_match_fixed_vectors_and_are_domain_separated() {
    let vmk = SecretKey::from_bytes([0x55_u8; 32]);
    for (purpose, label, expected) in [
        (VaultSubkey::Database, VAULT_DB_INFO, FIXED_DB_KEY),
        (VaultSubkey::Wrap, VAULT_WRAP_INFO, FIXED_WRAP_KEY),
        (VaultSubkey::Index, VAULT_INDEX_INFO, FIXED_INDEX_KEY),
    ] {
        assert_eq!(purpose.info(), label);
        let derived = derive_vault_subkey(&vmk, purpose);
        assert!(derived.is_ok());
        if let Ok(derived) = derived {
            assert_eq!(derived.expose_secret(), &decode_hex::<32>(expected));
        }
    }
    assert_ne!(VAULT_DB_INFO, VAULT_WRAP_INFO);
    assert_ne!(VAULT_WRAP_INFO, VAULT_INDEX_INFO);
    assert_eq!(VAULT_DB_INFO, b"Sargoshi/Vault/db/v1");
}

#[test]
fn changing_pin_or_hardware_key_changes_the_unlock_key() {
    let blob = fixed_blob();
    let base = vault_unlock_key_from_pin(FIXED_PIN, &FIXED_HW_KEY, &blob);
    let wrong_pin = vault_unlock_key_from_pin(b"654321", &FIXED_HW_KEY, &blob);
    let other_hw = vault_unlock_key_from_pin(FIXED_PIN, &[0x44_u8; 32], &blob);
    assert!(base.is_ok() && wrong_pin.is_ok() && other_hw.is_ok());
    if let (Ok(base), Ok(wrong_pin), Ok(other_hw)) = (base, wrong_pin, other_hw) {
        assert_ne!(base.expose_secret(), wrong_pin.expose_secret());
        assert_ne!(base.expose_secret(), other_hw.expose_secret());
    }
    let pin_key = vault_pin_key(FIXED_PIN, &blob);
    assert!(pin_key.is_ok());
    if let Ok(pin_key) = pin_key {
        assert_eq!(
            vault_unlock_key(&pin_key, &[], &blob).err(),
            Some(SgError::InvalidKeyLength)
        );
    }
}

#[test]
fn generated_blob_has_a_random_salt_and_safe_parameters() {
    let generated = generate_vault_kdf_blob(Argon2idParams::default());
    assert!(generated.is_ok());
    if let Ok(blob) = generated {
        let encoded = blob.encode();
        assert_eq!(encoded.len(), VAULT_KDF_BLOB_LEN);
        assert_eq!(VaultKdfBlob::decode(&encoded), Ok(blob));
        assert_eq!(blob.m_cost_kib(), ARGON2_OWASP_MIN_M_COST_KIB);
        assert_eq!(blob.t_cost(), 2);
        assert_eq!(blob.p_cost(), 1);
        assert_eq!(blob.output_len(), 32);
        assert!(blob.salt().iter().any(|byte| *byte != 0));
        let second = generate_vault_kdf_blob(Argon2idParams::default());
        assert!(second.is_ok());
        if let Ok(second) = second {
            assert_ne!(blob.salt(), second.salt());
        }
    }
    let weak = Argon2idParams::new(1024, 2, 1, 32);
    let weak_result = generate_vault_kdf_blob(weak);
    assert_eq!(weak_result.err(), Some(SgError::InvalidParameters));
    let short_output = Argon2idParams::new(19 * 1024, 2, 1, 16);
    let short_result = generate_vault_kdf_blob(short_output);
    assert_eq!(short_result.err(), Some(SgError::InvalidOutputLength));
    let short_blob = VaultKdfBlob::new([0u8; 16], 19 * 1024, 2, 1, 16);
    assert_eq!(
        vault_pin_key(FIXED_PIN, &short_blob).err(),
        Some(SgError::InvalidOutputLength)
    );
    assert_eq!(
        vault_pin_key(FIXED_PIN, &VaultKdfBlob::new([0u8; 16], 1024, 2, 1, 32)).err(),
        Some(SgError::InvalidParameters)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn arbitrary_blob_bytes_decode_only_when_canonical(
        bytes in proptest::collection::vec(any::<u8>(), 0..=64),
    ) {
        match VaultKdfBlob::decode(&bytes) {
            Ok(blob) => prop_assert_eq!(blob.encode(), bytes),
            Err(error) => prop_assert_eq!(error, SgError::MalformedVaultBlob),
        }
    }
}
