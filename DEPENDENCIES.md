# DEPENDENCIES

Toolchain versions are recorded by P00 from the real machine. Every library is added here when first used: name, exact version, licence, source (pub.dev / crates.io / Maven), why, and the date you verified it exists and is maintained.

## Toolchain (filled by P00)
Checked on the build machine (Ubuntu 24.04.5 LTS x86_64) on 2026-12-18. Install steps: `docs/runbooks/LOCAL-DEV.md`.

| Tool | Version |
|---|---|
| Node.js | 24.22.1 |
| npm | 11.19.1 |
| Git | 2.43.0 |
| curl | 8.5.0 |
| unzip | 6.00 |
| Flutter | MISSING on build machine (required 3.50.3 stable) |
| Dart | MISSING (ships with Flutter 3.50.3 as 3.14.3) |
| Java (JDK) | MISSING (required Eclipse Temurin 17.0.21.1+2 LTS) |
| Gradle | MISSING (no global install; project wrapper comes from P01) |
| rustc | MISSING (required Rust stable 1.100.1) |
| Cargo | MISSING (required 0.101.0) |
| rustup | MISSING |
| Rust Android targets | MISSING (aarch64-linux-android, armv7-linux-androideabi, x86_64-linux-android, i686-linux-android) |
| Android SDK (`ANDROID_HOME`) | MISSING (required: platform-tools, platforms;android-36, build-tools;36.0.0, ndk;27.3.13750724, emulator) |
| Emulator or Android phone | MISSING (no `/dev/kvm`; no attached phone) |

## Libraries
| Ecosystem | Name | Version | Licence | Why | Verified |
|---|---|---|---|---|---|
