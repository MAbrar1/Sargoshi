//! @summary Framing and property tests for the Vault key derivation blob parser (SG:ENG-14).
#![forbid(unsafe_code)]

use proptest::prelude::*;
use sg_proto::SgError;
use sg_proto::vault::{
    VAULT_KDF_BLOB_LEN, VAULT_KDF_MAGIC, VAULT_KDF_SALT_LEN, VAULT_KDF_VERSION, VaultKdfBlob,
};

fn sample_blob() -> VaultKdfBlob {
    VaultKdfBlob::new([0x10_u8; VAULT_KDF_SALT_LEN], 19 * 1024, 2, 1, 32)
}

#[test]
fn vault_blob_has_the_fixed_layout_and_round_trips() {
    let blob = sample_blob();
    let encoded = blob.encode();
    assert_eq!(encoded.len(), VAULT_KDF_BLOB_LEN);
    assert_eq!(&encoded[..4], VAULT_KDF_MAGIC.as_slice());
    assert_eq!(encoded[4], VAULT_KDF_VERSION);
    assert_eq!(VaultKdfBlob::decode(&encoded), Ok(blob));
    assert_eq!(blob.salt(), &[0x10_u8; 16]);
    assert_eq!(blob.m_cost_kib(), 19 * 1024);
    assert_eq!(blob.t_cost(), 2);
    assert_eq!(blob.p_cost(), 1);
    assert_eq!(blob.output_len(), 32);
}

#[test]
fn vault_blob_parser_rejects_bad_framing() {
    let encoded = sample_blob().encode();
    for index in [0_usize, 3, 4] {
        let mut bad = encoded.clone();
        if let Some(byte) = bad.get_mut(index) {
            *byte ^= 0x01;
        }
        assert_eq!(VaultKdfBlob::decode(&bad), Err(SgError::MalformedVaultBlob));
    }
    assert_eq!(
        VaultKdfBlob::decode(&encoded[..encoded.len() - 1]),
        Err(SgError::MalformedVaultBlob)
    );
    assert_eq!(VaultKdfBlob::decode(&[]), Err(SgError::MalformedVaultBlob));
    let mut extended = encoded;
    extended.push(0);
    assert_eq!(
        VaultKdfBlob::decode(&extended),
        Err(SgError::MalformedVaultBlob)
    );
}

proptest! {
    #![proptest_config(ProptestConfig::with_cases(64))]

    #[test]
    fn vault_blob_round_trips_arbitrary_fields(
        salt in any::<[u8; VAULT_KDF_SALT_LEN]>(),
        m_cost in any::<u32>(),
        t_cost in any::<u32>(),
        p_cost in any::<u32>(),
        output_len in any::<u32>(),
    ) {
        let blob = VaultKdfBlob::new(salt, m_cost, t_cost, p_cost, output_len);
        prop_assert_eq!(VaultKdfBlob::decode(&blob.encode()), Ok(blob));
    }

    #[test]
    fn arbitrary_bytes_decode_only_when_canonical(
        bytes in proptest::collection::vec(any::<u8>(), 0..=80),
    ) {
        match VaultKdfBlob::decode(&bytes) {
            Ok(blob) => prop_assert_eq!(blob.encode(), bytes),
            Err(error) => prop_assert_eq!(error, SgError::MalformedVaultBlob),
        }
    }
}
