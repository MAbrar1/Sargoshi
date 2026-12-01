//! Wrappers around maintained cryptographic crates. This crate implements no cipher, hash, KEM
//! or constant-time trick of its own (Prompt B hard rule 2). It adds three things: typed keys
//! that zeroize on drop and never print their contents, strict input validation, and the
//! streaming AEAD construction used by the vault and backup engines.
#![forbid(unsafe_code)]

// RUSTSEC-2026-0620 (DECISIONS D-38): the AVX-512 backend of curve25519-dalek 1.1.0 to 5.0.0 can
// compute wrong results for attacker-chosen points. It is only compiled in when AVX-512 target
// features or the backend cfg are set, so refuse to build Sargoshi that way. Android builds
// (aarch64, armv7) can never enable it; this guard protects x86_64 emulator and host builds,
// including `-C target-cpu=native` on a machine that has AVX-512.
#[cfg(any(
    all(target_feature = "avx512ifma", target_feature = "avx512vl"),
    curve25519_dalek_backend = "avx512",
    curve25519_dalek_backend = "unstable_avx512"
))]
compile_error!(
    "RUSTSEC-2026-0620: do not build with the AVX-512 backend of curve25519-dalek \
     (target features avx512ifma and avx512vl, or --cfg curve25519_dalek_backend=\"avx512\"). \
     Remove those flags, or upgrade curve25519-dalek to 5.1.0 or later (see DECISIONS D-38)."
);

pub mod aead;
pub mod argon;
pub mod codec;
pub mod derive;
pub mod ed25519;
pub mod error;
pub mod kdf;
pub mod kem;
pub mod mac;
pub mod padding;
pub mod recovery;
pub mod rng;
pub mod safety_number;
pub mod secret;
pub mod stream;
pub mod x25519;

pub use error::CryptoError;
pub use secret::SecretBytes;
