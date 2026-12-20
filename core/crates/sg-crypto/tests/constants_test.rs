//! @summary Tests for crypto size constants and the result alias (SG:ENG-09).
#![forbid(unsafe_code)]

use sg_crypto::{KEY_LEN, NONCE_LEN, PADDING_BLOCK, SgResult, TAG_LEN};
use sg_proto::SgError;

#[test]
fn constants_match_the_protocol_sizes() {
    assert_eq!(KEY_LEN, 32);
    assert_eq!(NONCE_LEN, 12);
    assert_eq!(TAG_LEN, 16);
    assert_eq!(PADDING_BLOCK, 160);
}

#[test]
fn result_alias_carries_protocol_errors() {
    let ok: SgResult<u8> = Ok(7);
    assert_eq!(ok, Ok(7));
    let failed: SgResult<u8> = Err(SgError::DecryptionFailed);
    assert_eq!(failed, Err(SgError::DecryptionFailed));
}
