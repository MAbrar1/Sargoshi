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
| rustc | 1.100.1 (20ddd0171 2026-11-25) |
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

## CI actions
Checked on GitHub on 2026-12-18. The workflow pins Flutter 3.50.3, JDK 17, Android SDK 36 and NDK 27.3.13750724 to match the local toolchain.

| Action | Ref | Why |
|---|---|---|
| actions/checkout | v4 | Checkout the repository (already used by P00) |
| actions/setup-node | v4 | Node.js 20 for the gate and tooling tests (already used by P00) |
| actions/setup-java | v6 | Temurin JDK 17 for Gradle |
| subosito/flutter-action | v2 (latest release v2.24.0) | Install Flutter 3.50.3 stable with pub cache |
| android-actions/setup-android | v4 | Install Android command-line tools and accept licences; then `sdkmanager` installs platform 36, build-tools 36.0.0 and NDK 27.3.13750724 |
