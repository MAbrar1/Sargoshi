//! @summary Tests for the known-answer test-vector comparison helper (SG:ENG-09).
#![forbid(unsafe_code)]

use sg_testvec::vectors_match;

#[test]
fn equal_vectors_match() {
    assert!(vectors_match(&[0x01, 0x02, 0x03], &[0x01, 0x02, 0x03]));
    assert!(vectors_match(&[], &[]));
}

#[test]
fn different_vectors_do_not_match() {
    assert!(!vectors_match(&[0x01, 0x02], &[0x01, 0x03]));
    assert!(!vectors_match(&[0x01], &[0x01, 0x00]));
    assert!(!vectors_match(&[], &[0x00]));
}
