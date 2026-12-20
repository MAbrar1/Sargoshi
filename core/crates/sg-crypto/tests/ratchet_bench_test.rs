//! @summary Ignored release-mode host micro-benchmarks for the Double Ratchet (SG:ENG-13).
#![forbid(unsafe_code)]

use std::hint::black_box;
use std::time::Instant;

use sg_crypto::SgResult;
use sg_crypto::asymmetric::X25519SecretKey;
use sg_crypto::ratchet::RatchetState;
use sg_crypto::secret::SecretKey;

const AD: &[u8] = b"ratchet-bench-ad";

fn per_op_seconds<F: FnMut()>(iterations: u32, mut work: F) -> f64 {
    let start = Instant::now();
    for _ in 0..iterations {
        work();
    }
    start.elapsed().as_secs_f64() / f64::from(iterations)
}

fn new_pair() -> SgResult<(RatchetState, RatchetState)> {
    let shared = SecretKey::from_bytes([0x77_u8; 32]);
    let alice_ephemeral = X25519SecretKey::from_bytes([0x31_u8; 32]);
    let bob_signed_prekey = X25519SecretKey::from_bytes([0x32_u8; 32]);
    let alice =
        RatchetState::initiator(&shared, alice_ephemeral, bob_signed_prekey.public_key(), AD)?;
    let bob = RatchetState::responder(&shared, bob_signed_prekey, AD)?;
    Ok((alice, bob))
}

#[test]
#[ignore = "run explicitly: cargo test --release -p sg-crypto --test ratchet_bench_test -- --ignored --nocapture"]
fn ratchet_host_benchmarks() {
    let pair = new_pair();
    assert!(pair.is_ok());
    if let Ok((mut alice, mut bob)) = pair {
        let encrypt = per_op_seconds(500, || {
            let result = alice.encrypt(b"benchmark message payload", AD);
            assert!(result.is_ok());
            let _ = black_box(result);
        });

        let mut envelopes = Vec::new();
        for index in 0..500_u32 {
            let result = alice.encrypt(&index.to_be_bytes(), AD);
            assert!(result.is_ok());
            if let Ok(envelope) = result {
                envelopes.push(envelope);
            }
        }
        let mut index = 0_usize;
        let decrypt = per_op_seconds(500, || {
            if let Some(envelope) = envelopes.get(index) {
                let result = bob.decrypt(envelope, AD);
                assert!(result.is_ok());
                let _ = black_box(result);
                index += 1;
            }
        });

        let encrypted_header = per_op_seconds(200, || {
            let result = alice.encrypt_with_encrypted_header(b"benchmark header payload", AD);
            assert!(result.is_ok());
            let _ = black_box(result);
        });

        println!("bench ratchet_encrypt_us={:.1}", encrypt * 1e6);
        println!("bench ratchet_decrypt_us={:.1}", decrypt * 1e6);
        println!(
            "bench ratchet_encrypt_header_us={:.1}",
            encrypted_header * 1e6
        );
    }
}
