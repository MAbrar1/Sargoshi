//! @summary Fuzz target for identity bundle parsing (SG:ENG-16).
#![no_main]
#![forbid(unsafe_code)]

use libfuzzer_sys::fuzz_target;
use sg_proto::bundle::{bundle_decode, bundle_encode};

fuzz_target!(|data: &[u8]| {
    if let Ok(bundle) = bundle_decode(data) {
        assert_eq!(bundle_encode(&bundle), data);
    }
});
