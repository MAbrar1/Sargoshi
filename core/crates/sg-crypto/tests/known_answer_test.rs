//! @summary Known-answer tests from RFC 5869, 7748, 8439, 8032 and the Argon2 reference vectors (SG:ENG-10).
#![forbid(unsafe_code)]

use sg_crypto::aead::{chacha20poly1305_decrypt, chacha20poly1305_encrypt};
use sg_crypto::argon2id::{ARGON2_OWASP_MIN_M_COST_KIB, Argon2idParams, argon2id_derive};
use sg_crypto::asymmetric::{
    Ed25519Signature, Ed25519SigningKey, Ed25519VerifyingKey, X25519PublicKey, X25519SecretKey,
};
use sg_crypto::kdf::{HKDF_SHA256_MAX_OUTPUT, hkdf_sha256, hkdf_sha256_key};
use sg_crypto::secret::SecretKey;
use sg_crypto::{NONCE_LEN, SgResult};
use sg_proto::SgError;

fn hex_digit(c: u8) -> u8 {
    assert!(c.is_ascii_hexdigit(), "invalid hex digit");
    if c.is_ascii_digit() {
        c - b'0'
    } else if (b'a'..=b'f').contains(&c) {
        c - b'a' + 10
    } else {
        c - b'A' + 10
    }
}

fn hex(input: &str) -> Vec<u8> {
    let bytes = input.as_bytes();
    assert_eq!(bytes.len() % 2, 0, "hex string must have even length");
    let mut out = Vec::with_capacity(bytes.len() / 2);
    let pairs = bytes.as_chunks::<2>().0;
    for pair in pairs {
        out.push((hex_digit(pair[0]) << 4) | hex_digit(pair[1]));
    }
    out
}

fn secret_key(hex_bytes: &str) -> SecretKey {
    let bytes = hex(hex_bytes);
    assert_eq!(bytes.len(), 32, "secret key must be 32 bytes");
    let mut array = [0_u8; 32];
    array.copy_from_slice(&bytes);
    SecretKey::from_bytes(array)
}

#[test]
fn hkdf_sha256_rfc5869_test_case_1() {
    let ikm = vec![0x0b_u8; 22];
    let salt = hex("000102030405060708090a0b0c");
    let info = hex("f0f1f2f3f4f5f6f7f8f9");
    let expected =
        hex("3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865");
    let mut out = vec![0_u8; expected.len()];
    assert_eq!(hkdf_sha256(&salt, &ikm, &info, &mut out), Ok(()));
    assert_eq!(out, expected);
}

#[test]
fn hkdf_sha256_rfc5869_test_case_2() {
    let ikm: Vec<u8> = (0_u8..=0x4f).collect();
    let salt: Vec<u8> = (0x60_u8..=0xaf).collect();
    let info: Vec<u8> = (0xb0_u8..=0xff).collect();
    let expected = hex(
        "b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c\
         59045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71\
         cc30c58179ec3e87c14c01d5c1f3434f1d87",
    );
    let mut out = vec![0_u8; expected.len()];
    assert_eq!(hkdf_sha256(&salt, &ikm, &info, &mut out), Ok(()));
    assert_eq!(out, expected);
}

#[test]
fn hkdf_sha256_rfc5869_test_case_3_empty_salt_and_info() {
    let ikm = vec![0x0b_u8; 22];
    let expected =
        hex("8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8");
    let mut out = vec![0_u8; expected.len()];
    assert_eq!(hkdf_sha256(&[], &ikm, &[], &mut out), Ok(()));
    assert_eq!(out, expected);
}

#[test]
fn hkdf_sha256_rejects_oversized_output() {
    let mut out = vec![0_u8; HKDF_SHA256_MAX_OUTPUT + 1];
    assert_eq!(
        hkdf_sha256(b"salt", b"ikm", b"info", &mut out),
        Err(SgError::InvalidOutputLength)
    );
}

#[test]
fn hkdf_sha256_key_returns_32_bytes_and_wrong_key_length_is_rejected() {
    let key = hkdf_sha256_key(b"salt", b"ikm", b"info");
    assert!(key.is_ok());
    if let Ok(key) = key {
        assert_eq!(key.expose_secret().len(), 32);
    }
    assert!(matches!(
        SecretKey::from_slice(&[1_u8; 31]),
        Err(SgError::InvalidKeyLength)
    ));
}

#[test]
fn x25519_rfc7748_section_5_2_vectors() {
    let vectors = [
        (
            "a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4",
            "e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c",
            "c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552",
        ),
        (
            "4b66e9d4d1b4673c5ad22691957d6af5c11b6421e0ea01d42ca4169e7918ba0d",
            "e5210f12786811d3f4b7959d0538ae2c31dbe7106fc03c3efc4cd549c715a493",
            "95cbde9476e8907d7aade45cb4b873f88b595a68799fa152e6f8f7647aac7957",
        ),
    ];
    for (scalar, u_coordinate, expected) in vectors {
        let secret = X25519SecretKey::from_slice(&hex(scalar));
        let peer = X25519PublicKey::from_slice(&hex(u_coordinate));
        assert!(secret.is_ok() && peer.is_ok());
        if let (Ok(secret), Ok(peer)) = (secret, peer) {
            let shared = secret.diffie_hellman(&peer);
            assert!(shared.is_ok());
            if let Ok(shared) = shared {
                assert_eq!(shared.expose_secret().as_slice(), hex(expected).as_slice());
            }
        }
    }
}

#[test]
fn x25519_rfc7748_iterated_vector_1000_rounds() {
    let mut scalar = [0_u8; 32];
    let mut u = [0_u8; 32];
    scalar[0] = 9;
    u[0] = 9;
    for _ in 0..1000 {
        let secret = X25519SecretKey::from_bytes(scalar);
        let peer = X25519PublicKey::from_bytes(u);
        let shared = secret.diffie_hellman(&peer);
        assert!(shared.is_ok());
        if let Ok(shared) = shared {
            let next = *shared.expose_secret();
            u = scalar;
            scalar = next;
        }
    }
    assert_eq!(
        scalar.as_slice(),
        hex("684cf59ba83309552800ef566f2f4d3c1c3887c49360e3875f2eb94d99532c51").as_slice()
    );
}

#[test]
fn x25519_rfc7748_section_6_1_diffie_hellman() {
    let alice_secret = X25519SecretKey::from_slice(&hex(
        "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a",
    ));
    let bob_secret = X25519SecretKey::from_slice(&hex(
        "5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb",
    ));
    assert!(alice_secret.is_ok() && bob_secret.is_ok());
    if let (Ok(alice), Ok(bob)) = (alice_secret, bob_secret) {
        assert_eq!(
            alice.public_key().as_bytes().as_slice(),
            hex("8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a").as_slice()
        );
        assert_eq!(
            bob.public_key().as_bytes().as_slice(),
            hex("de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f").as_slice()
        );
        let alice_shared = alice.diffie_hellman(&bob.public_key());
        let bob_shared = bob.diffie_hellman(&alice.public_key());
        assert!(alice_shared.is_ok() && bob_shared.is_ok());
        if let (Ok(alice_shared), Ok(bob_shared)) = (alice_shared, bob_shared) {
            let expected = hex("4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742");
            assert_eq!(alice_shared.expose_secret().as_slice(), expected.as_slice());
            assert_eq!(bob_shared.expose_secret().as_slice(), expected.as_slice());
        }
    }
}

#[test]
fn x25519_rejects_low_order_points() {
    let secret = X25519SecretKey::from_bytes([7_u8; 32]);
    let zero = X25519PublicKey::from_bytes([0_u8; 32]);
    assert!(matches!(
        secret.diffie_hellman(&zero),
        Err(SgError::WeakPublicKey)
    ));
    let mut one = [0_u8; 32];
    one[0] = 1;
    let one_point = X25519PublicKey::from_bytes(one);
    assert!(matches!(
        secret.diffie_hellman(&one_point),
        Err(SgError::WeakPublicKey)
    ));
    assert!(matches!(
        X25519SecretKey::from_slice(&[1_u8; 5]),
        Err(SgError::InvalidKeyLength)
    ));
}

#[test]
fn ed25519_rfc8032_test_vectors() {
    let vectors = [
        (
            "9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60",
            "d75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a",
            "",
            "e5564300c360ac729086e2cc806e828a84877f1eb8e5d974d873e065224901555fb8821590a33bacc61e39701cf9b46bd25bf5f0595bbe24655141438e7a100b",
        ),
        (
            "4ccd089b28ff96da9db6c346ec114e0f5b8a319f35aba624da8cf6ed4fb8a6fb",
            "3d4017c3e843895a92b70aa74d1b7ebc9c982ccf2ec4968cc0cd55f12af4660c",
            "72",
            "92a009a9f0d4cab8720e820b5f642540a2b27b5416503f8fb3762223ebdb69da085ac1e43e15996e458f3613d0f11d8c387b2eaeb4302aeeb00d291612bb0c00",
        ),
    ];
    for (seed_hex, public_hex, message_hex, signature_hex) in vectors {
        let seed_bytes = hex(seed_hex);
        let mut seed = [0_u8; 32];
        seed.copy_from_slice(&seed_bytes);
        let signing = Ed25519SigningKey::from_bytes(seed);
        let verifying = Ed25519VerifyingKey::from_bytes({
            let mut public = [0_u8; 32];
            public.copy_from_slice(&hex(public_hex));
            public
        });
        assert_eq!(
            signing.verifying_key().as_bytes().as_slice(),
            hex(public_hex).as_slice()
        );
        let signature = signing.sign(&hex(message_hex));
        assert!(signature.is_ok());
        if let (Ok(signature), Ok(verifying)) = (signature, verifying) {
            assert_eq!(
                signature.as_bytes().as_slice(),
                hex(signature_hex).as_slice()
            );
            assert_eq!(
                verifying.verify_strict(&hex(message_hex), &signature),
                Ok(())
            );
            let mut tampered = hex(message_hex);
            tampered.push(0);
            assert_eq!(
                verifying.verify_strict(&tampered, &signature),
                Err(SgError::InvalidSignature)
            );
        }
    }
}

#[test]
fn ed25519_rejects_bad_signature_and_key_inputs() {
    let signing = Ed25519SigningKey::from_bytes([3_u8; 32]);
    let verifying = signing.verifying_key();
    let signature = signing.sign(b"message");
    assert!(signature.is_ok());
    if let Ok(signature) = signature {
        assert_eq!(verifying.verify_strict(b"message", &signature), Ok(()));
        let mut bad = [0_u8; 64];
        bad.copy_from_slice(signature.as_bytes());
        bad[0] ^= 1;
        assert_eq!(
            verifying.verify_strict(b"message", &Ed25519Signature::from_bytes(bad)),
            Err(SgError::InvalidSignature)
        );
    }
    assert!(matches!(
        Ed25519Signature::from_slice(&[0_u8; 63]),
        Err(SgError::InvalidParameters)
    ));
    assert!(matches!(
        Ed25519VerifyingKey::from_slice(&[0_u8; 31]),
        Err(SgError::InvalidKeyLength)
    ));
}

#[test]
fn chacha20poly1305_rfc8439_section_2_8_2() {
    let key = secret_key("808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f");
    let nonce_bytes = hex("070000004041424344454647");
    let mut nonce = [0_u8; NONCE_LEN];
    nonce.copy_from_slice(&nonce_bytes);
    let aad = hex("50515253c0c1c2c3c4c5c6c7");
    let plaintext = b"Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it.";
    let expected_ciphertext = hex(
        "d31a8d34648e60db7b86afbc53ef7ec2a4aded51296e08fea9e2b5a736ee62d6\
         3dbea45e8ca9671282fafb69da92728b1a71de0a9e060b2905d6a5b67ecd3b36\
         92ddbd7f2d778b8c9803aee328091b58fab324e4fad675945585808b4831d7bc\
         3ff4def08e4b7a9de576d26586cec64b6116\
         1ae10b594f09e26a7e902ecbd0600691",
    );
    let encrypted = chacha20poly1305_encrypt(&key, &nonce, &aad, plaintext);
    assert!(encrypted.is_ok());
    if let Ok(encrypted) = encrypted {
        assert_eq!(encrypted, expected_ciphertext);
        assert_eq!(
            chacha20poly1305_decrypt(&key, &nonce, &aad, &encrypted),
            Ok(plaintext.to_vec())
        );
        let mut tampered = encrypted.clone();
        tampered[0] ^= 0x01;
        assert_eq!(
            chacha20poly1305_decrypt(&key, &nonce, &aad, &tampered),
            Err(SgError::DecryptionFailed)
        );
        assert_eq!(
            chacha20poly1305_decrypt(&key, &nonce, b"wrong aad", &encrypted),
            Err(SgError::DecryptionFailed)
        );
        assert_eq!(
            chacha20poly1305_decrypt(&key, &nonce, &aad, &encrypted[..15]),
            Err(SgError::DecryptionFailed)
        );
    }
}

#[test]
fn argon2id_matches_the_reference_phc_vector() {
    let params = Argon2idParams::new(65_536, 2, 1, 32);
    let mut out = [0_u8; 32];
    assert_eq!(
        argon2id_derive(b"password", b"somesalt", params, &mut out),
        Ok(())
    );
    assert_eq!(
        out.as_slice(),
        hex("09316115d5cf24ed5a15a31a3ba326e5cf32edc24702987c02b6566f61913cf7").as_slice()
    );
    assert_eq!(params.m_cost_kib(), 65_536);
    assert_eq!(params.t_cost(), 2);
    assert_eq!(params.p_cost(), 1);
    assert_eq!(params.output_len(), 32);
    assert_eq!(Argon2idParams::default().output_len(), 32);
}

#[test]
fn argon2id_rejects_weak_parameters_short_salt_and_wrong_output_length() {
    let mut out = [0_u8; 32];
    let weak = Argon2idParams::new(ARGON2_OWASP_MIN_M_COST_KIB - 1, 2, 1, 32);
    assert_eq!(
        argon2id_derive(b"secret", &[1_u8; 16], weak, &mut out),
        Err(SgError::InvalidParameters)
    );
    let low_rounds = Argon2idParams::new(ARGON2_OWASP_MIN_M_COST_KIB, 1, 1, 32);
    assert_eq!(
        argon2id_derive(b"secret", &[1_u8; 16], low_rounds, &mut out),
        Err(SgError::InvalidParameters)
    );
    let defaults = Argon2idParams::default();
    assert_eq!(
        argon2id_derive(b"secret", &[1_u8; 7], defaults, &mut out),
        Err(SgError::InvalidSaltLength)
    );
    let mut short_out = [0_u8; 16];
    assert_eq!(
        argon2id_derive(b"secret", &[1_u8; 16], defaults, &mut short_out),
        Err(SgError::InvalidOutputLength)
    );
}

#[test]
fn secret_key_zeroize_clears_the_bytes_in_place() {
    let mut key = SecretKey::from_bytes([0x5a_u8; 32]);
    assert_eq!(key.expose_secret(), &[0x5a_u8; 32]);
    key.zeroize();
    assert_eq!(key.expose_secret(), &[0_u8; 32]);
}

#[test]
fn result_alias_accepts_crypto_results() {
    let result: SgResult<u8> = Ok(1);
    assert_eq!(result, Ok(1));
}
