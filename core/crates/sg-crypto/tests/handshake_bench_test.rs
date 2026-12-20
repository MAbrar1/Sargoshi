//! @summary Ignored release-mode host micro-benchmarks for ML-KEM-768 and the hybrid handshake (SG:ENG-12).
#![forbid(unsafe_code)]

use std::hint::black_box;
use std::time::Instant;

use sg_crypto::handshake::{accept_handshake, initiate_handshake};
use sg_crypto::identity::{IdentityKeys, PqSignedPreKey};
use sg_crypto::mlkem::{MlKem768DecapsulationKey, ml_kem768_encapsulate};
use sg_crypto::prekeys::PreKeyRotation;

fn per_op_seconds<F: FnMut()>(iterations: u32, mut work: F) -> f64 {
    let start = Instant::now();
    for _ in 0..iterations {
        work();
    }
    start.elapsed().as_secs_f64() / f64::from(iterations)
}

#[test]
#[ignore = "run explicitly: cargo test --release -p sg-crypto --test handshake_bench_test -- --ignored --nocapture"]
fn handshake_host_benchmarks() {
    let keygen = per_op_seconds(100, || {
        let key = MlKem768DecapsulationKey::generate();
        assert!(key.is_ok());
        let _ = black_box(key);
    });

    let key = MlKem768DecapsulationKey::from_seed([0x5a_u8; 64]);
    let ek = key.encapsulation_key_bytes();
    let encapsulate = per_op_seconds(100, || {
        let result = ml_kem768_encapsulate(&ek);
        assert!(result.is_ok());
        let _ = black_box(result);
    });
    let encapsulated = ml_kem768_encapsulate(&ek);
    assert!(encapsulated.is_ok());
    if let Ok((ciphertext, _shared)) = encapsulated {
        let decapsulate = per_op_seconds(100, || {
            let shared = key.decapsulate(&ciphertext);
            assert!(shared.is_ok());
            let _ = black_box(shared);
        });
        println!("bench mlkem768_keygen_us={:.1}", keygen * 1e6);
        println!("bench mlkem768_encapsulate_us={:.1}", encapsulate * 1e6);
        println!("bench mlkem768_decapsulate_us={:.1}", decapsulate * 1e6);
    }

    let alice = IdentityKeys::from_seed([0x11_u8; 32]);
    let bob = IdentityKeys::from_seed([0x22_u8; 32]);
    assert!(alice.is_ok());
    assert!(bob.is_ok());
    if let (Ok(alice), Ok(bob)) = (alice, bob) {
        let pq = PqSignedPreKey::generate(&bob, 4);
        let rotation = PreKeyRotation::initialize(&bob, 3, 100, 1_000);
        assert!(pq.is_ok());
        assert!(rotation.is_ok());
        if let (Ok(pq), Ok(mut rotation)) = (pq, rotation) {
            let base_bundle = rotation.publish_bundle(&bob, Some(pq.public_record()));
            let mut bundle_with_opk = base_bundle.clone();
            bundle_with_opk.one_time_prekey =
                rotation.one_time_prekey_public_records().into_iter().next();

            let initiate = per_op_seconds(50, || {
                let result = initiate_handshake(&alice, &bundle_with_opk);
                assert!(result.is_ok());
                let _ = black_box(result);
            });

            let initiation = initiate_handshake(&alice, &base_bundle);
            assert!(initiation.is_ok());
            let mut accept_no_opk = 0.0;
            if let Ok(initiation) = initiation {
                let header = initiation.header().clone();
                accept_no_opk = per_op_seconds(50, || {
                    let accepted = accept_handshake(&bob, &mut rotation, &pq, &header, 2_000);
                    assert!(accepted.is_ok());
                    let _ = black_box(accepted);
                });
            }

            let records = rotation.one_time_prekey_public_records();
            let mut headers = Vec::new();
            for record in records.iter().take(50) {
                let mut bundle = base_bundle.clone();
                bundle.one_time_prekey = Some(*record);
                let initiation = initiate_handshake(&alice, &bundle);
                assert!(initiation.is_ok());
                if let Ok(initiation) = initiation {
                    headers.push(initiation.header().clone());
                }
            }
            let mut index = 0_usize;
            let mut accept_with_opk = 0.0;
            if headers.len() >= 40 {
                accept_with_opk = per_op_seconds(40, || {
                    if let Some(header) = headers.get(index) {
                        let accepted = accept_handshake(&bob, &mut rotation, &pq, header, 2_000);
                        assert!(accepted.is_ok());
                        let _ = black_box(accepted);
                        index += 1;
                    }
                });
            }

            println!("bench pqxdh_initiate_us={:.1}", initiate * 1e6);
            println!("bench pqxdh_accept_no_opk_us={:.1}", accept_no_opk * 1e6);
            println!(
                "bench pqxdh_accept_with_opk_us={:.1}",
                accept_with_opk * 1e6
            );
        }
    }
}
