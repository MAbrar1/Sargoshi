//! @summary Tests for the safe FFI facade functions and numeric codes (SG:ENG-09).
#![forbid(unsafe_code)]

use sg_ffi::{SG_OK, sg_key_length, sg_protocol_version, sg_validate_version};
use sg_proto::{PROTOCOL_VERSION, SgError};

#[test]
fn facade_reports_protocol_facts() {
    assert_eq!(sg_protocol_version(), PROTOCOL_VERSION);
    assert_eq!(sg_key_length(), 32);
}

#[test]
fn facade_accepts_the_current_version() {
    assert_eq!(sg_validate_version(PROTOCOL_VERSION), SG_OK);
}

#[test]
fn facade_rejects_other_versions_with_a_stable_code() {
    assert_eq!(
        sg_validate_version(PROTOCOL_VERSION.wrapping_add(1)),
        SgError::UnsupportedVersion.code()
    );
    assert_eq!(sg_validate_version(0), 1);
}
