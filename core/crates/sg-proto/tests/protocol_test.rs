//! @summary Tests for the protocol version, label and stable error codes (SG:ENG-09, SG:ENG-10, SG:ENG-11, SG:ENG-12, SG:ENG-14).
#![forbid(unsafe_code)]

use sg_proto::{POST_QUANTUM_LABEL, PROTOCOL_VERSION, SgError, validate_version};

#[test]
fn current_protocol_version_is_accepted() {
    assert_eq!(PROTOCOL_VERSION, 1);
    assert_eq!(validate_version(PROTOCOL_VERSION), Ok(()));
}

#[test]
fn other_protocol_versions_are_rejected() {
    for version in [0_u8, 2, 127, 255] {
        assert_eq!(validate_version(version), Err(SgError::UnsupportedVersion));
    }
}

#[test]
fn error_codes_are_stable_and_distinct() {
    let errors = [
        SgError::UnsupportedVersion,
        SgError::InvalidKeyLength,
        SgError::InvalidNonceLength,
        SgError::InvalidTagLength,
        SgError::DecryptionFailed,
        SgError::InvalidOutputLength,
        SgError::InvalidSaltLength,
        SgError::WeakPublicKey,
        SgError::InvalidSignature,
        SgError::MalformedStream,
        SgError::InvalidParameters,
        SgError::InvalidPublicKey,
        SgError::SigningFailed,
        SgError::Io,
        SgError::MalformedBundle,
        SgError::RandomnessUnavailable,
        SgError::MalformedInitialMessage,
        SgError::DowngradeDetected,
        SgError::PreKeyMismatch,
        SgError::ReplayDetected,
        SgError::SkippedKeyLimit,
        SgError::MalformedEnvelope,
        SgError::MalformedRatchetState,
        SgError::MalformedSafetyQr,
        SgError::MalformedRecoveryPhrase,
        SgError::MalformedVaultBlob,
        SgError::InternalPanic,
    ];
    assert_eq!(
        errors.map(SgError::code),
        [
            1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
            25, 26, 27,
        ]
    );
}

#[test]
fn post_quantum_label_is_unchanged() {
    assert_eq!(POST_QUANTUM_LABEL, "Post-quantum protected (beta)");
}
