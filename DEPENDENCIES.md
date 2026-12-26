# DEPENDENCIES

Toolchain versions are recorded by P00 from the real machine. Every library is added here when first used: name, exact version, licence, source (pub.dev / crates.io / Maven), why, and the date you verified it exists and is maintained.

## Toolchain (filled by P00)
Checked on the build machine (Ubuntu 24.04.5 LTS x86_64) on 2026-12-18. Installed per user under `$HOME/toolchains`, `$HOME/Android/Sdk`, `$HOME/.cargo`, `$HOME/.rustup`; environment file: `$HOME/.sargoshi-env.sh`. Install steps and real notes: `docs/runbooks/LOCAL-DEV.md`.

| Tool | Version |
|---|---|
| Node.js | 24.22.1 |
| npm | 11.19.1 |
| Git | 2.43.0 |
| curl | 8.5.0 |
| unzip | 6.00 |
| Flutter | 3.50.3 stable (framework revision 493b58a7f9, engine revision 9512202666) |
| Dart | 3.14.3 stable (ships with Flutter 3.50.3; DevTools 2.61.0) |
| Java (JDK) | Eclipse Temurin 17.0.21.1+2 LTS (`openjdk version "17.0.21.1" 2026-11-17`, `javac 17.0.21.1`) |
| Gradle | Not installed globally; `apps/mobile` uses the Flutter-generated wrapper: Gradle 9.5.0 (`gradle-wrapper.properties`), Android Gradle plugin 9.3.1, Kotlin Gradle plugin 2.4.20 (verified by a real `flutter build apk --debug` on 2026-12-18) |
| rustc | 1.100.1 (20ddd0171 2026-11-25); pinned in `rust-toolchain.toml` as channel `1.100.1` with rustfmt and clippy, installed by rustup 1.29.4 on 2026-12-20 |
| Cargo | 1.100.1 (3acc79c0c 2026-11-05); Rust 1.100.1 release, CLI version as printed by `cargo --version` |
| rustup | 1.29.4 (373310ae7 2026-12-15) |
| Rust Android targets | aarch64-linux-android, armv7-linux-androideabi, x86_64-linux-android, i686-linux-android (plus x86_64-unknown-linux-gnu host) |
| Android SDK (`ANDROID_HOME`) | `$HOME/Android/Sdk`: cmdline-tools 24.0.0 (`sdkmanager 1.1.17205650 (Android CLI)`), platform-tools 37.0.3 (`adb 1.0.41`), platforms;android-36 (rev 2), build-tools;36.0.0, ndk;27.3.13750724 (r27d, 2.0 GB, 8675 files), emulator 37.3.10.0 (build_id 16970787) |
| Emulator or Android phone | Emulator 37.3.10.0 installed and runs (`emulator -version`; needs local X11/pulse libraries in `$HOME/.local/lib/x11`). No `/dev/kvm`, so an AVD cannot boot on this VM; no AVD created and no phone attached (`adb devices` empty). A physical phone can be attached on the owner's machine. |

## Libraries
| Ecosystem | Name | Version | Licence | Why | Verified |
|---|---|---|---|---|---|
| pub.dev | material_ui | 1.14.0 | BSD-3-Clause | Official Flutter Material UI library used by the generated Flutter 3.50 app shell (MaterialApp, ThemeData, ColorScheme) | 2026-12-18 on pub.dev (requires Dart ^3.13.0, Flutter >=3.47.0) |
| pub.dev | flutter_lints | 6.0.0 | BSD-3-Clause | Recommended Flutter/Dart lint set used by `flutter analyze --fatal-infos` | 2026-12-18 on pub.dev (requires Dart ^3.8.0) |
| pub.dev | flutter_svg | 2.6.0 | MIT | Draws the bundled SVG logo kit (`assets/brand/`) through `SvgPicture.asset`; transitive packages (http, vector_graphics, vector_graphics_codec, vector_graphics_compiler, xml, path_parsing, petitparser, cli_util, args, ffi, web, typed_data) are pinned in `pubspec.lock` | 2026-12-19 on pub.dev (requires Dart ^3.12.0, Flutter >=3.44.0) |
| Flutter SDK | flutter_localizations | SDK bundled with Flutter 3.50.3 | BSD-3-Clause (Flutter) | Material, widgets and Cupertino localisations for the English and Urdu ARB delegates | 2026-12-19 with Flutter 3.50.3 |
| pub.dev | intl | 0.20.3 | BSD-3-Clause | Number formatting and locale data for `SgNumbers` (was already a transitive package in `pubspec.lock`) | 2026-12-19 on pub.dev (requires Dart ^3.9.0) |
| pub.dev | flutter_riverpod | 3.5.0 | MIT | Single provider scope for device tier, tier override and Lite UI mode (D-31); brings riverpod 3.5.0, state_notifier 1.0.0, uuid 4.7.0, fixnum 1.1.1 and crypto 3.0.8, all pinned in `pubspec.lock` | 2026-12-19 on pub.dev (requires Dart ^3.12.0, Flutter >=3.0.0) |
| pub.dev | ffi | 2.2.0 | BSD-3-Clause | Direct dependency of `apps/mobile/pubspec.yaml` for `calloc` C memory allocation in `sg_crypto_bridge.dart`; was already pinned transitively through `flutter_svg` 2.6.0, version unchanged | 2026-12-21 with `flutter pub get`; `pubspec.lock` keeps 2.2.0 and `flutter analyze` passes |
| pub.dev | drift | 2.36.0 | MIT | Reactive SQLite/ORM layer for the encrypted local database (`SgDatabase`, schema v2, migrations, transaction outbox writes); brings `drift` transitive packages pinned in `pubspec.lock` | 2026-12-23 with `flutter pub get` and `dart run build_runner build`; `flutter analyze` passes |
| pub.dev | sqlite3 | 3.9.3 | MIT | Dart FFI binding and native-asset build hook for SQLite; `hooks.user_defines.sqlite3.source: sqlcipher` builds/loads SQLCipher 4.21.0 community (BSD-style licence) on the host and Android; `PRAGMA cipher_version` verified on host | 2026-12-23 with `flutter test` (`cipherVersion` -> `4.21.0 community`); hook cache under `.dart_tool/hooks_runner` |
| pub.dev | path_provider | 2.1.7 | BSD-3-Clause | Application support directory for the database, key file fallback and snapshot folder | 2026-12-23 with `flutter pub get`; `flutter analyze` passes |
| pub.dev | qr | 4.0.1 | BSD-3-Clause | QR code generation for the share card payload `https://sargoshi.app/u/<username>` (SG:ACC-22, SCR-202); requires Dart SDK ^3.13.0 and has no transitive dependencies beyond `meta` | 2026-12-25 with `flutter pub get`; `flutter analyze --fatal-infos` passes |
| pub.dev | drift_dev (dev) | 2.36.0 | MIT | Code generator for `lib/data/sg_database.g.dart` | 2026-12-23 with `dart run build_runner build --force-jit --build-filter="lib/data/sg_database.g.dart"` |
| pub.dev | build_runner (dev) | 2.17.2 | BSD-3-Clause | Runs `drift_dev` code generation | 2026-12-23 with `flutter pub get`; generated file committed |
| crates.io | webauthn-rs | 0.6.3 (=0.6.3) | MPL-2.0 | Server-side WebAuthn registration and assertion verification for passkeys and security keys (ACC-07, ACC-20, D-82); brings webauthn-rs-core 0.6.3 and webauthn-rs-proto 0.6.3 pinned in `Cargo.lock`; MPL-2.0 added to `deny.toml` license allow list | 2026-12-26 with `cargo fetch` and `cargo test -p sg-gateway --lib passkeys`; maintained by Kanidm, requires Rust 1.89+ |
| Maven (dl.google.com) | play-services-auth-api-phone | 18.3.1 | Android SDK License (Google) | Android SMS Retriever API (`SmsRetrieverClient`, `SMS_RETRIEVED_ACTION`) for one-time-code auto-fill without SMS permission (ACC-01); brings pinned transitive play-services-base 18.5.0, play-services-basement 18.9.0, play-services-tasks 18.2.0 | 2026-12-25 on `https://dl.google.com/android/maven2/com/google/android/gms/play-services-auth-api-phone/18.3.1/` (POM and AAR listed; group metadata lastUpdated 2026-07-07, over 14 days old); used by `apps/mobile/android/app/build.gradle.kts` |


## Rust supply-chain tooling

P02-S01 pinned no external crate (local path crates only). Every crate added later is checked with `cargo info` and recorded here before it is pinned (D-38).

| Tool | Version | Licence | Source | Audit status | Released | Why | Verified |
|---|---|---|---|---|---|---|---|
| cargo-deny | 0.22.3 | MIT OR Apache-2.0 | crates.io (verified with `cargo info cargo-deny --verbose`); official GitHub release tarball `cargo-deny-0.22.3-x86_64-unknown-linux-musl.tar.gz`, sha256 `f035cdae94653ba549241b4ef9e442b35649e9f7f5c1ee462381571763a9ff8c`, installed to `$HOME/.cargo/bin/cargo-deny` | Build-time tool only (not linked into the app); no independent audit found in the release notes; used for the `cargo deny check` supply-chain gate | 2026-12-03 (17 days old on 2026-12-20, meets the 14-day rule) | Licence, ban, advisory and source checks in the gate (`deny.toml`) | 2026-12-20 on crates.io and the official GitHub release page; `cargo deny --version` prints `cargo-deny 0.22.3` |

## Bundled fonts and icon assets

All fonts are open licence. Static TTF instances were generated from the official Google Fonts variable fonts on 2026-12-19 with fontTools `varLib.instancer` (`updateFontNames=True`, or False when the upstream STAT table lacks the requested weight) and copied into `apps/mobile/assets/fonts/` with their `OFL.txt` files in `assets/fonts/licenses/`.

| Asset | Family / weight | Source | Licence |
|---|---|---|---|
| Plus Jakarta Sans 600/700/800 | `PlusJakartaSans` | `google/fonts/ofl/plusjakartasans/PlusJakartaSans[wght].ttf` | SIL OFL 1.1 |
| Inter 400/600 (opsz 14) | `Inter` | `google/fonts/ofl/inter/Inter[opsz,wght].ttf` | SIL OFL 1.1 |
| JetBrains Mono 600 | `JetBrainsMono` | `google/fonts/ofl/jetbrainsmono/JetBrainsMono[wght].ttf` | SIL OFL 1.1 |
| Noto Naskh Arabic 400 | `NotoNaskhArabic` | `google/fonts/ofl/notonaskharabic/NotoNaskhArabic[wght].ttf` | SIL OFL 1.1 |
| Noto Nastaliq Urdu 400/700 (optional pack, not bundled) | `NotoNastaliqUrdu` | `google/fonts/ofl/notonastaliqurdu/NotoNastaliqUrdu[wght].ttf` | SIL OFL 1.1 |
| Phosphor Regular/Fill/Duotone TTF | `PhosphorRegular`, `PhosphorFill`, `PhosphorDuotone` | `phosphor_flutter` 2.1.0 package fonts (from `@phosphor-icons/core`) | MIT |

## CI actions
Checked on GitHub on 2026-12-18 and tag refs re-checked with `git ls-remote` on 2026-12-19. The workflow pins Flutter 3.50.3, JDK 17, Android SDK 36 and NDK 27.3.13750724 to match the local toolchain. `tools/check-workflows.mjs` checks the workflow locally.

| Action | Ref | Why |
|---|---|---|
| actions/checkout | v4 | Checkout the repository (already used by P00) |
| actions/setup-node | v4 | Node.js 20 for the gate and tooling tests (already used by P00) |
| actions/setup-java | v6 | Temurin JDK 17 for Gradle |
| subosito/flutter-action | v2 (latest release v2.24.0) | Install Flutter 3.50.3 stable with pub cache |
| android-actions/setup-android | v4 | Install Android command-line tools and accept licences; then `sdkmanager` installs platform 36, build-tools 36.0.0 and NDK 27.3.13750724 |

## Rust crates pinned in P02-S02 (SG:ENG-10)

`cargo info <name>@<version>` and the crates.io API were checked on 2026-12-20 before pinning. Every direct crate is a maintained RustCrypto or dalek-cryptography crate. Audit status states only what public sources confirm; "no public independent audit found" is not a claim that the code is unaudited. Transitive dependencies are pinned in `Cargo.lock`; notable transitive crates are `aead` 0.6.1 (MIT OR Apache-2.0), `curve25519-dalek` 5.1.0 (BSD-3-Clause), `subtle` 2.6.1 (BSD-3-Clause), `hmac` 0.13.0, `hmac`-based `hkdf`, `chacha20` 0.10.2, `poly1305` 0.9.1, `cipher` 0.5.2, `digest` 0.11.3, `blake2` 0.11.0, `signature` 3.0.0, `ed25519` 3.0.0 and the proc-macro crate `unicode-ident` 1.0.27 (`(MIT OR Apache-2.0) AND Unicode-3.0`). `deny.toml` allows MIT, Apache-2.0, BSD-3-Clause and Unicode-3.0.

| Crate | Version | Licence | Released (age on 2026-12-20) | Audit status | Why | Verified |
|---|---|---|---|---|---|---|
| aead-stream | 0.6.0 | Apache-2.0 OR MIT | 2026-06-28 (175 days) | No public independent audit found; extracted from `aead` 0.6 into a separate RustCrypto/AEADs crate, so the 2020 NCC Group review does not cover it | STREAM online AEAD construction for Vault and backup files (`StreamBE32` nonce layout) | 2026-12-20 with `cargo info aead-stream` and crates.io; repository RustCrypto/AEADs |
| argon2 | 0.6.0 | MIT OR Apache-2.0 | 2026-08-27 (115 days) | No public independent audit found | Argon2id v1.3 key derivation with stored parameters | 2026-12-20 with `cargo info argon2@0.6.0` and crates.io |
| chacha20poly1305 | 0.11.0 | Apache-2.0 OR MIT | 2026-06-28 (175 days) | One public NCC Group review (February 2020, funded by MobileCoin) of earlier RustCrypto AES-GCM and ChaCha20-Poly1305 versions, no significant findings; no audit of 0.11.0 is known | ChaCha20-Poly1305 one-shot AEAD and STREAM chunk cipher | 2026-12-20 with `cargo info chacha20poly1305@0.11.0` and crates.io; 0.11.0 removed the old `stream` feature, so STREAM comes from `aead-stream` |
| ed25519-dalek | 3.0.0 | BSD-3-Clause | 2026-07-06 (167 days) | Quarkslab reviewed dalek libraries in 2019 (curve25519-dalek 1.2.1; brief look at ed25519-dalek 1.0.0-pre.1); no audit of 3.0.0 or curve25519-dalek 5.x is known | Ed25519 signing and strict verification | 2026-12-20 with `cargo info ed25519-dalek@3.0.0` and crates.io |
| hkdf | 0.13.0 | MIT OR Apache-2.0 | 2026-03-30 (265 days) | No public independent audit found | HKDF-SHA256 extraction and expansion (RFC 5869) | 2026-12-20 with `cargo info hkdf@0.13.0` and crates.io |
| proptest | 1.12.0 (dev-dependency only) | MIT OR Apache-2.0 | 2026-10-10 (71 days) | Unknown; test-only crate, not linked into the app | Property tests for STREAM reordering, truncation, tampering and AEAD round trips | 2026-12-20 with `cargo info proptest@1.12.0` and crates.io |
| sha2 | 0.11.3 | MIT OR Apache-2.0 | 2026-11-30 (20 days) | No public independent audit found | SHA-256 for HKDF and Ed25519 internals | 2026-12-20 with `cargo info sha2@0.11.3` and crates.io; meets the 14-day rule |
| x25519-dalek | 3.0.0 | BSD-3-Clause | 2026-07-06 (167 days) | Quarkslab reviewed dalek libraries in 2019 (curve25519-dalek 1.2.1; brief look at x25519-dalek 0.5.2); no audit of 3.0.0 or curve25519-dalek 5.x is known | X25519 key agreement with low-order point rejection | 2026-12-20 with `cargo info x25519-dalek@3.0.0` and crates.io |
| zeroize | 1.9.2 | Apache-2.0 OR MIT | 2026-11-17 (33 days) | No public independent audit found | Zeroizing `SecretKey` on drop and explicit zeroize | 2026-12-20 with `cargo info zeroize@1.9.2` and crates.io; derive feature enabled |

## Rust crate added in P02-S03 (SG:ENG-11)

`getrandom` is the only new direct crate. `cargo info getrandom@0.4.3` and the crates.io API were checked on 2026-12-20 before pinning. Version 0.4.4 was released on 2026-12-07 and was only 13 days old on 2026-12-20, so it fails the 14-day rule; 0.4.3 is pinned instead and satisfies the `^0.4.0` requirement of the dev-dependency tree. `proptest` 1.12.0 is now also a dev-dependency of `sg-proto` (already recorded above). `deny.toml` needs no new licence: `getrandom` is MIT OR Apache-2.0, both already allowed.

| Crate | Version | Licence | Released (age on 2026-12-20) | Audit status | Why | Verified |
|---|---|---|---|---|---|---|
| getrandom | 0.4.3 | MIT OR Apache-2.0 | 2026-06-17 (186 days) | No public independent audit found; maintained by the rust-random project | Operating system random bytes for identity, signed prekey and one-time prekey generation | 2026-12-20 with `cargo info getrandom@0.4.3` and crates.io; repository rust-random/getrandom; `cargo deny check` passes |

## Rust crate added in P02-S04 (SG:ENG-12)

`ml-kem` is the only new direct crate. `cargo info ml-kem@0.3.4` and the crates.io API were checked on 2026-12-20 before pinning. Version 0.3.8 was released on 2026-12-12 and was only 8 days old on 2026-12-20 (0.3.5 to 0.3.7 are also under 14 days), so it fails the 14-day rule; 0.3.4 was released on 2026-10-31 and is 50 days old. The other blueprint candidate, `libcrux-ml-kem`, has latest 0.0.13 released 2026-12-09 (11 days old, also fails the rule) and is pre-1.0, so RustCrypto `ml-kem` 0.3.4 is the pick: pure Rust FIPS 203 final, stable 0.3 line, same RustCrypto family as the other primitives, and no extra RNG dependency. The `ml-kem` README says the implementation has never been independently audited; this is recorded as a launch risk (R-01) and must be reviewed by a qualified cryptographer. The `zeroize` feature is enabled so the decapsulation key clears on drop, and the `hazmat` feature is enabled only for `encapsulate_deterministic`, which this workspace calls with 32 bytes from the pinned `getrandom` 0.4.3 so a random-source failure maps to `RandomnessUnavailable` and the NIST vectors can be checked deterministically. `cargo deny check` passes with `deny.toml` unchanged: `ml-kem` and every new transitive crate are Apache-2.0 OR MIT, both already allowed. The new transitive crates added to `Cargo.lock` are `module-lattice` 0.2.7, `kem` 0.3.0, `sha3` 0.12.0, `shake` 0.1.0, `keccak` 0.2.4, `sponge-cursor` 0.1.0, `hybrid-array` 0.4.16 (already present, one version only), `pkcs8` 0.11.0, `spki` 0.8.1, `der` 0.8.3 and `const-oid` 0.10.3; every one is MIT OR Apache-2.0.

| Crate | Version | Licence | Released (age on 2026-12-20) | Audit status | Why | Verified |
|---|---|---|---|---|---|---|
| ml-kem | 0.3.4 | Apache-2.0 OR MIT | 2026-10-31 (50 days) | No public independent audit found; the crate README states the implementation has never been independently audited; maintained by the RustCrypto KEMs project | ML-KEM-768 (FIPS 203) key generation, encapsulation and decapsulation for the hybrid handshake | 2026-12-20 with `cargo info ml-kem@0.3.4` and crates.io; repository RustCrypto/KEMs; `zeroize` and `hazmat` features; `cargo deny check` passes (new transitive crates are MIT/Apache-2.0; `deny.toml` unchanged) |

## Rust crate change in P02-S05 (SG:ENG-13)

`hmac` 0.13.0 was already present as a transitive crate in `Cargo.lock` (recorded above in the P02-S02 section) and is now a direct dependency of `sg-crypto` for `KDF_CK` (`HMAC-SHA256(chain_key, 0x01)` and `HMAC-SHA256(chain_key, 0x02)`). `cargo info hmac@0.13.0` and the crates.io API were checked on 2026-12-20: licence MIT OR Apache-2.0, released 2026-03-30 (265 days old), no public independent audit found. No new crate version or licence was added and `deny.toml` is unchanged.

The P02-S08 fuzz tools are only planned in `docs/architecture/FUZZ-PLAN.md` and are not pinned yet: P02-S08 must record `libfuzzer-sys` 0.4.13 and `cargo-fuzz` 0.13.2 in this file before pinning them.

## Rust crate added in P02-S06 (SG:ENG-14)

`bip39` 3.0.0 is added as a direct dependency of `sg-crypto` for English BIP-39 word-list encoding and checksum validation only; key derivation uses the workspace `hkdf` wrapper with the decoded entropy. `cargo info bip39@3.0.0` and the crates.io API were checked on 2026-12-20: licence CC0-1.0, released 2026-09-17 (94 days old), no public independent audit found, maintained by rust-bitcoin. Default features are off; features `alloc` and `zeroize` are enabled, so no `std`, `serde` or `rand` feature is pulled in. `deny.toml` adds `CC0-1.0`; all other licences were already allowed. The new transitive crates added to `Cargo.lock` are all older than 14 days and all checked on 2026-12-20: `arrayvec` 0.7.9 (2026-11-28, 22 days, MIT OR Apache-2.0), `bitcoin_hashes` 0.14.101 (2026-06-24, 179 days, CC0-1.0), `hex-conservative` 0.2.3 (2026-09-01, 110 days, CC0-1.0), `tinyvec` 1.13.3 (2026-09-13, 98 days, Zlib OR Apache-2.0 OR MIT), `unicode-ident` 1.0.27 (2026-10-12, 69 days, (MIT OR Apache-2.0) AND Unicode-3.0), `unicode-normalization` 0.1.26 (2026-10-16, 65 days, (MIT OR Apache-2.0) AND Unicode-3.0); `zeroize` 1.9.2 and `zeroize_derive` 1.5.0 were already in the tree. `cargo deny check` passes.

| Crate | Version | Licence | Released (age on 2026-12-20) | Audit status | Why | Verified |
|---|---|---|---|---|---|---|
| bip39 | 3.0.0 | CC0-1.0 | 2026-09-17 (94 days) | No public independent audit found; maintained by rust-bitcoin | 24-word English BIP-39 recovery phrase encoding and checksum validation; key derivation stays in this workspace | 2026-12-20 with `cargo info bip39@3.0.0` and crates.io; repository rust-bitcoin/rust-bip39; features `alloc`, `zeroize`; `cargo deny check` passes after adding `CC0-1.0` |

## Fuzz tools added in P02-S08 (SG:ENG-16)

`core/fuzz` is a standalone cargo-fuzz crate, excluded from the root workspace and locked by `core/fuzz/Cargo.lock`. `libfuzzer-sys` 0.4.13 (released 2026-06-04, 199 days, `(MIT OR Apache-2.0) AND NCSA`) is the only crate the targets call; `cargo-fuzz` 0.13.2 (released 2026-06-09, 194 days, MIT OR Apache-2.0) is the build-time runner and is not linked into any app. Both were checked on 2026-12-20 with `cargo info` and crates.io; neither has a public independent audit found. `deny.toml` adds `NCSA`; `CC0-1.0` was added in P02-S06.

The first fresh resolve selected versions younger than 14 days for transitive crates (`cc` 1.15.0 from 2026-12-18, `jobserver` 0.1.36 from 2026-12-16, `find-msvc-tools` 0.1.18 from 2026-12-11, `libc` 0.2.192 from 2026-12-20 and `getrandom` 0.4.4 from 2026-12-07). The committed `core/fuzz/Cargo.lock` downgrades them to versions older than 14 days, and `tools/check-fuzz.mjs` runs `cargo check --locked --bins` so a gate run cannot silently pick newer versions. The new fuzz-tree transitive crates pinned in `core/fuzz/Cargo.lock` on 2026-12-20 are: `arbitrary` 1.5.0 (2026-10-06, 75 days, MIT OR Apache-2.0), `cc` 1.13.0 (2026-12-04, 16 days, MIT OR Apache-2.0), `cfg-if` 1.0.5 (2026-09-16, 95 days, MIT OR Apache-2.0), `find-msvc-tools` 0.1.17 (2026-12-04, 16 days, MIT OR Apache-2.0), `getrandom` 0.4.3 (2026-06-17, 186 days, MIT OR Apache-2.0, also used by the root workspace), `jobserver` 0.1.35 (2026-07-06, 167 days, MIT OR Apache-2.0), `libc` 0.2.191 (2026-10-16, 65 days, MIT OR Apache-2.0), `r-efi` 6.0.0 (2026-02-03, 321 days, MIT OR Apache-2.0 OR LGPL-2.1-or-later) and `shlex` 2.0.1 (2026-05-17, 217 days, MIT OR Apache-2.0). `cargo check --locked --bins` and `cargo deny --config ../../deny.toml check` in `core/fuzz` pass.
P02-S07: `sg-ffi` uses `getrandom` 0.4.3 and `zeroize` 1.9.2 directly at the same pinned versions already recorded above; no new Rust crate or version was added to the root workspace. The fuzz lock now also resolves the existing `sg-crypto` path crate and its already-pinned workspace dependencies; no new external crate version was added. `tools/build-ffi.mjs` uses the already installed Rust Android targets and NDK; no new build tool was downloaded.

| Crate or tool | Version | Licence | Released (age on 2026-12-20) | Audit status | Why | Verified |
|---|---|---|---|---|---|---|
| libfuzzer-sys | 0.4.13 | (MIT OR Apache-2.0) AND NCSA | 2026-06-04 (199 days) | No public independent audit found; maintained by rust-fuzz | Fuzz target runtime linked only into `core/fuzz` bins | 2026-12-20 with cargo info and crates.io; pinned `=0.4.13`; `check-fuzz` compiles all six targets with `--locked`; `cargo deny` on `core/fuzz` passes |
| cargo-fuzz | 0.13.2 | MIT OR Apache-2.0 | 2026-06-09 (194 days) | No public independent audit found; maintained by rust-fuzz | Build-time `cargo fuzz` runner; not linked into app or test binaries | 2026-12-20 with cargo info and crates.io; optional nightly runs documented in `AUDIT-PREP.md` |

## Rust crates added in P03-S01 (SG:ENG-17)

All direct crates were checked on crates.io on 2026-12-21 before pinning and every one is at least 14 days old. `deny.toml` adds `MIT-0`, `ISC`, `Zlib`, `BSL-1.0` and `CDLA-Permissive-2.0` for transitive crates, and skips duplicate versions of `base64@0.22.1`, `crypto-common@0.1.6`, `digest@0.10.7`, `hashbrown@0.16.1` and `syn@2.0.119` (the workspace still uses the other version of each). `serde_json` was raised from 1.0.154 to 1.0.157 for RUSTSEC-2026-0649, RUSTSEC-2026-0650 and RUSTSEC-2026-0659 (released 2026-12-07, 14 days old on 2026-12-21). A fresh resolve picked 23 transitive crates younger than 14 days; `Cargo.lock` pins them to older releases: `smallvec` 1.16.6, `cc` 1.13.0, `backon` 1.7.0, `jobserver` 0.1.35, `rustc-hash` 2.1.4, `hyper-rustls` 0.27.10, `jni` 0.22.4, `jni-macros` 0.22.4, `httpdate` 1.0.3, `aws-lc-rs` 1.19.0, `aws-lc-sys` 0.47.0, `socket2` 0.6.5, `rustls` 0.23.48, `mio` 1.2.5, `tracing-attributes` 0.1.31, `tracing-core` 0.1.36, `find-msvc-tools` 0.1.17, `chrono` 0.4.45, `hyper-util` 0.1.21, `schannel` 0.1.30, `combine` 4.6.9, `simd_cesu8` 1.2.0 and `hyper` 1.13.0. The script check of `Cargo.lock` found 228 added registry packages, 0 younger than 14 days. `cargo deny check` passes.

| Crate | Version | Licence | Released (age on 2026-12-21) | Audit status | Why | Verified |
|---|---|---|---|---|---|---|
| axum | 0.8.9 | MIT | 2026-04-14 (251 days) | No public independent audit found; maintained by tokio-rs | HTTP router for the gateway | 2026-12-21 with crates.io; direct dependency of `sg-gateway` |
| bytes | 1.12.2 | MIT | 2026-11-17 (34 days) | No public independent audit found; maintained by tokio-rs | Byte buffers in store code | 2026-12-21 with crates.io; direct dependency of `sg-store` |
| futures-util | 0.3.34 | MIT OR Apache-2.0 | 2026-08-11 (132 days) | No public independent audit found | Async stream/helper traits for object store and queue code; streamed media range responses in `sg-gateway` | 2026-12-21 with crates.io; direct dependency of `sg-store` (2026-12-22 also direct `sg-gateway` at the same pinned version) |
| http-body-util | 0.1.5 (dev only) | MIT | 2026-08-12 (131 days) | No public independent audit found | Collect response bodies in gateway tests | 2026-12-21 with crates.io; dev-dependency of `sg-gateway` |
| object_store | 0.14.2 | MIT/Apache-2.0 | 2026-09-15 (97 days) | No public independent audit found; maintained by apache/arrow-rs | S3-compatible blob storage client (feature `aws` only) | 2026-12-21 with crates.io; direct dependency of `sg-store` |
| redis | 1.8.3 | BSD-3-Clause | 2026-11-23 (28 days) | No public independent audit found; maintained by redis-rs | Redis connection manager for Redis Streams queues | 2026-12-21 with crates.io; features `tokio-comp`, `connection-manager`, `streams` |
| serde | 1.0.228 | MIT OR Apache-2.0 | 2025-09-27 (450 days) | No public independent audit found; maintained by serde-rs | JSON serialisation for gateway responses | 2026-12-21 with crates.io; direct dependency of `sg-gateway` |
| serde_json | 1.0.157 | MIT OR Apache-2.0 | 2026-12-07 (14 days) | No public independent audit found; maintained by serde-rs | JSON body for `/health`; security patch for RUSTSEC-2026-0649/0650/0659 | 2026-12-21 with crates.io; meets the 14-day rule; `cargo deny check` passes |
| sqlx | 0.9.1 | MIT OR Apache-2.0 | 2026-11-18 (33 days) | No public independent audit found | Postgres pool and embedded forward-only migrations | 2026-12-21 with crates.io; features `runtime-tokio`, `postgres`, `migrate`, `macros` |
| thiserror | 2.0.21 | MIT OR Apache-2.0 | 2026-09-23 (89 days) | No public independent audit found | Typed store errors with redacted messages | 2026-12-21 with crates.io; direct dependency of `sg-store` |
| tokio | 1.54.1 | MIT | 2026-10-21 (61 days) | No public independent audit found; maintained by tokio-rs | Async runtime for the gateway and store integration tests | 2026-12-21 with crates.io; direct dependency of `sg-store` |
| tower | 0.5.3 (dev only) | MIT | 2026-01-12 (343 days) | No public independent audit found; maintained by tokio-rs | `ServiceExt::oneshot` in gateway tests | 2026-12-21 with crates.io; dev-dependency of `sg-gateway` |
| tracing | 0.1.44 | MIT | 2025-12-18 (368 days) | No public independent audit found | Structured logs for gateway startup and shutdown | 2026-12-21 with crates.io; direct dependency of `sg-gateway` |
| tracing-subscriber | 0.3.23 | MIT | 2026-03-13 (283 days) | No public independent audit found | Log formatting for the gateway binary | 2026-12-21 with crates.io; direct dependency of `sg-gateway` |
| base64 | 0.22.1 | MIT OR Apache-2.0 | 2024-04-30 (966 days) | No public independent audit found; maintained by rust-base64 | Base64url tokens and JSON envelope byte encoding | 2026-12-22 with crates.io; direct dependency of `sg-gateway`; meets the 14-day rule |
| hmac | 0.13.0 | MIT OR Apache-2.0 | 2026-03-29 (268 days) | No public independent audit found; RustCrypto | HMAC-SHA256 for one-time code storage | 2026-12-22 with crates.io; direct dependency of `sg-gateway`; meets the 14-day rule |
| reqwest | 0.13.5 | MIT OR Apache-2.0 | 2026-09-08 (105 days) | No public independent audit found | Generic HTTP SMS adapter and Mailpit test client | 2026-12-22 with crates.io; direct dependency of `sg-gateway`; features `rustls`, `json`; meets the 14-day rule |
| subtle | 2.6.1 | BSD-3-Clause | 2024-06-24 (911 days) | No public independent audit found; dalek-cryptography | Constant-time comparisons for tokens, codes and lock checks | 2026-12-22 with crates.io; direct dependency of `sg-gateway`; meets the 14-day rule |
| tokio-rustls | 0.26.6 | MIT OR Apache-2.0 | 2026-09-28 (85 days) | No public independent audit found; rustls | Implicit TLS for `smtps://` SMTP delivery | 2026-12-22 with crates.io; direct dependency of `sg-gateway`; meets the 14-day rule |
| webpki-roots | 1.0.12 | CDLA-Permissive-2.0 | 2026-11-10 (42 days) | No public independent audit found; rustls | Trusted root certificates for SMTP TLS | 2026-12-22 with crates.io; direct dependency of `sg-gateway`; meets the 14-day rule |
| tokio-tungstenite | 0.29.0 (dev only) | MIT | 2026-03-17 (280 days) | No public independent audit found | Real WebSocket test client for `GET /ws` | 2026-12-22 with crates.io; dev-dependency of `sg-gateway`; meets the 14-day rule |
| zeroize | 1.9.2 | Apache-2.0 OR MIT | 2026-11-17 (35 days) | No public independent audit found | Zeroizing `SecretString` values, `AuthConfig` keys and tokens on drop in `sg-gateway` | 2026-12-22; already pinned and recorded above for `sg-crypto`; now a direct dependency of `sg-gateway` with no version change |

P04-S02 dependency note (2026-12-23): `ring` 0.17.14 becomes a direct dependency of `sg-gateway` at the already-pinned workspace version (previously transitive through rustls) for RS256 signing of the FCM service-account JWT; it is ISC licensed and allowed by `deny.toml`, and `Cargo.lock` changed only by adding `ring` to the `sg-gateway` dependency list. No new crate or version was added. P04-S03 adds no Rust crate or version either: lifecycle code uses existing `sg-crypto` asymmetric types, `getrandom`, `sha2`, `sqlx` and Redis commands, and the staging FCM check uses the existing `FcmSender`. Making `ring` reachable adds its older transitive versions `getrandom` 0.2.17 and `windows-sys` 0.52.0 beside the newer workspace versions; both were already in `Cargo.lock`, are years old and are documented duplicate skips in `deny.toml`. `cargo deny check` passes.

P03-S02 to P03-S04 lock update (2026-12-22): `lettre` 0.11.25 was tried for SMTP and rejected because `cargo deny` reported RUSTSEC-2026-0665, RUSTSEC-2026-0666, RUSTSEC-2026-0667, RUSTSEC-2026-0668 and RUSTSEC-2026-0669; the fix release 0.11.26 was only 13 days old on 2026-12-22 and failed the 14-day rule. It was removed and replaced by a small SMTP client over `tokio`/`tokio-rustls` (D-57). New or updated crates in `Cargo.lock` for this work are `tokio-tungstenite` 0.29.0, `tungstenite` 0.29.0, `sha1_smol` 1.0.1, `data-encoding` 2.11.1, `ppv-lite86` 0.2.21, `rand_chacha` 0.9.0, `wasip2` 1.0.4, `wit-bindgen` 0.57.1, `zerocopy` 0.8.66, `zerocopy-derive` 0.8.66 and `webpki-roots` 1.0.12; every version was checked on crates.io and was at least 27 days old (oldest `zerocopy` 2026-11-25; `webpki-roots` 2026-11-10), and all licences are allowed by `deny.toml` (`CDLA-Permissive-2.0`, `BSD-3-Clause`, `MIT`, `Apache-2.0`). `deny.toml` gained documented duplicate-version skips for old transitive versions pulled by axum/tungstenite: `block-buffer@0.10.4`, `cpufeatures@0.2.17`, `getrandom@0.3.4`, `r-efi@5.3.0`, `rand@0.9.5` and `rand_core@0.9.5`. `cargo deny check` passes (advisories, bans, licences, sources all ok).

### Compose images pinned in P03-S01

Official MinIO community images and binaries were removed in 2026 (Docker Hub 404, dl.min.io 410, GitHub archived). The compose stack uses the maintained MinIO-compatible `pgsty/silo` fork with the same ports, environment variables and S3 API (D-51). Every image is pinned by tag and digest and was older than 14 days on 2026-12-21.

| Image | Tag | Digest | Updated | Why |
|---|---|---|---|---|
| postgres | 16.15-alpine | sha256:aa6cb33cf4c19c765cefcf48d96176258800870a9a1e930ad126200f9d825139 | 2026-11-06 | Relational store for accounts, devices, keys and migrations |
| redis | 7.4.12-alpine3.22 | sha256:7f7d30b7fdd09467bac58198a1f166dd69789d348d4fe859cccb20e0cf287fbe | 2026-11-12 | Durable Redis Streams queues |
| pgsty/silo | RELEASE.2026-11-12T00-00-00Z | sha256:c20d112390b9a9ce8c11b8af95ad35bcaa62f4759663c09c936cd8d2b511f329 | 2026-11-12 | MinIO-compatible S3 object storage |
| amazon/aws-cli | 2.43.3 | sha256:60216609894490414bd7b7e59738bd5fccbc885d131dd2d862c704766307c25d | 2026-12-04 | One-shot bucket creation (`minio-init`) |
| axllent/mailpit | v1.34.1 | sha256:1c0beb8db617aa61841cfcbb166529a6c246f606059038e3b0bf08d609fbfb3d | 2026-11-30 | Local email capture for development |
| ubuntu | noble-20261120.1 | sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391 | 2026-12-03 (19 days on 2026-12-22) | Runtime base for the gateway container (`infra/docker/Dockerfile`); base includes libc6 and libgcc-s1, checked in the image layer on 2026-12-22; the current `24.04` tag was only 2 days old and failed the 14-day rule |


- Android SDK additions (P06-S04, verified on Maven): `androidx.credentials:credentials:1.6.0`, `androidx.credentials:credentials-play-services-auth:1.6.0` (passkeys and cross-platform security keys), `com.google.android.gms:play-services-code-scanner:16.1.0` (Recovery Kit QR scanning without camera permission).
