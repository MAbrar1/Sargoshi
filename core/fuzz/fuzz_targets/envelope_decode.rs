//! @summary Fuzz target for Double Ratchet envelope parsing (SG:ENG-16).
#![no_main]
#![forbid(unsafe_code)]

use libfuzzer_sys::fuzz_target;
use sg_proto::envelope::{
    ENVELOPE_ENCRYPTED_HEADER_LEN, Envelope, envelope_decode, envelope_encode_encrypted_header,
    envelope_encode_plain,
};

fuzz_target!(|data: &[u8]| match envelope_decode(data) {
    Ok(Envelope::Plain { header, ciphertext }) => {
        assert_eq!(envelope_encode_plain(&header, ciphertext), data);
    }
    Ok(Envelope::EncryptedHeader {
        nonce,
        encrypted_header,
        ciphertext,
    }) => {
        let mut header_array = [0_u8; ENVELOPE_ENCRYPTED_HEADER_LEN];
        header_array.copy_from_slice(encrypted_header);
        assert_eq!(
            envelope_encode_encrypted_header(&nonce, &header_array, ciphertext),
            data
        );
    }
    Err(_) => {}
});
