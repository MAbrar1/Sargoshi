# Fuzz target plan (P02-S08, extended by P02-S07)

The standalone `core/fuzz` cargo-fuzz crate covers the P02 protocol parsers. It
has six targets; the first three cover P02-S05 parsers, `safety_qr_decode`
and `vault_blob_decode` cover the P02-S06 parsers, and `ratchet_state_decode`
was added in the P02-S07 review (D-50) because the ratchet state blob is a
second parser in `sg-crypto`.

| Target | Parser entry point | Expected result on arbitrary bytes |
|---|---|---|
| `bundle_decode` | `sg_proto::bundle::bundle_decode` | `Ok` or `Err(MalformedBundle)`; never panic, never allocate from untrusted lengths |
| `initial_message_split` | `sg_proto::initial::initial_message_split` | `Ok` or `Err(MalformedInitialMessage)`; parsed header and body re-encode to the same bytes |
| `envelope_decode` | `sg_proto::envelope::envelope_decode` | `Ok` or `Err(MalformedEnvelope)`; plain and encrypted-header envelopes re-encode to the same bytes |
| `safety_qr_decode` | `sg_proto::safety::safety_qr_decode` | valid UTF-8 text either fails `MalformedSafetyQr` or re-encodes to the same payload |
| `vault_blob_decode` | `sg_proto::vault::VaultKdfBlob::decode` | `Ok` or `Err(MalformedVaultBlob)`; decoded blobs re-encode to the same bytes |
| `ratchet_state_decode` | `sg_crypto::ratchet::RatchetState::deserialize` | `Ok` or `Err(MalformedRatchetState)`; on `Ok`, plain and header-encrypted envelopes re-encode canonically |

## Crate layout

`core/fuzz` is a standalone crate, excluded from the root workspace, with its
own empty `[workspace]` table and lockfile:

```text
core/fuzz/
  Cargo.toml
  Cargo.lock
  fuzz_targets/
    bundle_decode.rs
    initial_message_split.rs
    envelope_decode.rs
    safety_qr_decode.rs
    vault_blob_decode.rs
    ratchet_state_decode.rs
  corpus/
    bundle_decode/seed-0
    initial_message_split/seed-0
    envelope_decode/seed-plain-0
    envelope_decode/seed-encrypted-header-0
    safety_qr_decode/seed-0
    vault_blob_decode/seed-0
    ratchet_state_decode/seed-0
```

- Package name: `sg-proto-fuzz`; `publish = false`; edition 2024; rust-version
  1.100. Dependencies: `libfuzzer-sys = "=0.4.13"`, `sg-proto = { path =
  "../crates/sg-proto" }` and `sg-crypto = { path = "../crates/sg-crypto" }`.
- `[[bin]]` entries for all six targets, each with `path = "fuzz_targets/<name>.rs"`,
  `test = false`, `doc = false`, `bench = false`.
- Release profile: `debug = 1`, `overflow-checks = true`,
  `debug-assertions = true`.
- Each target starts with `#![no_main]` and `#![forbid(unsafe_code)]`, imports
  `libfuzzer_sys::fuzz_target` and calls its named parser. `bundle_decode`,
  `initial_message_split`, `envelope_decode`, `safety_qr_decode`,
  `vault_blob_decode` and `ratchet_state_decode` assert canonical re-encode
  equality where applicable.
- Seed corpus files come from fixed fixtures in `sg-proto/tests` and a
  canonical 118-byte ratchet state blob. `*.log` and `core/fuzz/artifacts/` are
  ignored; corpus seeds are committed.
- The root `Cargo.toml` excludes `core/fuzz`, so clippy, tests and `cargo deny`
  for the root workspace do not build libFuzzer. `deny.toml` allows `NCSA` for
  `libfuzzer-sys`; `cargo deny` on `core/fuzz` passes.

## Gate integration

`tools/check-fuzz.mjs` runs in the normal `node tools/gate.mjs` step list:

1. Checks that `core/fuzz/Cargo.toml`, all six target files, all six `[[bin]]`
   names and each seed corpus directory exist and are non-empty.
2. Checks that each target imports `libfuzzer_sys::fuzz_target` and calls its
   exact parser, so an empty or redirected target fails.
3. Runs `cargo check --locked --manifest-path core/fuzz/Cargo.toml --bins` with
   `CARGO_TARGET_DIR=target/fuzz-check`. Stable Rust 1.100.1 compiles
   `libfuzzer-sys` targets with `cargo check`; no nightly is needed.
4. `infra/scripts/test/check-fuzz.test.mjs` proves that a missing target, a
   missing parser call, an empty corpus directory and a binary name mismatch
   are rejected, and that the live tree passes.
5. `.github/workflows/gate.yml` installs Rust 1.100.1 and `cargo-deny` 0.22.3
   before the gate step, and installs the Android Rust targets for the FFI
   build.

Running the fuzzers is not part of the default gate because it takes unbounded
time; there is no scheduled workflow yet. The manual nightly commands are in
`AUDIT-PREP.md` (`cargo +nightly fuzz run <target> -- -max_total_time=60` for
each target). The gate proves compile and corpus presence only; a nightly fuzz
run has not been executed in this environment.
