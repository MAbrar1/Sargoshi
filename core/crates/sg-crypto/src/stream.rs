//! @summary STREAM online AEAD over ChaCha20-Poly1305 with fixed-size chunk framing (SG:ENG-10).

use std::io::{ErrorKind, Read, Write};

use aead_stream::aead::Payload;
use aead_stream::{DecryptorBE32, EncryptorBE32, Nonce as StreamNonce, StreamBE32};
use chacha20poly1305::{ChaCha20Poly1305, KeyInit};
use sg_proto::SgError;

use crate::secret::SecretKey;
use crate::{SgResult, TAG_LEN};

/// Length of the STREAM nonce prefix in bytes (12-byte nonce minus 5 bytes of
/// counter and last-block flag).
pub const STREAM_NONCE_PREFIX_LEN: usize = 7;
/// Default chunk size in bytes (64 KiB) used by Vault objects.
pub const STREAM_DEFAULT_CHUNK_SIZE: usize = 64 * 1024;
/// Largest chunk size accepted by the wrapper (4 MiB), above the 1 MiB backup
/// chunk size.
pub const STREAM_MAX_CHUNK_SIZE: usize = 4 * 1024 * 1024;

type NoncePrefix = StreamNonce<ChaCha20Poly1305, StreamBE32<ChaCha20Poly1305>>;

fn new_cipher(key: &SecretKey) -> SgResult<ChaCha20Poly1305> {
    ChaCha20Poly1305::new_from_slice(key.expose_secret()).map_err(|_| SgError::InvalidKeyLength)
}

fn nonce_prefix_array(prefix: &[u8; STREAM_NONCE_PREFIX_LEN]) -> NoncePrefix {
    (*prefix).into()
}

fn validate_chunk_size(chunk_size: usize) -> SgResult<()> {
    if chunk_size == 0 || chunk_size > STREAM_MAX_CHUNK_SIZE {
        return Err(SgError::InvalidParameters);
    }
    Ok(())
}

/// Encrypts one stream chunk at a time with the STREAM construction.
///
/// Every non-final chunk must be exactly `chunk_size` bytes; the final chunk is
/// 0 to `chunk_size` bytes. The nonce is the 7-byte prefix followed by a 32-bit
/// big-endian counter and a last-chunk flag (`StreamBE32`).
pub struct StreamEncryptor {
    inner: EncryptorBE32<ChaCha20Poly1305>,
    chunk_size: usize,
}

impl StreamEncryptor {
    /// Creates an encryptor for one stream. `nonce_prefix` must be unique for
    /// the key and stream.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when `chunk_size` is zero or
    /// above [`STREAM_MAX_CHUNK_SIZE`].
    pub fn new(
        key: &SecretKey,
        nonce_prefix: &[u8; STREAM_NONCE_PREFIX_LEN],
        chunk_size: usize,
    ) -> SgResult<Self> {
        validate_chunk_size(chunk_size)?;
        let prefix = nonce_prefix_array(nonce_prefix);
        let inner = EncryptorBE32::<ChaCha20Poly1305>::from_aead(new_cipher(key)?, &prefix);
        Ok(Self { inner, chunk_size })
    }

    /// Returns the configured plaintext chunk size.
    #[must_use]
    pub const fn chunk_size(&self) -> usize {
        self.chunk_size
    }

    /// Encrypts a non-final chunk. `plaintext` must be exactly `chunk_size`
    /// bytes.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] for a wrong chunk length and
    /// [`SgError::MalformedStream`] when the STREAM counter is exhausted.
    pub fn encrypt_next(&mut self, plaintext: &[u8], aad: &[u8]) -> SgResult<Vec<u8>> {
        if plaintext.len() != self.chunk_size {
            return Err(SgError::InvalidParameters);
        }
        self.inner
            .encrypt_next(Payload {
                msg: plaintext,
                aad,
            })
            .map_err(|_| SgError::MalformedStream)
    }

    /// Encrypts the final chunk, which must be 0 to `chunk_size` bytes, and
    /// consumes the encryptor.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] for an oversized chunk and
    /// [`SgError::MalformedStream`] when the underlying AEAD fails.
    pub fn encrypt_last(self, plaintext: &[u8], aad: &[u8]) -> SgResult<Vec<u8>> {
        if plaintext.len() > self.chunk_size {
            return Err(SgError::InvalidParameters);
        }
        self.inner
            .encrypt_last(Payload {
                msg: plaintext,
                aad,
            })
            .map_err(|_| SgError::MalformedStream)
    }
}

/// Decrypts one stream chunk at a time with the STREAM construction.
pub struct StreamDecryptor {
    inner: DecryptorBE32<ChaCha20Poly1305>,
    chunk_size: usize,
}

impl StreamDecryptor {
    /// Creates a decryptor for one stream.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when `chunk_size` is zero or
    /// above [`STREAM_MAX_CHUNK_SIZE`].
    pub fn new(
        key: &SecretKey,
        nonce_prefix: &[u8; STREAM_NONCE_PREFIX_LEN],
        chunk_size: usize,
    ) -> SgResult<Self> {
        validate_chunk_size(chunk_size)?;
        let prefix = nonce_prefix_array(nonce_prefix);
        let inner = DecryptorBE32::<ChaCha20Poly1305>::from_aead(new_cipher(key)?, &prefix);
        Ok(Self { inner, chunk_size })
    }

    /// Returns the configured plaintext chunk size.
    #[must_use]
    pub const fn chunk_size(&self) -> usize {
        self.chunk_size
    }

    /// Decrypts a non-final chunk. `ciphertext` must be exactly
    /// `chunk_size + 16` bytes.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedStream`] for a wrong chunk length and
    /// [`SgError::DecryptionFailed`] when authentication fails.
    pub fn decrypt_next(&mut self, ciphertext: &[u8], aad: &[u8]) -> SgResult<Vec<u8>> {
        if ciphertext.len() != self.chunk_size + TAG_LEN {
            return Err(SgError::MalformedStream);
        }
        self.inner
            .decrypt_next(Payload {
                msg: ciphertext,
                aad,
            })
            .map_err(|_| SgError::DecryptionFailed)
    }

    /// Decrypts the final chunk, which must be 16 to `chunk_size + 16` bytes,
    /// and consumes the decryptor.
    ///
    /// # Errors
    /// Returns [`SgError::MalformedStream`] for an out-of-range length and
    /// [`SgError::DecryptionFailed`] when authentication fails.
    pub fn decrypt_last(self, ciphertext: &[u8], aad: &[u8]) -> SgResult<Vec<u8>> {
        if ciphertext.len() < TAG_LEN || ciphertext.len() > self.chunk_size + TAG_LEN {
            return Err(SgError::MalformedStream);
        }
        self.inner
            .decrypt_last(Payload {
                msg: ciphertext,
                aad,
            })
            .map_err(|_| SgError::DecryptionFailed)
    }
}

fn read_some<R: Read>(reader: &mut R, buf: &mut [u8]) -> SgResult<usize> {
    loop {
        match reader.read(buf) {
            Ok(read) => return Ok(read),
            Err(error) if error.kind() == ErrorKind::Interrupted => continue,
            Err(_) => return Err(SgError::Io),
        }
    }
}

/// Encrypts a whole reader into a writer in `chunk_size` chunks, streaming with
/// one chunk of memory. Returns the number of chunks written including the
/// final chunk.
///
/// # Errors
/// Returns the STREAM errors plus [`SgError::Io`] when reading or writing
/// fails.
pub fn stream_encrypt<R: Read, W: Write>(
    key: &SecretKey,
    nonce_prefix: &[u8; STREAM_NONCE_PREFIX_LEN],
    chunk_size: usize,
    aad: &[u8],
    reader: &mut R,
    writer: &mut W,
) -> SgResult<u64> {
    let mut encryptor = StreamEncryptor::new(key, nonce_prefix, chunk_size)?;
    let mut buffer = vec![0_u8; chunk_size + 1];
    let mut filled = 0_usize;
    let mut chunks = 0_u64;
    loop {
        let read = read_some(reader, &mut buffer[filled..])?;
        filled += read;
        if filled > chunk_size {
            let ciphertext = encryptor.encrypt_next(&buffer[..chunk_size], aad)?;
            writer.write_all(&ciphertext).map_err(|_| SgError::Io)?;
            chunks += 1;
            buffer.copy_within(chunk_size..filled, 0);
            filled -= chunk_size;
            continue;
        }
        if read == 0 {
            let ciphertext = encryptor.encrypt_last(&buffer[..filled], aad)?;
            writer.write_all(&ciphertext).map_err(|_| SgError::Io)?;
            return Ok(chunks + 1);
        }
    }
}

/// Decrypts a whole reader into a writer in `chunk_size` chunks, streaming with
/// one chunk of memory. The reader must use the same `chunk_size` that
/// encrypted it.
///
/// Chunks already decrypted are written before a later chunk fails; callers
/// that write to storage must discard the output on error (for example by
/// using a scratch file).
///
/// # Errors
/// Returns the STREAM errors plus [`SgError::Io`] when reading or writing
/// fails.
pub fn stream_decrypt<R: Read, W: Write>(
    key: &SecretKey,
    nonce_prefix: &[u8; STREAM_NONCE_PREFIX_LEN],
    chunk_size: usize,
    aad: &[u8],
    reader: &mut R,
    writer: &mut W,
) -> SgResult<()> {
    let mut decryptor = StreamDecryptor::new(key, nonce_prefix, chunk_size)?;
    let chunk_len = chunk_size + TAG_LEN;
    let mut buffer = vec![0_u8; chunk_len + 1];
    let mut filled = 0_usize;
    loop {
        let read = read_some(reader, &mut buffer[filled..])?;
        filled += read;
        if filled > chunk_len {
            let plaintext = decryptor.decrypt_next(&buffer[..chunk_len], aad)?;
            writer.write_all(&plaintext).map_err(|_| SgError::Io)?;
            buffer.copy_within(chunk_len..filled, 0);
            filled -= chunk_len;
            continue;
        }
        if read == 0 {
            let plaintext = decryptor.decrypt_last(&buffer[..filled], aad)?;
            writer.write_all(&plaintext).map_err(|_| SgError::Io)?;
            return Ok(());
        }
    }
}
