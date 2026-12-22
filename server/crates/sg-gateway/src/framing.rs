//! @summary Binary WebSocket framing and compression hook design for lean transport PRF-11 (SG:ENG-20).
//!
//! The text JSON frames defined by blueprint 19 remain the default wire format
//! for `GET /ws`. This module reserves a versioned binary envelope so later
//! PRF-11 work can add batching and zstd compression without a protocol break:
//!
//! | Offset | Size | Field |
//! |---|---|---|
//! | 0 | 4 | magic `SGW1` |
//! | 4 | 1 | version `1` |
//! | 5 | 1 | frame kind (`1` envelope, `2` ack, `3` ping) |
//! | 6 | 1 | compression (`0` none, `1` reserved zstd) |
//! | 7 | 1 | flags (reserved, must be zero) |
//! | 8 | 4 | payload length, big-endian u32 |
//! | 12 | 4 | batch count, big-endian u32 (>= 1 for envelope frames) |
//! | 16 | n | payload bytes |

/// Magic bytes for binary gateway frames.
pub const BINARY_FRAME_MAGIC: [u8; 4] = *b"SGW1";
/// Binary frame version.
pub const BINARY_FRAME_VERSION: u8 = 1;
/// Fixed binary frame header length.
pub const BINARY_FRAME_HEADER_LEN: usize = 16;
/// Maximum payload accepted in one binary frame.
pub const BINARY_FRAME_MAX_PAYLOAD: usize = 64 * 1024;

/// Kind of a binary gateway frame.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum FrameKind {
    /// One or more queued encrypted envelopes.
    Envelope = 1,
    /// One or more entry id acknowledgements.
    Ack = 2,
    /// Keepalive probe.
    Ping = 3,
}

/// Compression mode carried in the binary frame header.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum Compression {
    /// Payload bytes are sent without compression.
    None = 0,
    /// Reserved for zstd compression in PRF-11.
    ZstdReserved = 1,
}

/// Binary frame parse and build errors.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FramingError {
    /// Magic, version, flags, length or count is invalid.
    InvalidHeader,
    /// The frame kind byte is unknown.
    UnknownKind,
    /// The compression mode byte is unknown.
    UnknownCompression,
    /// Payload exceeds the configured limit.
    PayloadTooLarge,
    /// A compression mode is reserved but no codec is installed.
    CompressionUnavailable,
}

/// Codec hook for compressed payloads. PRF-11 will install a zstd codec;
/// the v1 gateway registers only uncompressed frames.
pub trait FrameCodec {
    /// Compresses bytes with the selected mode.
    fn compress(&self, mode: Compression, input: &[u8]) -> Result<Vec<u8>, FramingError>;

    /// Restores bytes compressed with the selected mode.
    fn decompress(&self, mode: Compression, input: &[u8]) -> Result<Vec<u8>, FramingError>;
}

/// Default v1 codec: accepts uncompressed frames and rejects reserved modes.
#[derive(Debug, Clone, Copy, Default)]
pub struct UncompressedCodec;

impl FrameCodec for UncompressedCodec {
    fn compress(&self, mode: Compression, input: &[u8]) -> Result<Vec<u8>, FramingError> {
        match mode {
            Compression::None => Ok(input.to_vec()),
            Compression::ZstdReserved => Err(FramingError::CompressionUnavailable),
        }
    }

    fn decompress(&self, mode: Compression, input: &[u8]) -> Result<Vec<u8>, FramingError> {
        match mode {
            Compression::None => Ok(input.to_vec()),
            Compression::ZstdReserved => Err(FramingError::CompressionUnavailable),
        }
    }
}

/// Decoded binary frame with decoded payload.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BinaryFrame {
    /// Frame kind.
    pub kind: FrameKind,
    /// Compression mode announced in the header.
    pub compression: Compression,
    /// Number of records in the payload.
    pub count: u32,
    /// Decoded payload bytes.
    pub payload: Vec<u8>,
}

/// Encodes a binary frame, applying the codec hook first.
pub fn encode_binary_frame(
    kind: FrameKind,
    compression: Compression,
    count: u32,
    payload: &[u8],
    codec: &dyn FrameCodec,
) -> Result<Vec<u8>, FramingError> {
    if count == 0 {
        return Err(FramingError::InvalidHeader);
    }
    let body = codec.compress(compression, payload)?;
    if body.len() > BINARY_FRAME_MAX_PAYLOAD {
        return Err(FramingError::PayloadTooLarge);
    }
    let length = u32::try_from(body.len()).map_err(|_| FramingError::PayloadTooLarge)?;
    let mut out = Vec::with_capacity(BINARY_FRAME_HEADER_LEN.saturating_add(body.len()));
    out.extend_from_slice(&BINARY_FRAME_MAGIC);
    out.push(BINARY_FRAME_VERSION);
    out.push(kind as u8);
    out.push(compression as u8);
    out.push(0);
    out.extend_from_slice(&length.to_be_bytes());
    out.extend_from_slice(&count.to_be_bytes());
    out.extend_from_slice(&body);
    Ok(out)
}

/// Decodes a binary frame with strict length, version, flag and codec checks.
pub fn decode_binary_frame(
    bytes: &[u8],
    codec: &dyn FrameCodec,
) -> Result<BinaryFrame, FramingError> {
    if bytes.len() < BINARY_FRAME_HEADER_LEN {
        return Err(FramingError::InvalidHeader);
    }
    let magic = bytes.get(..4).ok_or(FramingError::InvalidHeader)?;
    if magic != BINARY_FRAME_MAGIC.as_slice() {
        return Err(FramingError::InvalidHeader);
    }
    let version = *bytes.get(4).ok_or(FramingError::InvalidHeader)?;
    let kind_byte = *bytes.get(5).ok_or(FramingError::InvalidHeader)?;
    let compression_byte = *bytes.get(6).ok_or(FramingError::InvalidHeader)?;
    let flags = *bytes.get(7).ok_or(FramingError::InvalidHeader)?;
    if version != BINARY_FRAME_VERSION || flags != 0 {
        return Err(FramingError::InvalidHeader);
    }
    let kind = match kind_byte {
        1 => FrameKind::Envelope,
        2 => FrameKind::Ack,
        3 => FrameKind::Ping,
        _ => return Err(FramingError::UnknownKind),
    };
    let compression = match compression_byte {
        0 => Compression::None,
        1 => Compression::ZstdReserved,
        _ => return Err(FramingError::UnknownCompression),
    };
    let length_bytes = bytes
        .get(8..12)
        .and_then(|slice| <[u8; 4]>::try_from(slice).ok())
        .ok_or(FramingError::InvalidHeader)?;
    let count_bytes = bytes
        .get(12..16)
        .and_then(|slice| <[u8; 4]>::try_from(slice).ok())
        .ok_or(FramingError::InvalidHeader)?;
    let length = u32::from_be_bytes(length_bytes) as usize;
    let count = u32::from_be_bytes(count_bytes);
    if count == 0 || length > BINARY_FRAME_MAX_PAYLOAD {
        return Err(FramingError::InvalidHeader);
    }
    let body = bytes
        .get(BINARY_FRAME_HEADER_LEN..)
        .ok_or(FramingError::InvalidHeader)?;
    if body.len() != length {
        return Err(FramingError::InvalidHeader);
    }
    let payload = codec.decompress(compression, body)?;
    Ok(BinaryFrame {
        kind,
        compression,
        count,
        payload,
    })
}
