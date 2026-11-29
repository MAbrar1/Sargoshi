//! Conformance of the key hierarchy to its written definition: every key is rebuilt from the
//! documented formula with HKDF, Argon2id and the literal label strings.
use sg_crypto::SecretBytes;
use sg_crypto::argon::{Argon2Params, KdfBlob, argon2id_unchecked};
use sg_crypto::derive::{
    derive_backup_master_key, derive_vault_recovery_key, derive_vault_subkeys,
    derive_vault_unlock_key,
};
use sg_crypto::kdf::hkdf_sha256_secret;
use sg_crypto::recovery::RecoveryEntropy;

type TestResult = Result<(), String>;

fn hkdf(salt: &[u8], ikm: &[u8], info: &[u8]) -> Result<SecretBytes<32>, String> {
    hkdf_sha256_secret(salt, ikm, info).map_err(|e| e.to_string())
}

#[test]
fn backup_master_key_without_a_passphrase() -> TestResult {
    let entropy = [0x33u8; 32];
    let expected = hkdf(&[], &entropy, b"Sargoshi/Backup/v1")?;
    let actual = derive_backup_master_key(&RecoveryEntropy::from_bytes(entropy), None)
        .map_err(|e| e.to_string())?;
    assert_eq!(actual, expected);
    Ok(())
}

#[test]
fn backup_master_key_with_a_passphrase_mixes_in_argon2id() -> TestResult {
    let entropy = [0x44u8; 32];
    let kdf = KdfBlob::new(Argon2Params::OWASP_MINIMUM, [0x66; 16]);
    let stretched = argon2id_unchecked(b"a long passphrase", kdf.salt(), 19_456, 2, 1)
        .map_err(|e| e.to_string())?;
    let mut ikm = entropy.to_vec();
    ikm.extend_from_slice(stretched.expose());
    let expected = hkdf(&[], &ikm, b"Sargoshi/Backup/v1")?;
    let actual = derive_backup_master_key(
        &RecoveryEntropy::from_bytes(entropy),
        Some(("a long passphrase", &kdf)),
    )
    .map_err(|e| e.to_string())?;
    assert_eq!(actual, expected);
    Ok(())
}

#[test]
fn vault_keys_follow_the_documented_formulas() -> TestResult {
    let entropy = [0x55u8; 32];
    assert_eq!(
        derive_vault_recovery_key(&RecoveryEntropy::from_bytes(entropy))
            .map_err(|e| e.to_string())?,
        hkdf(&[], &entropy, b"Sargoshi/Vault/recovery/v1")?
    );

    let (pin, hw) = ([0x01u8; 32], [0x02u8; 32]);
    let mut ikm = pin.to_vec();
    ikm.extend_from_slice(&hw);
    assert_eq!(
        derive_vault_unlock_key(
            &SecretBytes::new(pin),
            &SecretBytes::new(hw),
            b"unlock salt"
        )
        .map_err(|e| e.to_string())?,
        hkdf(b"unlock salt", &ikm, b"Sargoshi/Vault/unlock/v1")?
    );

    let vmk = [0x07u8; 32];
    let sub = derive_vault_subkeys(&SecretBytes::new(vmk)).map_err(|e| e.to_string())?;
    assert_eq!(sub.database, hkdf(&[], &vmk, b"Sargoshi/Vault/db/v1")?);
    assert_eq!(sub.file_wrap, hkdf(&[], &vmk, b"Sargoshi/Vault/wrap/v1")?);
    assert_eq!(sub.index, hkdf(&[], &vmk, b"Sargoshi/Vault/idx/v1")?);
    Ok(())
}
