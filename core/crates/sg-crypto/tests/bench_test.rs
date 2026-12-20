//! @summary Ignored release-mode host micro-benchmarks for sg-crypto primitives (SG:ENG-10).
#![forbid(unsafe_code)]

use std::hint::black_box;
use std::time::Instant;

use sg_crypto::aead::{chacha20poly1305_decrypt, chacha20poly1305_encrypt};
use sg_crypto::argon2id::{Argon2idParams, argon2id_derive};
use sg_crypto::asymmetric::{Ed25519SigningKey, X25519SecretKey};
use sg_crypto::kdf::{hkdf_sha256, hkdf_sha256_key};
use sg_crypto::secret::SecretKey;
use sg_crypto::stream::{STREAM_DEFAULT_CHUNK_SIZE, stream_decrypt, stream_encrypt};

fn per_op_seconds<F: FnMut()>(iterations: u32, mut work: F) -> f64 {
    let start = Instant::now();
    for _ in 0..iterations {
        work();
    }
    start.elapsed().as_secs_f64() / f64::from(iterations)
}

#[test]
#[ignore = "run explicitly: cargo test --release -p sg-crypto --test bench_test -- --ignored --nocapture"]
fn crypto_host_benchmarks() {
    let key = SecretKey::from_bytes([0x42_u8; 32]);
    let nonce = [0x24_u8; 12];
    let prefix = [0x11_u8; 7];

    let mut out = [0_u8; 32];
    let hkdf = per_op_seconds(2_000, || {
        let _ = black_box(hkdf_sha256(
            b"salt",
            b"input key material",
            b"info",
            &mut out,
        ));
    });
    let hkdf_key = per_op_seconds(2_000, || {
        let _ = black_box(hkdf_sha256_key(b"salt", b"input key material", b"info"));
    });

    let x_secret = X25519SecretKey::from_bytes([0x33_u8; 32]);
    let peer = X25519SecretKey::from_bytes([0x44_u8; 32]).public_key();
    let x25519 = per_op_seconds(500, || {
        let shared = x_secret.diffie_hellman(&peer);
        assert!(shared.is_ok());
        let _ = black_box(shared);
    });

    let signing = Ed25519SigningKey::from_bytes([0x55_u8; 32]);
    let verifying = signing.verifying_key();
    let ed25519 = per_op_seconds(300, || {
        let signature = signing.sign(b"sargoshi benchmark message");
        assert!(signature.is_ok());
        if let Ok(signature) = signature {
            let verified = verifying.verify_strict(b"sargoshi benchmark message", &signature);
            assert!(verified.is_ok());
        }
    });

    let block = vec![0x5a_u8; STREAM_DEFAULT_CHUNK_SIZE];
    let aead_encrypt = per_op_seconds(200, || {
        let encrypted = chacha20poly1305_encrypt(&key, &nonce, b"aad", &block);
        assert!(encrypted.is_ok());
        let _ = black_box(encrypted);
    });
    let ciphertext = chacha20poly1305_encrypt(&key, &nonce, b"aad", &block);
    assert!(ciphertext.is_ok());
    let aead_decrypt = per_op_seconds(200, || {
        if let Ok(ref ciphertext) = ciphertext {
            let decrypted = chacha20poly1305_decrypt(&key, &nonce, b"aad", ciphertext);
            assert!(decrypted.is_ok());
            let _ = black_box(decrypted);
        }
    });

    let mut argon_out = [0_u8; 32];
    let params = Argon2idParams::default();
    let argon2 = per_op_seconds(4, || {
        let derived = argon2id_derive(
            b"correct horse battery staple",
            b"0123456789abcdef",
            params,
            &mut argon_out,
        );
        assert!(derived.is_ok());
    });

    let mut plaintext = vec![0x77_u8; 16 * 1024 * 1024];
    let _ = &mut plaintext;
    let mut big_reader: &[u8] = &plaintext;
    let mut encrypted = Vec::with_capacity(plaintext.len() + 1024);
    let start = Instant::now();
    let stream_enc = stream_encrypt(
        &key,
        &prefix,
        STREAM_DEFAULT_CHUNK_SIZE,
        b"header",
        &mut big_reader,
        &mut encrypted,
    );
    assert!(stream_enc.is_ok());
    let encrypt_elapsed = start.elapsed().as_secs_f64();
    let mut encrypted_reader: &[u8] = &encrypted;
    let mut decrypted = Vec::with_capacity(plaintext.len());
    let start = Instant::now();
    let stream_dec = stream_decrypt(
        &key,
        &prefix,
        STREAM_DEFAULT_CHUNK_SIZE,
        b"header",
        &mut encrypted_reader,
        &mut decrypted,
    );
    assert!(stream_dec.is_ok());
    let decrypt_elapsed = start.elapsed().as_secs_f64();
    assert_eq!(decrypted, plaintext);
    let mebibytes = (plaintext.len() as f64) / (1024.0 * 1024.0);

    println!("bench hkdf_sha256_32_us={:.3}", hkdf * 1e6);
    println!("bench hkdf_sha256_key_us={:.3}", hkdf_key * 1e6);
    println!("bench x25519_dh_us={:.3}", x25519 * 1e6);
    println!("bench ed25519_sign_verify_us={:.3}", ed25519 * 1e6);
    println!(
        "bench chacha20poly1305_64k_encrypt_us={:.3}",
        aead_encrypt * 1e6
    );
    println!(
        "bench chacha20poly1305_64k_decrypt_us={:.3}",
        aead_decrypt * 1e6
    );
    println!(
        "bench chacha20poly1305_64k_encrypt_mib_s={:.1}",
        0.0625 / aead_encrypt
    );
    println!("bench argon2id_19mib_t2_p1_32_us={:.1}", argon2 * 1e6);
    println!(
        "bench stream_16mib_encrypt_mib_s={:.1}",
        mebibytes / encrypt_elapsed
    );
    println!(
        "bench stream_16mib_decrypt_mib_s={:.1}",
        mebibytes / decrypt_elapsed
    );
}
