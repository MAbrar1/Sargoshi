//! @summary Fuzz target for serialized Double Ratchet state parsing (SG:ENG-16).
#![no_main]
#![forbid(unsafe_code)]

use libfuzzer_sys::fuzz_target;
use sg_crypto::ratchet::RatchetState;

fuzz_target!(|data: &[u8]| {
    if let Ok(state) = RatchetState::deserialize(data) {
        assert_eq!(state.serialize().as_slice(), data);
    }
});
