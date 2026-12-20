//! @summary Known-answer test-vector comparison helpers for Sargoshi crypto (SG:ENG-09).
#![forbid(unsafe_code)]

/// Returns `true` when two public test-vector byte slices are equal.
///
/// This is a plain equality check for public known-answer vectors. It must not be
/// used to compare secrets or authentication tags.
#[must_use]
pub fn vectors_match(expected: &[u8], actual: &[u8]) -> bool {
    expected == actual
}
