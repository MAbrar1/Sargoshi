# Fuzz target plan for P02-S08

This plan now lands the fuzz targets for the protocol parsers in P02-S08. The
first three targets cover P02-S05 parsers; `safety_qr_decode` and
`vault_blob_decode` cover the P02-S06 parsers as its acceptance requires.

| Target | Parser entry point | Expected result on arbitrary bytes |
|---|---|---|
| `bundle_decode` | `sg_proto::bundle::bundle_decode` | `Ok` or `Err(MalformedBundle)`; never panic, never allocate from untrusted lengths |
| `initial_message_split` | `sg_proto::initial::initial_message_split` | `Ok` or `Err(MalformedInitialMessage)`; parsed header and body re-encode to the same bytes |
| `envelope_decode` | `sg_proto::envelope::envelope_decode` | `Ok` or `Err(MalformedEnvelope)`; plain and encrypted-header envelopes re-encode to the same bytes |
| `safety_qr_decode` | `sg_proto::safety::safety_qr_decode` | valid UTF-8 text either fails `MalformedSafetyQr` or re-encodes to the same payload |
| `vault_blob_decode` | `sg_proto::vault::VaultKdfBlob::decode` | `Ok` or `Err(MalformedVaultBlob)`; decoded blobs re-encode to the same bytes |

## Exact crate layout

P02-S08 will add a standalone cargo-fuzz crate, not a root workspace member:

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
  corpus/
    bundle_decode/seed-0
    initial_message_split/seed-0
    envelope_decode/seed-plain-0
    envelope_decode/seed-encrypted-header-0
    safety_qr_decode/seed-0
    vault_blob_decode/seed-0
```

- `core/fuzz/Cargo.toml` has its own empty `[workspace]` table so the root
  workspace, `Cargo.lock`, clippy and `cargo deny` do not build libFuzzer into
  the app or test targets. The root `Cargo.toml` gets
  `exclude = ["core/fuzz"]` for clarity.
- Package name: `sg-proto-fuzz`; `publish = false`; edition 2024; rust-version
  1.100. Dependencies: `libfuzzer-sys = "=0.4.13"` (checked 2026-12-20:
  released 2026-06-04, licence `(MIT OR Apache-2.0) AND NCSA`) and
  `sg-proto = { path = "../crates/sg-proto" }`.
- `[[bin]]` entries for all five targets, each with `path = "fuzz_targets/<name>.rs"`,
  `test = false`, `doc = false`, `bench = false`.
- Release profile: `debug = 1`, `overflow-checks = true`,
  `debug-assertions = true`.
- Each target file starts with `#![no_main]`, `#![forbid(unsafe_code)]`,
  imports `libfuzzer_sys::fuzz_target`, and calls only its named `sg-proto`
  parser. `initial_message_split` and `envelope_decode` also assert the
  canonical re-encode equality on `Ok` so a framing drift is a fuzz finding.
- Corpus seeds are generated from the fixed fixtures in
  `sg-proto/tests/{bundle,initial,envelope}_test.rs`: a valid bundle without
  and with PQ/OPK blocks, valid initial messages without and with an OPK id,
  a valid plain-header envelope and a valid encrypted-header envelope.
  `*.log` and `core/fuzz/artifacts/` are ignored; corpus seeds are committed.

## Tree and supply-chain integration

P02-S08 makes these changes in the same commit as the fuzz crate:

1. `tools/tree-spec.json`: add `"fuzz"` to `allowedChildren.core` and add
   `core/fuzz` as a required directory from phase P02.
2. `ARCHITECTURE.md`: add the required-path row for `core/fuzz` (purpose:
   cargo-fuzz targets for bundle, initial message and envelope parsing, only
   from P02-S08) and list `fuzz` under `core/`.
3. `DECISIONS.md`: record the choice of a separate excluded cargo-fuzz crate
   and the gate step (this plan is the input; D-45 records the design).
4. `DEPENDENCIES.md`: add `cargo-fuzz` 0.13.2 (build-time tool, MIT OR
   Apache-2.0, released 2026-06-09) and `libfuzzer-sys` 0.4.13 (fuzz-only,
   `(MIT OR Apache-2.0) AND NCSA`, released 2026-06-04) before pinning.
5. `deny.toml`: allow `NCSA` in the licence list, because
   `libfuzzer-sys` carries it. The root `cargo deny check` still checks the
   root workspace only.

## Gate integration

Add `tools/check-fuzz.mjs` and run it from the normal `node tools/gate.mjs`
step list, not only from `--full`, so `node tools/gate.mjs` proves the fuzz
targets compile on every change:

1. Check that `core/fuzz/Cargo.toml`, the three target files, the three
   `[[bin]]` names and the seed corpus directories exist and are non-empty.
2. Check that each target text imports `libfuzzer_sys::fuzz_target` and calls
   its exact parser (`bundle_decode`, `initial_message_split`,
   `envelope_decode`), so an empty or redirected target fails.
3. Run `cargo check --manifest-path core/fuzz/Cargo.toml --bins` with
   `CARGO_TARGET_DIR=target/fuzz-check`. Stable Rust 1.100.1 compiles
   `libfuzzer-sys` targets with `cargo check`; no nightly is needed for this
   compile proof.
4. `tools/gate.mjs` adds the step `['fuzz targets', 'node', ['tools/check-fuzz.mjs'], '.']`
   after the registry/generator checks. Local and CI runs need `cargo` on
   `PATH`; add a Rust 1.100.1 setup step to `.github/workflows/gate.yml`
   before the gate step (and install `cargo-deny` 0.22.3 for the existing
   `--full` cargo deny step). P02-S08 records this workflow update.
5. Add `infra/scripts/test/check-fuzz.test.mjs` to prove that a missing
   target, a missing parser call, an empty corpus directory and a binary name
   mismatch are rejected, and that the live tree passes.
6. Running the fuzzers is not part of the default gate because it takes
   unbounded time. P02-S08 adds an optional scheduled workflow using
   `cargo +nightly fuzz run <target> -- -max_total_time=60` for each target;
   the gate only proves compile and corpus presence.
