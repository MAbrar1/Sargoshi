<!-- @summary Shared Rust crypto and protocol workspace root; crates start in P02. -->
# core
Shared Rust workspace for Sargoshi crypto and protocol crates (`sg-*`).
Crates go under `core/crates/` from P02; workspace manifests `Cargo.toml` and `rust-toolchain.toml` arrive in P02.
Only `sg-ffi` may contain `unsafe`; every other crate forbids it. `core/fuzz` is a standalone cargo-fuzz crate, excluded from the root workspace. No app UI or gateway code belongs here.
