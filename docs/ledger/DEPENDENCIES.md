# DEPENDENCIES

Toolchain versions are recorded by P00 from the real machine. Every library is added here when first used: name, exact version, licence, source (pub.dev / crates.io / Maven), why, and the date you verified it exists and is maintained.

## Toolchain (filled by P00)
| Tool | Version |
|---|---|
| rustc / cargo / clippy / rustfmt | 1.100.0 / 1.100.0 / 0.1.100 / 1.11.0 (conda-forge, build sandbox) |
| cargo-deny | 0.22.1 (conda-forge) |
| PostgreSQL | 19.0 (conda-forge, native, used instead of Docker in the sandbox) |
| Redis | 8.10.3 (conda-forge, native, used instead of Docker in the sandbox) |
| node | v22.23.5 |
| git | 2.43.0 |
| Flutter / Dart / Android SDK / NDK / adb / Docker / Gradle | NOT AVAILABLE in the build sandbox (verified 25 Nov 2026); required on the owner's machine, see EXTERNAL.md |
| Rust Android targets (aarch64-linux-android, armv7-linux-androideabi, x86_64-linux-android) | NOT INSTALLED in the build sandbox |

## Libraries
| Ecosystem | Name | Version | Licence | Why | Verified |
|---|---|---|---|---|---|
| crates.io | prost | 0.14.5 | Apache-2.0 | Protobuf encoding of the envelope body in sg-common; decoder re-encodes to enforce canonical form | 25 Nov 2026 (published 10 Nov 2026). Audit status: unknown |
| crates.io | thiserror | 2.0.21 | MIT OR Apache-2.0 | Error type derive in sg-common | 25 Nov 2026 (published 23 Sep 2026). Audit status: unknown |
| crates.io | proptest | 1.12.0 | MIT OR Apache-2.0 | Property tests (dev-dependency only) | 25 Nov 2026 (published 10 Oct 2026). Audit status: unknown |

### Lockfile supply-chain record (B1, 25 Nov 2026)
- All 58 crates.io packages in Cargo.lock were checked with `node tools/check-dep-age.mjs`: every one is at least 14 days old (Prompt B hard rule 7).
- Cargo had resolved nine transitive crates that were too new; they were downgraded with `cargo update --precise`: anyhow 1.0.105 -> 1.0.104, bytes 1.12.2 -> 1.12.1, errno 0.3.15 -> 0.3.14, hashbrown 0.17.2 -> 0.17.1, prost-derive 0.14.6 -> 0.14.5, rand 0.10.4 -> 0.10.3, regex-syntax 0.8.12 -> 0.8.11, toml_edit 0.25.21 -> 0.25.19, toml_parser 1.1.7 -> 1.1.5.
- `cargo deny check` passes (advisories, bans, licences, sources). One locked crate (r-efi, Windows/UEFI only) is licensed `MIT OR Apache-2.0 OR LGPL-2.1-or-later`; Sargoshi uses it under MIT/Apache, no copyleft applies.
- Re-run `node tools/check-dep-age.mjs` after every `cargo update` or new dependency.
| crates.io | x25519-dalek | 3.0.0 | BSD-3-Clause | X25519 key agreement (RFC 7748) in sg-crypto | 25 Nov 2026 (published 6 Jul 2026). Audit status: unknown for this version |
| crates.io | ed25519-dalek | 3.0.0 | BSD-3-Clause | Ed25519 signatures (RFC 8032), strict verification | 25 Nov 2026 (published 6 Jul 2026). Audit status: unknown for this version |
| crates.io | curve25519-dalek | 5.0.0 | BSD-3-Clause | Library torsion-freeness check on Ed25519 public keys (no curve arithmetic of our own) | 25 Nov 2026 (published 6 Jul 2026). Audit status: unknown for this version |
| crates.io | chacha20poly1305 | 0.11.0 | Apache-2.0 OR MIT | ChaCha20-Poly1305 AEAD (RFC 8439) | 25 Nov 2026 (published 28 Jun 2026). An independent audit of an earlier release is known to me; coverage of this version: unknown. VERIFY |
| crates.io | hkdf | 0.13.0 | MIT OR Apache-2.0 | HKDF-SHA256 (RFC 5869) | 25 Nov 2026 (published 30 Mar 2026). Audit status: unknown |
| crates.io | sha2 | 0.11.1 | MIT OR Apache-2.0 | SHA-256 for HKDF. 0.11.2 was published on the day of checking, so 0.11.1 is pinned | 25 Nov 2026 (published 12 Oct 2026). Audit status: unknown |
| crates.io | zeroize | 1.9.1 | Apache-2.0 OR MIT | Zeroize secrets on drop. 1.9.2 was 7 days old, so 1.9.1 is pinned | 25 Nov 2026 (published 6 Oct 2026). Audit status: unknown |
| crates.io | subtle | 2.6.1 | BSD-3-Clause | Constant-time equality for secrets | 25 Nov 2026 (published 24 Jun 2024). Audit status: unknown |
| crates.io | getrandom | 0.4.3 | MIT OR Apache-2.0 | Operating system randomness (the only RNG in the core) | 25 Nov 2026 (published 17 Jun 2026). Audit status: unknown |
| crates.io | ml-kem | 0.3.4 | Apache-2.0 OR MIT | ML-KEM-768 (FIPS 203), RustCrypto implementation; see DECISIONS D-21 | 25 Nov 2026 (published 31 Oct 2026). Not independently audited as far as I know. VERIFY |

### Lockfile supply-chain record (B2, 25 Nov 2026)
- `node tools/check-dep-age.mjs`: all 97 crates.io packages in Cargo.lock are at least 14 days old. `cargo deny check` passes (advisories, bans, licences, sources).
- Versions were chosen as the newest stable release that is at least 14 days old, except sha2 and zeroize where the newest was too young (see rows above).
- These crate generations are newer than the author's own background knowledge, so no API was taken from memory: each was read from its published source and is exercised by the known-answer tests.
| crates.io | hmac | 0.13.0 | MIT OR Apache-2.0 | HMAC-SHA256 for the Double Ratchet chain key derivation (`KDF_CK`) | 25 Nov 2026 (published 29 Mar 2026). Audit status: unknown |
| crates.io | libfuzzer-sys | 0.4.13 | (MIT OR Apache-2.0) AND NCSA | libFuzzer runtime for the cargo-fuzz crate in core/fuzz (not part of any app build) | 25 Nov 2026 (published 4 Jun 2026). Audit status: unknown. NCSA is a permissive licence and is allowed in deny.toml |

### Lockfile supply-chain record (B4, 25 Nov 2026)
- `node tools/check-dep-age.mjs` now checks both lockfiles (the root workspace and `core/fuzz/Cargo.lock`): 103 distinct crates, all at least 14 days old. `cargo deny check` passes for the workspace (the gate) and for the fuzz crate (`cargo deny --manifest-path core/fuzz/Cargo.toml check`).
- The fuzz lockfile had resolved five crates that were too new and they were downgraded: anyhow 1.0.105 -> 1.0.104, bytes 1.12.2 -> 1.12.1, cc 1.12.0 -> 1.11.1, find-msvc-tools 0.1.16 -> 0.1.15, prost-derive 0.14.6 -> 0.14.5.
| crates.io | argon2 | 0.6.0 | MIT OR Apache-2.0 | Argon2id for PINs and passphrases (RustCrypto). Built with the `alloc` and `zeroize` features so its working memory is wiped | 29 Nov 2026 (published 27 Aug 2026). Audit status: unknown |
| crates.io | bip39 | 3.0.0 | CC0-1.0 | BIP-39 English word list and checksum for the 24-word recovery phrase, used for word encoding only (never for seed derivation). Built with `alloc` and `zeroize` | 29 Nov 2026 (published 17 Sep 2026). Audit status: unknown |
| crates.io | unicode-normalization | 0.1.26 | (MIT OR Apache-2.0) AND Unicode-3.0 | NFKD normalization of PINs and passphrases so the same typed text derives the same key on every phone | 29 Nov 2026 (published 16 Oct 2026). Audit status: unknown |

### Lockfile supply-chain record (B5, 29 Nov 2026)
- `node tools/check-dep-age.mjs`: 114 distinct crates across both lockfiles, all at least 14 days old; `cargo deny check` passes for the workspace and for the fuzz crate.
- `arrayvec` 0.7.9 (published 28 Nov 2026) had been resolved as a transitive dependency and was downgraded to 0.7.8.
- The tool now has a `--fix` mode (`node tools/check-dep-age.mjs --fix`) that downgrades any too-new crate to the newest compatible release that is old enough.
- The OWASP Argon2id minimum was checked against the published OWASP Password Storage Cheat Sheet on 29 Nov 2026: 19 MiB of memory, 2 iterations, 1 degree of parallelism.
- 1 Dec 2026: `cargo deny` reported RUSTSEC-2026-0620 against curve25519-dalek 5.0.0 (the version pinned above, used directly and through ed25519-dalek and x25519-dalek). Handled by DECISIONS D-38: the vulnerable backend is refused at compile time, the advisory is ignored with a removal condition, and the upgrade to 5.1.0 or later is due once that release is 14 days old (13 Dec 2026).
