# AUDIT PREPARATION

Status: milestones B1, B2, B3, B4 and B5. For the independent cryptographer review required before public launch (risk R-01, EXTERNAL.md).

## Scope today
`core/crates/sg-common` (constants, version check, error codes, canonical header and envelope), `core/crates/sg-crypto` (wrappers for X25519, Ed25519, HKDF-SHA256, ChaCha20-Poly1305, ML-KEM-768 and the streaming AEAD) `core/crates/sg-handshake` (identity, prekeys, bundles, initial header, hybrid handshake), `core/crates/sg-ratchet` (Double Ratchet, session state blob, post-quantum hook seam), `core/fuzz` (libFuzzer targets) and `core/crates/sg-testvectors` (known-answer and specification conformance tests). No primitive is written by the project; the original constructions are the streaming AEAD (PROTOCOL.md 6.1), the composition of primitives in the handshake (PROTOCOL.md 7.4) and the Double Ratchet composition (PROTOCOL.md 8).

## How to reproduce the evidence
Fuzzing needs no special setup on a stable toolchain; the exact verified commands are in docs/runbooks/LOCAL-DEV.md.
`node tools/gen-vectors.mjs --check --online` (re-downloads upstream vectors and compares byte for byte), `cargo test --workspace`, `cargo clippy --workspace --all-targets -- -D warnings`, `cargo deny check`, `node tools/check-dep-age.mjs`, `node tools/gate.mjs --full`.

## Dependencies in scope
See docs/ledger/DEPENDENCIES.md (versions, licences, audit status, 97-crate lockfile record). Independent audit status of the crypto crates is unknown for the pinned versions.

## Open items marked VERIFY
- Resolved on 29 Nov 2026: the Argon2id minimum (19 MiB, 2 iterations, 1 lane) was checked against the published OWASP Password Storage Cheat Sheet. Still open: real parameters must be benchmarked on a phone (EXTERNAL.md).
- Licence terms of the two new vector sources (P-H-C Argon2 reference implementation, trezor python-mnemonic); see vectors/SOURCES.md.
- Independent audit status of every crypto crate version pinned (DEPENDENCIES.md); the chacha20poly1305 audit coverage for 0.11.
- Licence terms of the NIST ACVP-Server repository (vectors/SOURCES.md).
- Constant-time behaviour of the pinned crates on the target Android CPUs (not measured).

## Questions for the reviewer (growing list)
1. Is a 128 KiB envelope limit appropriate, and should field 15 stay rejected-when-set in version 1?
2. Is the fixed 41-byte header preferable to a length-prefixed encoding for associated data?
3. Which rekey cadence in PQ-RATCHET.md do you recommend?
4. Streaming AEAD (PROTOCOL.md 6.1): is deriving a per-stream key from a random stream id plus a counter nonce sound, and is the associated-data layout complete?
5. Is the Ed25519 policy (strict verification plus a prime-order-subgroup requirement on public keys) right for identity and prekey signatures?
6. RustCrypto `ml-kem` 0.3.4 versus `libcrux-ml-kem` for ML-KEM-768; is seed-only storage of the secret key acceptable?
7. Is the `deterministic-kat` feature isolation (off in app builds) sufficient?
8. Handshake (PROTOCOL.md 7.4): the associated data contains the DH identity keys and the post-quantum prekey but not the Ed25519 signing keys; is that sufficient, and is the key schedule input order sound?
9. Is a single reusable post-quantum prekey with scheduled rotation acceptable, and what rotation interval do you recommend?
10. Is the replay design (bounded memory of ephemeral keys plus prekey rotation) adequate?
16. Safety number (PROTOCOL.md 9.1): is re-binding the identity key in every iteration, truncating each side to 30 bytes (about 99.6 bits per side as digits), and using the Ed25519 identity key as the bound identity sound, and is the digit encoding (5-byte chunks mod 100,000) acceptable?
17. Backup key (PROTOCOL.md 9.4): is `HKDF(empty salt, entropy || Argon2id(passphrase))` with one label for the with-passphrase and without-passphrase cases sound, and should the Argon2id salt be stored in the backup header (as designed)?
18. Argon2id policy (PROTOCOL.md 9.5): floor, ceiling, NFKD normalization and the PIN and passphrase length rules.
19. Recovery phrase: using the `bip39` crate for the word list and checksum only, with the 32 entropy bytes as the key input and never the BIP-39 seed.
12. Ratchet (PROTOCOL.md 8.1): is the message key and nonce derivation (HKDF from an HMAC-derived seed, nonce from the same expansion, associated data `AD || header`) sound, and is it acceptable that headers are not encrypted?
13. Is the transactional decryption (work on copies, commit after authentication) complete, and are the header sanity rules of DECISIONS D-30 too strict or too lax?
14. Skipped-key policy (DECISIONS D-29): is reject-beyond-the-limit plus an explicit app-triggered discard the right availability and forward-secrecy trade-off?
15. Fuzzing: please run the six targets in `core/fuzz` as a long campaign with a nightly toolchain, cargo-fuzz and AddressSanitizer. So far they have only had a smoke run (about 25.7 million executions, stable toolchain, no sanitizer).
20. RUSTSEC-2026-0620 (DECISIONS D-38): is refusing the AVX-512 backend at compile time, with the advisory ignored until curve25519-dalek 5.1.0 is old enough to adopt, an acceptable handling? VERIFY: upgrade the dalek crates and remove the ignore on or after 13 Dec 2026.
11. VERIFY: compare this handshake with Signal's published PQXDH specification line by line and list every difference (the author recalls identity-key, KEM-parameter and info-string differences but has not rechecked the current text).
