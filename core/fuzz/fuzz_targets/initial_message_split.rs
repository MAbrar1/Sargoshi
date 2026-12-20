//! @summary Fuzz target for initial handshake message parsing (SG:ENG-16).
#![no_main]
#![forbid(unsafe_code)]

use libfuzzer_sys::fuzz_target;
use sg_proto::initial::{initial_message_encode, initial_message_split};

fuzz_target!(|data: &[u8]| {
    if let Ok((header, body)) = initial_message_split(data) {
        assert_eq!(initial_message_encode(&header, body), data);
    }
});
