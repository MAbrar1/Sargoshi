//! @summary Fuzz target for the Vault key derivation blob parser (SG:ENG-16).
#![no_main]
#![forbid(unsafe_code)]

use libfuzzer_sys::fuzz_target;
use sg_proto::vault::VaultKdfBlob;

fuzz_target!(|data: &[u8]| {
    if let Ok(blob) = VaultKdfBlob::decode(data) {
        assert_eq!(blob.encode(), data);
    }
});
