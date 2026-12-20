//! @summary Ignored release-mode host micro-benchmarks for safety number, padding, recovery and Vault derivation (SG:ENG-14).
#![forbid(unsafe_code)]

use std::hint::black_box;
use std::time::Instant;

use sg_crypto::argon2id::Argon2idParams;
use sg_crypto::padding::{pad_message, unpad_message};
use sg_crypto::recovery::{backup_key_from_phrase, backup_phrase_from_entropy};
use sg_crypto::safety::{SafetyNumberParty, safety_number, safety_qr_payload};
use sg_crypto::secret::SecretKey;
use sg_crypto::vault::{VaultSubkey, derive_vault_subkey, vault_pin_key, vault_unlock_key};
use sg_proto::vault::VaultKdfBlob;

fn per_op_seconds<F: FnMut()>(iterations: u32, mut work: F) -> f64 {
    let start = Instant::now();
    for _ in 0..iterations {
        work();
    }
    start.elapsed().as_secs_f64() / f64::from(iterations)
}

#[test]
#[ignore = "run explicitly: cargo test --release -p sg-crypto --test helpers_bench_test -- --ignored --nocapture"]
fn helpers_host_benchmarks() {
    let zero_phrase = "abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon art";
    let alice = SafetyNumberParty::new(b"account-alice".to_vec(), [0x11_u8; 32]);
    let bob = SafetyNumberParty::new(b"account-bob".to_vec(), [0x22_u8; 32]);
    assert!(alice.is_ok() && bob.is_ok());
    let (alice, bob) = match (alice, bob) {
        (Ok(alice), Ok(bob)) => (alice, bob),
        _ => return,
    };
    let safety_seconds = per_op_seconds(20, || {
        black_box(safety_number(&alice, &bob));
    });
    let qr_seconds = per_op_seconds(2_000, || {
        let _ = black_box(safety_qr_payload(&alice));
    });

    let block = vec![0x5a_u8; 1024];
    let pad_seconds = per_op_seconds(5_000, || {
        let padded = pad_message(&block);
        let _ = black_box(padded);
    });
    let padded = pad_message(&block);
    let unpad_seconds = per_op_seconds(5_000, || {
        if let Ok(ref padded) = padded {
            let _ = black_box(unpad_message(padded));
        }
    });

    let phrase_seconds = per_op_seconds(200, || {
        let _ = black_box(backup_phrase_from_entropy(&[0_u8; 32]));
    });
    let backup_key_seconds = per_op_seconds(100, || {
        let _ = black_box(backup_key_from_phrase(zero_phrase));
    });

    let blob = VaultKdfBlob::new([0x10_u8; 16], 19 * 1024, 2, 1, 32);
    let pin_seconds = per_op_seconds(4, || {
        let pin_key = vault_pin_key(b"123456", &blob);
        assert!(pin_key.is_ok());
        let _ = black_box(pin_key);
    });
    let pin_key = vault_pin_key(b"123456", &blob);
    let hw_key = [0x33_u8; 32];
    let unlock_seconds = per_op_seconds(2_000, || {
        if let Ok(ref pin_key) = pin_key {
            let _ = black_box(vault_unlock_key(pin_key, &hw_key, &blob));
        }
    });
    let vmk = SecretKey::from_bytes([0x55_u8; 32]);
    let subkey_seconds = per_op_seconds(2_000, || {
        let _ = black_box(derive_vault_subkey(&vmk, VaultSubkey::Database));
    });
    let generated = sg_crypto::vault::generate_vault_kdf_blob(Argon2idParams::default());
    assert!(generated.is_ok());

    println!("safety_number: {:.1} us/op", safety_seconds * 1e6);
    println!("safety_qr_payload: {:.2} us/op", qr_seconds * 1e6);
    println!("pad_1kib: {:.2} us/op", pad_seconds * 1e6);
    println!("unpad_1kib: {:.2} us/op", unpad_seconds * 1e6);
    println!(
        "backup_phrase_from_entropy: {:.2} us/op",
        phrase_seconds * 1e6
    );
    println!(
        "backup_key_from_phrase: {:.2} us/op",
        backup_key_seconds * 1e6
    );
    println!(
        "vault_pin_key_argon2id_default: {:.2} ms/op",
        pin_seconds * 1e3
    );
    println!("vault_unlock_key: {:.2} us/op", unlock_seconds * 1e6);
    println!("vault_db_subkey: {:.2} us/op", subkey_seconds * 1e6);
}
