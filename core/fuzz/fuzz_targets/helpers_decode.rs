#![no_main]
//! B5 parsers: the Argon2id parameter blob, padded plaintext and the recovery phrase. Only
//! canonical input may parse, and re-encoding must reproduce it exactly.
use libfuzzer_sys::fuzz_target;
use sg_crypto::argon::KdfBlob;
use sg_crypto::padding::{pad, unpad};
use sg_crypto::recovery::RecoveryEntropy;

fuzz_target!(|data: &[u8]| {
    if let Ok(blob) = KdfBlob::from_bytes(data) {
        assert_eq!(blob.to_bytes().as_slice(), data, "non-canonical parameter blob accepted");
    }
    if let Ok(plaintext) = unpad(data) {
        assert_eq!(pad(plaintext).expect("pads").as_slice(), data, "non-canonical padding accepted");
    }
    if let Ok(text) = std::str::from_utf8(data) {
        if let Ok(entropy) = RecoveryEntropy::from_phrase(text) {
            // Whatever typing variant was accepted, the canonical phrase parses back to the same entropy.
            let phrase = entropy.to_phrase().expect("phrase");
            assert_eq!(RecoveryEntropy::from_phrase(&phrase).expect("round trip"), entropy);
        }
    }
});
