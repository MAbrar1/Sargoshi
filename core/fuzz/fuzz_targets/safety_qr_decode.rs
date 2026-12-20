//! @summary Fuzz target for the safety number QR payload parser (SG:ENG-16).
#![no_main]
#![forbid(unsafe_code)]

use libfuzzer_sys::fuzz_target;
use sg_proto::safety::{safety_qr_decode, safety_qr_encode};

fuzz_target!(|data: &[u8]| {
    if let Ok(text) = std::str::from_utf8(data) {
        if let Ok(payload) = safety_qr_decode(text) {
            assert_eq!(safety_qr_encode(&payload).as_deref(), Ok(text));
        }
    }
});
