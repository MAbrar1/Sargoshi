//! @summary Ignored release-mode host benchmarks for the stateless FFI session and helper operations (SG:ENG-15).
#![forbid(unsafe_code)]

use std::hint::black_box;
use std::time::Instant;

use sg_crypto::safety::{SafetyNumberParty, safety_qr_payload};
use sg_ffi::state::{
    create_identity, prekeys_generate, safety_number_from_qr, session_accept, session_decrypt,
    session_encrypt, session_start,
};
use sg_proto::SgError;

fn per_op_seconds<F: FnMut()>(iterations: u32, mut work: F) -> f64 {
    let start = Instant::now();
    for _ in 0..iterations {
        work();
    }
    start.elapsed().as_secs_f64() / f64::from(iterations)
}

struct Fixture {
    alice_secret: Vec<u8>,
    bob_secret: Vec<u8>,
    bob_prekeys: Vec<u8>,
    bob_bundle: Vec<u8>,
    alice_session: Vec<u8>,
    envelope: Vec<u8>,
}

fn setup() -> Result<Fixture, SgError> {
    let (alice_secret, _) = create_identity()?;
    let (bob_secret, _) = create_identity()?;
    let (bob_prekeys, bob_bundle) = prekeys_generate(&bob_secret, 3, 100, 100)?;
    let (alice_session, initial_message) = session_start(&alice_secret, &bob_bundle)?;
    let (bob_session, _) = session_accept(&bob_secret, &bob_prekeys, &initial_message)?;
    let (_, envelope) = session_encrypt(&bob_session, b"benchmark reply")?;
    Ok(Fixture {
        alice_secret: alice_secret.to_vec(),
        bob_secret: bob_secret.to_vec(),
        bob_prekeys: bob_prekeys.to_vec(),
        bob_bundle,
        alice_session: alice_session.to_vec(),
        envelope,
    })
}

#[test]
#[ignore = "run explicitly: cargo test --release -p sg-ffi --test ffi_bench_test -- --ignored --nocapture"]
fn ffi_state_host_benchmarks() {
    let ready = setup();
    assert!(ready.is_ok());
    let Ok(Fixture {
        alice_secret,
        bob_secret,
        bob_prekeys,
        bob_bundle,
        alice_session,
        envelope,
    }) = ready
    else {
        return;
    };
    let start_seconds = per_op_seconds(200, || {
        let _ = black_box(session_start(&alice_secret, &bob_bundle));
    });
    let accept_input = session_start(&alice_secret, &bob_bundle);
    let accept_seconds = if let Ok((_, initial)) = &accept_input {
        per_op_seconds(200, || {
            let _ = black_box(session_accept(&bob_secret, &bob_prekeys, initial));
        })
    } else {
        0.0
    };
    let encrypt_seconds = per_op_seconds(2_000, || {
        let _ = black_box(session_encrypt(&alice_session, b"benchmark message"));
    });
    let decrypt_seconds = per_op_seconds(2_000, || {
        let _ = black_box(session_decrypt(&alice_session, &envelope));
    });
    let alice_party = SafetyNumberParty::new(b"account-alice".to_vec(), [0x11_u8; 32]);
    let bob_party = SafetyNumberParty::new(b"account-bob".to_vec(), [0x22_u8; 32]);
    assert!(alice_party.is_ok() && bob_party.is_ok());
    if let (Ok(alice_party), Ok(bob_party)) = (alice_party, bob_party) {
        let alice_qr = safety_qr_payload(&alice_party);
        let bob_qr = safety_qr_payload(&bob_party);
        assert!(alice_qr.is_ok() && bob_qr.is_ok());
        if let (Ok(alice_qr), Ok(bob_qr)) = (alice_qr, bob_qr) {
            let safety_seconds = per_op_seconds(200, || {
                let _ = black_box(safety_number_from_qr(
                    alice_qr.as_bytes(),
                    bob_qr.as_bytes(),
                ));
            });
            println!("ffi_safety_number: {:.1} us/op", safety_seconds * 1e6);
        }
    }
    println!("ffi_session_start: {:.1} us/op", start_seconds * 1e6);
    println!("ffi_session_accept: {:.1} us/op", accept_seconds * 1e6);
    println!(
        "ffi_session_encrypt_stateless: {:.2} us/op",
        encrypt_seconds * 1e6
    );
    println!(
        "ffi_session_decrypt_stateless: {:.2} us/op",
        decrypt_seconds * 1e6
    );
}
