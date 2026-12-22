//! @summary Unit tests for gateway auth config redaction, OTP identifiers, lock hashing and PRF-11 binary framing (SG:ENG-18, SG:ENG-19, SG:ENG-20).
use sg_gateway::framing::{
    BINARY_FRAME_MAGIC, BINARY_FRAME_VERSION, BinaryFrame, Compression, FrameCodec, FrameKind,
    FramingError, UncompressedCodec, decode_binary_frame, encode_binary_frame,
};
use sg_gateway::otp::Identifier;
use sg_gateway::security::AuthConfig;

#[test]
fn auth_config_debug_and_otp_helpers_keep_secrets_redacted() {
    let config = AuthConfig::new([0xAA; 32], [0xBB; 32]);
    let rendered = format!("{config:?}");
    assert!(rendered.contains("redacted"));
    assert!(!rendered.contains("170"));
    assert!(!rendered.contains("187"));

    let hash_result = AuthConfig::hash_registration_lock("12345678");
    assert!(hash_result.is_ok(), "lock hash failed: {hash_result:?}");
    let hash = hash_result.unwrap_or_default();
    assert!(hash.starts_with("$argon2"));
    assert!(AuthConfig::verify_registration_lock("12345678", &hash));
    assert!(!AuthConfig::verify_registration_lock("wrong-pass", &hash));

    assert_eq!(
        Identifier::parse("  Test.User@Example.TEST ").ok(),
        Some(Identifier::Email("test.user@example.test".to_owned()))
    );
    assert!(matches!(
        Identifier::parse("+923001234567"),
        Ok(Identifier::Phone(_))
    ));
    assert!(Identifier::parse("not-an-identifier").is_err());
    assert!(Identifier::parse("@example.test").is_err());
    assert!(Identifier::parse("+12").is_err());

    let token_a_result = AuthConfig::new_token("at");
    let token_b_result = AuthConfig::new_token("at");
    assert!(token_a_result.is_ok());
    assert!(token_b_result.is_ok());
    let token_a = token_a_result.unwrap_or_default();
    let token_b = token_b_result.unwrap_or_default();
    assert!(token_a.starts_with("at_"));
    assert!(!token_b.is_empty());
    assert_ne!(token_a, token_b);
    assert!(AuthConfig::constant_time_eq(b"same", b"same"));
    assert!(!AuthConfig::constant_time_eq(b"same", b"diff"));
}

#[test]
fn binary_framing_round_trip_and_compression_hook_rejection() {
    let codec = UncompressedCodec;
    let payload = b"opaque-envelope-bytes";
    let encoded_result =
        encode_binary_frame(FrameKind::Envelope, Compression::None, 3, payload, &codec);
    assert!(encoded_result.is_ok(), "encode failed: {encoded_result:?}");
    let encoded = encoded_result.unwrap_or_default();
    assert_eq!(encoded.first_chunk::<4>(), Some(&BINARY_FRAME_MAGIC));
    assert_eq!(encoded.get(4), Some(&BINARY_FRAME_VERSION));
    assert_eq!(
        decode_binary_frame(&encoded, &codec).ok(),
        Some(BinaryFrame {
            kind: FrameKind::Envelope,
            compression: Compression::None,
            count: 3,
            payload: payload.to_vec(),
        })
    );
    let reserved = encode_binary_frame(
        FrameKind::Ack,
        Compression::ZstdReserved,
        1,
        payload,
        &codec,
    );
    assert!(matches!(
        reserved,
        Err(FramingError::CompressionUnavailable)
    ));

    let mut tampered = encoded.clone();
    if let Some(byte) = tampered.get_mut(6) {
        *byte = 1;
    }
    assert!(matches!(
        decode_binary_frame(&tampered, &codec),
        Err(FramingError::CompressionUnavailable)
    ));
    assert!(matches!(
        decode_binary_frame(b"short", &codec),
        Err(FramingError::InvalidHeader)
    ));
    let mut bad_flags = encoded;
    if let Some(byte) = bad_flags.get_mut(7) {
        *byte = 0x80;
    }
    assert!(matches!(
        decode_binary_frame(&bad_flags, &codec),
        Err(FramingError::InvalidHeader)
    ));
    assert!(matches!(
        encode_binary_frame(FrameKind::Ping, Compression::None, 0, payload, &codec),
        Err(FramingError::InvalidHeader)
    ));
    let oversized = vec![0_u8; 70 * 1024];
    assert!(matches!(
        encode_binary_frame(
            FrameKind::Envelope,
            Compression::None,
            1,
            &oversized,
            &codec
        ),
        Err(FramingError::PayloadTooLarge)
    ));
    let _: &dyn FrameCodec = &codec;
}
