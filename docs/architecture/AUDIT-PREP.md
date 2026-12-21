# Audit preparation (P02 crypto core)

Purpose: give a cryptographer-reviewer the scope, files, invariants, commands
and open questions for the P02 core before launch (R-01 in `BLOCKERS.md`).

## 1. Scope of the review

In scope:

- `core/crates/sg-proto`: bundle, initial message, envelope, safety QR and
  Vault blob wire formats; stable error codes 1 to 26.
- `core/crates/sg-crypto`: primitive wrappers, HKDF/Argon2id/ChaCha20-Poly1305,
  identity keys, signed and post-quantum prekeys, prekey rotation, bundle
  verification, ML-KEM-768, hybrid PQXDH, Double Ratchet, header encryption,
  state serialisation, padding, safety number, recovery phrase/backup key and
  Vault key derivation.
- `core/crates/sg-testvec/tests/engine_helpers_test.rs`: fixed vectors for the
  P02-S06 helpers; existing known-answer tests for primitives, ML-KEM, PQXDH
  and ratchet KDFs.
- `core/fuzz`: cargo-fuzz targets for bundle, initial message, envelope, safety
  QR and Vault blob parsers; `tools/check-fuzz.mjs` gate step.
- `core/crates/sg-ffi`: C ABI boundary and state blobs; `apps/mobile/lib/platform/sg_crypto_bridge.dart`:
  Dart bindings and worker-isolate calls.
- `docs/architecture/PROTOCOL.md`, `THREAT_MODEL.md`, `PQ-RATCHET.md`.

Out of scope for P02: Flutter UI, gateway, backup chunk framing, group/MLS,
Vault file formats, calls and AI. The P02-S07 FFI/Android library build is
now covered.

## 2. Specification and deviations

`PROTOCOL.md` is the implementation specification. Read section 10 first; the
main deviations from blueprint 19.1 are:

1. Bundle SPK/PQSPK signatures do not cover `id` or `created_at`; OPKs are
   unsigned. Chosen to follow blueprint wording exactly (D-42); needs a
   decision on a bundle v2 signature input.
2. Optional header encryption extension and version byte `0x81`.
3. Safety number input explicitly includes a stable account identifier and
   pins 5,200 SHA-512 iterations.
4. Backup HKDF IKM is the decoded BIP-39 entropy.
5. Vault wrap and index HKDF labels are chosen in P02; only the db label is
   in the blueprint.
6. Sparse ML-KEM ratchet, sealed sender, message franking and backup chunk
   encryption are not implemented.

## 3. Key invariants to check

- No `unwrap`, `expect`, `panic!`, `todo!` or unsafe code in production crates;
  `#![forbid(unsafe_code)]` in every crate except `sg-ffi`. Every sg-ffi ABI
  call catches unwinds, checks pointers/lengths and clears output buffers on
  free.
- All parsers reject wrong magic, version, flags, lengths, duplicate skipped
  entries and trailing bytes; no panic on arbitrary bytes (fuzz targets plus
  proptests).
- Secrets zeroize on drop; no `Debug`/`Display` on secret types; no secret
  logging; temporary padded plaintext, HKDF IKM and ratchet state buffers use
  `Zeroizing` or exact-capacity output.
- PQXDH uses the exact blueprint IKM ordering and labels; ML-KEM encapsulation
  keys are validated before use; missing PQSPK is rejected.
- `accept_session` authenticates the first ratchet message before consuming
  the OPK; `accept_handshake` consumes immediately by design.
- Double Ratchet uses one key/nonce per message, binds `AD || header` as AEAD
  AD, advances state only after successful authentication, enforces 1,000 /
  2,000 skipped-key limits, and rejects replays.
- Header encryption binds the handshake AD and header plaintext under the
  derived session header key; plain header remains body AD.
- Safety numbers are symmetric and stable test vectors pass; BIP-39 checksum
  errors fail; Vault parameters are stored in the blob and enforced above the
  OWASP minimum.

## 4. Test and benchmark commands

Local commands (Rust 1.100.1; Flutter 3.50.3 if running the full gate):

```sh
cargo fmt --all -- --check
cargo clippy --workspace --all-targets -- -D warnings
cargo test --workspace
cargo deny check
node tools/check-fuzz.mjs
node tools/gate.mjs --full
```

Focused crypto commands:

```sh
cargo test -p sg-crypto --test ratchet_test
cargo test -p sg-crypto --test session_test
cargo test -p sg-crypto --test safety_test
cargo test -p sg-crypto --test recovery_test
cargo test -p sg-crypto --test vault_test
cargo test -p sg-proto --test bundle_test --test initial_test --test envelope_test --test safety_test --test vault_test
cargo test -p sg-testvec --test engine_helpers_test
cargo test --release -p sg-crypto --test helpers_bench_test -- --ignored --nocapture
cargo test -p sg-ffi
cargo test --release -p sg-ffi --test ffi_bench_test -- --ignored --nocapture
cd apps/mobile && flutter test test/platform/sg_crypto_bridge_test.dart
```

Fuzz runs (optional, needs nightly and `cargo-fuzz` 0.13.2; the default gate
only proves compilation with stable Rust):

```sh
cargo install cargo-fuzz --version 0.13.2 --locked
cd core/fuzz
cargo +nightly fuzz run bundle_decode -- -max_total_time=60
cargo +nightly fuzz run initial_message_split -- -max_total_time=60
cargo +nightly fuzz run envelope_decode -- -max_total_time=60
cargo +nightly fuzz run safety_qr_decode -- -max_total_time=60
cargo +nightly fuzz run vault_blob_decode -- -max_total_time=60
cargo +nightly fuzz run ratchet_state_decode -- -max_total_time=60
```

## 5. Recorded evidence

- `VERIFICATION.md` holds the P02-S02 to P02-S08 command rows with output
  hashes; `PERFORMANCE.md` holds host benchmark medians (no phone measurements).
- `core/fuzz/corpus/` holds one valid seed per target from the fixed fixtures.
- Fixed vectors live in `sg-crypto` known-answer tests and
  `sg-testvec/tests/engine_helpers_test.rs`.
- `node tools/gate.mjs --full` is the final green check for P02 slices. The
  FFI host library is built by the gate before Flutter tests; Android debug
  build bundles the three ABIs.

## 6. Questions for the cryptographer

1. Approve or change the bundle v2 signature coverage for SPK/PQSPK ids and
   creation times, and the handling of unsigned OPKs.
2. Review the optional header-encryption construction and whether to make it
   default on the wire.
3. Confirm safety number input (`version || identity signing key || account id`)
   and iteration count; decide whether account id format must be fixed width.
4. Confirm backup key IKM = BIP-39 entropy and Vault wrap/index HKDF labels.
5. Review `PQ-RATCHET.md`; choose a cadence and root-mixing construction before
   claiming post-quantum forward secrecy.
6. Review the ML-KEM 0.3.4 dependency status (no independent audit) and the
   four library wrappers against their upstream APIs.
