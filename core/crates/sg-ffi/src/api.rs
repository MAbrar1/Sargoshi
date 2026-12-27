//! @summary C ABI boundary for the Sargoshi core: byte-buffer calls, typed error codes, catch_unwind and zeroized output freeing (SG:ENG-15).
use std::panic::{AssertUnwindSafe, catch_unwind};

use sg_proto::SgError;
use zeroize::Zeroize;

use crate::SG_OK;
use crate::state;

fn panic_safe<F: FnOnce() -> Result<(), SgError>>(work: F) -> u32 {
    match catch_unwind(AssertUnwindSafe(work)) {
        Ok(Ok(())) => SG_OK,
        Ok(Err(error)) => error.code(),
        Err(_) => SgError::InternalPanic.code(),
    }
}

unsafe fn prepare_out(out_ptr: *mut *mut u8, out_len: *mut u64) -> Result<(), SgError> {
    if out_ptr.is_null() || out_len.is_null() {
        return Err(SgError::InvalidParameters);
    }
    // SAFETY: the caller supplied valid output pointers; null was checked above.
    unsafe {
        *out_ptr = std::ptr::null_mut();
        *out_len = 0;
    }
    Ok(())
}

unsafe fn write_out(out_ptr: *mut *mut u8, out_len: *mut u64, data: &[u8]) {
    let (ptr, len) = if data.is_empty() {
        (std::ptr::null_mut(), 0_u64)
    } else {
        let boxed = data.to_vec().into_boxed_slice();
        let len = boxed.len() as u64;
        (Box::into_raw(boxed) as *mut u8, len)
    };
    // SAFETY: prepare_out checked that both output pointers are non-null.
    unsafe {
        *out_ptr = ptr;
        *out_len = len;
    }
}

unsafe fn read_input<'a>(ptr: *const u8, len: u64) -> Result<&'a [u8], SgError> {
    let len = usize::try_from(len).map_err(|_| SgError::InvalidParameters)?;
    if len == 0 {
        return Ok(&[]);
    }
    if ptr.is_null() {
        return Err(SgError::InvalidParameters);
    }
    // SAFETY: the caller guarantees ptr is valid for len bytes for this call.
    Ok(unsafe { std::slice::from_raw_parts(ptr, len) })
}

/// Frees a buffer returned by an FFI call, clearing its bytes first.
///
/// # Safety
/// `ptr` and `len` must come from an output buffer returned by an `sg_*`
/// function in this crate and must be freed only once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_free(ptr: *mut u8, len: u64) {
    if ptr.is_null() {
        return;
    }
    let Ok(count) = usize::try_from(len) else {
        return;
    };
    if count == 0 {
        return;
    }
    // SAFETY: the caller passes a pointer and length allocated by Box::into_raw
    // inside write_out; the allocation is consumed once here.
    unsafe {
        let slice_ptr = std::ptr::slice_from_raw_parts_mut(ptr, count);
        let mut boxed: Box<[u8]> = Box::from_raw(slice_ptr);
        boxed.as_mut().zeroize();
    }
}

/// Creates an identity and returns its identity secret blob and public blob.
///
/// # Safety
/// Output pointers must be valid writable pointers. Returned buffers must be
/// freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_identity_create(
    out_secret: *mut *mut u8,
    out_secret_len: *mut u64,
    out_public: *mut *mut u8,
    out_public_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe {
        prepare_out(out_secret, out_secret_len)
            .and_then(|()| prepare_out(out_public, out_public_len))
    };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        let (secret, public) = state::create_identity()?;
        // SAFETY: outputs were prepared and are non-null.
        unsafe {
            write_out(out_secret, out_secret_len, &secret);
            write_out(out_public, out_public_len, &public);
        }
        Ok(())
    })
}

/// Generates prekeys and returns the prekey secrets blob and upload bundle.
///
/// # Safety
/// Input must be a valid identity secret blob buffer. Output pointers must be
/// valid writable pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_prekeys_generate(
    identity_secret: *const u8,
    identity_secret_len: u64,
    spk_id: u32,
    opk_start_id: u32,
    opk_count: u32,
    out_secret: *mut *mut u8,
    out_secret_len: *mut u64,
    out_bundle: *mut *mut u8,
    out_bundle_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe {
        prepare_out(out_secret, out_secret_len)
            .and_then(|()| prepare_out(out_bundle, out_bundle_len))
    };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes a readable input buffer for this call.
        let identity_secret = unsafe { read_input(identity_secret, identity_secret_len) }?;
        let (secret, bundle) =
            state::prekeys_generate(identity_secret, spk_id, opk_start_id, opk_count)?;
        // SAFETY: outputs were prepared and are non-null.
        unsafe {
            write_out(out_secret, out_secret_len, &secret);
            write_out(out_bundle, out_bundle_len, &bundle);
        }
        Ok(())
    })
}

/// Starts a session and returns the initiator session blob and initial message.
///
/// # Safety
/// Inputs must be readable buffers for this call. Output pointers must be valid
/// writable pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_session_start(
    identity_secret: *const u8,
    identity_secret_len: u64,
    remote_bundle: *const u8,
    remote_bundle_len: u64,
    out_session: *mut *mut u8,
    out_session_len: *mut u64,
    out_initial: *mut *mut u8,
    out_initial_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe {
        prepare_out(out_session, out_session_len)
            .and_then(|()| prepare_out(out_initial, out_initial_len))
    };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let identity_secret = unsafe { read_input(identity_secret, identity_secret_len) }?;
        let remote_bundle = unsafe { read_input(remote_bundle, remote_bundle_len) }?;
        let (session, initial) = state::session_start(identity_secret, remote_bundle)?;
        // SAFETY: outputs were prepared and are non-null.
        unsafe {
            write_out(out_session, out_session_len, &session);
            write_out(out_initial, out_initial_len, &initial);
        }
        Ok(())
    })
}

/// Accepts an initial message and returns the responder session blob and the
/// consumed one-time prekey id list (big-endian u32 entries).
///
/// # Safety
/// Inputs must be readable buffers for this call. Output pointers must be valid
/// writable pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_session_accept(
    identity_secret: *const u8,
    identity_secret_len: u64,
    prekey_secrets: *const u8,
    prekey_secrets_len: u64,
    initial_message: *const u8,
    initial_message_len: u64,
    out_session: *mut *mut u8,
    out_session_len: *mut u64,
    out_consumed: *mut *mut u8,
    out_consumed_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe {
        prepare_out(out_session, out_session_len)
            .and_then(|()| prepare_out(out_consumed, out_consumed_len))
    };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let identity_secret = unsafe { read_input(identity_secret, identity_secret_len) }?;
        let prekey_secrets = unsafe { read_input(prekey_secrets, prekey_secrets_len) }?;
        let initial_message = unsafe { read_input(initial_message, initial_message_len) }?;
        let (session, consumed) =
            state::session_accept(identity_secret, prekey_secrets, initial_message)?;
        // SAFETY: outputs were prepared and are non-null.
        unsafe {
            write_out(out_session, out_session_len, &session);
            write_out(out_consumed, out_consumed_len, &consumed);
        }
        Ok(())
    })
}

/// Encrypts one message and returns the updated session blob and envelope.
///
/// # Safety
/// Inputs must be readable buffers for this call. Output pointers must be valid
/// writable pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_session_encrypt(
    session_blob: *const u8,
    session_blob_len: u64,
    plaintext: *const u8,
    plaintext_len: u64,
    out_session: *mut *mut u8,
    out_session_len: *mut u64,
    out_envelope: *mut *mut u8,
    out_envelope_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe {
        prepare_out(out_session, out_session_len)
            .and_then(|()| prepare_out(out_envelope, out_envelope_len))
    };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let session_blob = unsafe { read_input(session_blob, session_blob_len) }?;
        let plaintext = unsafe { read_input(plaintext, plaintext_len) }?;
        let (session, envelope) = state::session_encrypt(session_blob, plaintext)?;
        // SAFETY: outputs were prepared and are non-null.
        unsafe {
            write_out(out_session, out_session_len, &session);
            write_out(out_envelope, out_envelope_len, &envelope);
        }
        Ok(())
    })
}

/// Decrypts one message and returns the updated session blob and plaintext.
///
/// # Safety
/// Inputs must be readable buffers for this call. Output pointers must be valid
/// writable pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_session_decrypt(
    session_blob: *const u8,
    session_blob_len: u64,
    envelope: *const u8,
    envelope_len: u64,
    out_session: *mut *mut u8,
    out_session_len: *mut u64,
    out_plaintext: *mut *mut u8,
    out_plaintext_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe {
        prepare_out(out_session, out_session_len)
            .and_then(|()| prepare_out(out_plaintext, out_plaintext_len))
    };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let session_blob = unsafe { read_input(session_blob, session_blob_len) }?;
        let envelope = unsafe { read_input(envelope, envelope_len) }?;
        let (session, plaintext) = state::session_decrypt(session_blob, envelope)?;
        // SAFETY: outputs were prepared and are non-null.
        unsafe {
            write_out(out_session, out_session_len, &session);
            write_out(out_plaintext, out_plaintext_len, &plaintext);
        }
        Ok(())
    })
}

/// Computes the 60-digit safety number from two UTF-8 safety QR payloads.
///
/// # Safety
/// Inputs must be readable buffers for this call. Output pointers must be valid
/// writable pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_safety_number(
    local_party: *const u8,
    local_party_len: u64,
    remote_party: *const u8,
    remote_party_len: u64,
    out_number: *mut *mut u8,
    out_number_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_number, out_number_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let local_party = unsafe { read_input(local_party, local_party_len) }?;
        let remote_party = unsafe { read_input(remote_party, remote_party_len) }?;
        let number = state::safety_number_from_qr(local_party, remote_party)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_number, out_number_len, number.as_bytes()) };
        Ok(())
    })
}

/// Generates a 24-word recovery phrase and returns its UTF-8 bytes.
///
/// # Safety
/// Output pointers must be valid writable pointers. Returned buffers must be
/// freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_phrase_generate(
    out_phrase: *mut *mut u8,
    out_phrase_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_phrase, out_phrase_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        let phrase = state::recovery_phrase_generate()?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_phrase, out_phrase_len, phrase.as_bytes()) };
        Ok(())
    })
}

/// Returns the English BIP-39 word list as space-separated UTF-8 bytes.
///
/// # Safety
/// Output pointers must be valid writable pointers. Returned buffers must be
/// freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_wordlist(
    out_words: *mut *mut u8,
    out_words_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_words, out_words_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        let words = state::recovery_wordlist();
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_words, out_words_len, words.as_bytes()) };
        Ok(())
    })
}

/// Derives the 32-byte backup key from a UTF-8 recovery phrase.
///
/// # Safety
/// Input must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_key_from_phrase(
    phrase: *const u8,
    phrase_len: u64,
    out_key: *mut *mut u8,
    out_key_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_key, out_key_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes a readable input buffer for this call.
        let phrase = unsafe { read_input(phrase, phrase_len) }?;
        let key = state::recovery_key_from_phrase(phrase)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_key, out_key_len, &key) };
        Ok(())
    })
}

/// Encrypts one backup chunk with ChaCha20-Poly1305.
///
/// # Safety
/// Inputs must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_encrypt_chunk(
    key: *const u8,
    key_len: u64,
    nonce: *const u8,
    nonce_len: u64,
    aad: *const u8,
    aad_len: u64,
    plaintext: *const u8,
    plaintext_len: u64,
    out_ciphertext: *mut *mut u8,
    out_ciphertext_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_ciphertext, out_ciphertext_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let key = unsafe { read_input(key, key_len) }?;
        let nonce = unsafe { read_input(nonce, nonce_len) }?;
        let aad = unsafe { read_input(aad, aad_len) }?;
        let plaintext = unsafe { read_input(plaintext, plaintext_len) }?;
        let ciphertext = state::backup_encrypt_chunk(key, nonce, aad, plaintext)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_ciphertext, out_ciphertext_len, &ciphertext) };
        Ok(())
    })
}

/// Decrypts one backup chunk with ChaCha20-Poly1305.
///
/// # Safety
/// Inputs must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_decrypt_chunk(
    key: *const u8,
    key_len: u64,
    nonce: *const u8,
    nonce_len: u64,
    aad: *const u8,
    aad_len: u64,
    ciphertext: *const u8,
    ciphertext_len: u64,
    out_plaintext: *mut *mut u8,
    out_plaintext_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_plaintext, out_plaintext_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let key = unsafe { read_input(key, key_len) }?;
        let nonce = unsafe { read_input(nonce, nonce_len) }?;
        let aad = unsafe { read_input(aad, aad_len) }?;
        let ciphertext = unsafe { read_input(ciphertext, ciphertext_len) }?;
        let plaintext = state::backup_decrypt_chunk(key, nonce, aad, ciphertext)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_plaintext, out_plaintext_len, &plaintext) };
        Ok(())
    })
}

/// Derives the 32-byte Vault PIN key from a PIN and a `VaultKdfBlob`.
///
/// # Safety
/// Inputs must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_vault_key_derive(
    pin: *const u8,
    pin_len: u64,
    blob: *const u8,
    blob_len: u64,
    out_key: *mut *mut u8,
    out_key_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_key, out_key_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let pin = unsafe { read_input(pin, pin_len) }?;
        let blob = unsafe { read_input(blob, blob_len) }?;
        let key = state::vault_key_derive(pin, blob)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_key, out_key_len, &key) };
        Ok(())
    })
}

/// Signs arbitrary bytes with the device identity Ed25519 signing key.
///
/// # Safety
/// Inputs must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_sign_message(
    identity_secret: *const u8,
    identity_secret_len: u64,
    message: *const u8,
    message_len: u64,
    out_signature: *mut *mut u8,
    out_signature_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_signature, out_signature_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let identity_secret = unsafe { read_input(identity_secret, identity_secret_len) }?;
        let message = unsafe { read_input(message, message_len) }?;
        let signature = state::sign_message(identity_secret, message)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_signature, out_signature_len, &signature) };
        Ok(())
    })
}

/// Verifies an Ed25519 signature over `message` with a raw 32-byte public key.
///
/// # Safety
/// Inputs must be readable for this call. Returns `SG_OK` when the signature
/// is valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_verify_message(
    public_key: *const u8,
    public_key_len: u64,
    message: *const u8,
    message_len: u64,
    signature: *const u8,
    signature_len: u64,
) -> u32 {
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let public_key = unsafe { read_input(public_key, public_key_len) }?;
        let message = unsafe { read_input(message, message_len) }?;
        let signature = unsafe { read_input(signature, signature_len) }?;
        state::verify_message(public_key, message, signature)
    })
}

/// Returns the 32-byte signing public key from an encoded `SGKB` bundle.
///
/// # Safety
/// Input must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_bundle_signing_key(
    bundle: *const u8,
    bundle_len: u64,
    out_key: *mut *mut u8,
    out_key_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_key, out_key_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes a readable input buffer for this call.
        let bundle = unsafe { read_input(bundle, bundle_len) }?;
        let key = state::bundle_signing_key(bundle)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_key, out_key_len, &key) };
        Ok(())
    })
}

/// Creates an encrypted backup archive from plaintext under the backup key.
///
/// # Safety
/// Inputs must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_archive_create(
    key: *const u8,
    key_len: u64,
    counter: u64,
    payload: *const u8,
    payload_len: u64,
    out_archive: *mut *mut u8,
    out_archive_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_archive, out_archive_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let key = unsafe { read_input(key, key_len) }?;
        let payload = unsafe { read_input(payload, payload_len) }?;
        let archive = state::backup_archive_create(key, counter, payload)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_archive, out_archive_len, &archive) };
        Ok(())
    })
}

/// Restores an encrypted backup archive under the backup key.
///
/// # Safety
/// Inputs must be readable for this call. Output pointers must be valid writable
/// pointers. Returned buffers must be freed with [`sg_free`].
#[unsafe(no_mangle)]
pub unsafe extern "C" fn sg_backup_archive_restore(
    key: *const u8,
    key_len: u64,
    archive: *const u8,
    archive_len: u64,
    out_payload: *mut *mut u8,
    out_payload_len: *mut u64,
) -> u32 {
    // SAFETY: output pointers are validated before any write.
    let ready = unsafe { prepare_out(out_payload, out_payload_len) };
    if let Err(error) = ready {
        return error.code();
    }
    panic_safe(|| {
        // SAFETY: the caller passes readable input buffers for this call.
        let key = unsafe { read_input(key, key_len) }?;
        let archive = unsafe { read_input(archive, archive_len) }?;
        let payload = state::backup_archive_restore(key, archive)?;
        // SAFETY: the output was prepared and is non-null.
        unsafe { write_out(out_payload, out_payload_len, &payload) };
        Ok(())
    })
}
