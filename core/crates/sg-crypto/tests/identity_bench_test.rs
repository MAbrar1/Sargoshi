//! @summary Ignored release-mode host micro-benchmarks for identity and prekeys (SG:ENG-11).
#![forbid(unsafe_code)]

use std::hint::black_box;
use std::time::Instant;

use sg_crypto::identity::{IdentityKeys, SignedPreKey, verify_bundle};
use sg_crypto::prekeys::{PreKeyRotation, SPK_ROTATION_INTERVAL_SECS};
use sg_proto::bundle::{bundle_decode, bundle_encode};

fn per_op_seconds<F: FnMut()>(iterations: u32, mut work: F) -> f64 {
    let start = Instant::now();
    for _ in 0..iterations {
        work();
    }
    start.elapsed().as_secs_f64() / f64::from(iterations)
}

#[test]
#[ignore = "run explicitly: cargo test --release -p sg-crypto --test identity_bench_test -- --ignored --nocapture"]
fn identity_host_benchmarks() {
    let identity = IdentityKeys::from_seed([0x21_u8; 32]);
    assert!(identity.is_ok());
    if let Ok(identity) = identity {
        let identity_start = Instant::now();
        for _ in 0..200 {
            let generated = IdentityKeys::generate();
            assert!(generated.is_ok());
            let _ = black_box(generated);
        }
        let identity_generate = identity_start.elapsed().as_secs_f64() / 200.0;

        let prekeys = per_op_seconds(20, || {
            let rotation = PreKeyRotation::initialize(&identity, 1, 1, 1_700_000_000);
            assert!(rotation.is_ok());
            let _ = black_box(rotation);
        });

        let rotation = PreKeyRotation::initialize(&identity, 1, 1, 1_700_000_000);
        assert!(rotation.is_ok());
        if let Ok(rotation) = rotation {
            let bundle = rotation.publish_bundle(&identity, None);
            let verify = per_op_seconds(200, || {
                let verified = verify_bundle(&bundle);
                assert!(verified.is_ok());
                let _ = black_box(verified);
            });
            let encode = per_op_seconds(2_000, || {
                let _ = black_box(bundle_encode(&bundle));
            });
            let encoded = bundle_encode(&bundle);
            let decode = per_op_seconds(2_000, || {
                let decoded = bundle_decode(&encoded);
                assert!(decoded.is_ok());
                let _ = black_box(decoded);
            });

            let signed_prekey = SignedPreKey::generate(&identity, 2, 1_700_000_000);
            assert!(signed_prekey.is_ok());
            if let Ok(signed_prekey) = signed_prekey {
                let sign_spk = per_op_seconds(200, || {
                    let signed = SignedPreKey::from_secret(
                        &identity,
                        sg_crypto::asymmetric::X25519SecretKey::from_bytes([0x55_u8; 32]),
                        signed_prekey.id(),
                        signed_prekey.created_at(),
                    );
                    assert!(signed.is_ok());
                    let _ = black_box(signed);
                });

                let mut state = rotation;
                let mut now = 1_700_000_000 + SPK_ROTATION_INTERVAL_SECS;
                let rotate = per_op_seconds(20, || {
                    let outcome = state.rotate_if_needed(&identity, now);
                    assert!(outcome.is_ok());
                    now += SPK_ROTATION_INTERVAL_SECS;
                });

                println!("bench identity_generate_us={:.3}", identity_generate * 1e6);
                println!("bench prekeys_initialize_100opk_us={:.1}", prekeys * 1e6);
                println!("bench bundle_verify_us={:.3}", verify * 1e6);
                println!("bench bundle_encode_us={:.3}", encode * 1e6);
                println!("bench bundle_decode_us={:.3}", decode * 1e6);
                println!("bench signed_prekey_sign_us={:.3}", sign_spk * 1e6);
                println!("bench signed_prekey_rotate_us={:.1}", rotate * 1e6);
            }
        }
    }
}
