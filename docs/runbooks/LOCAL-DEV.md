# LOCAL-DEV

Real commands for the build machine. Everything here was run on Ubuntu 24.04.5 LTS x86_64 on 2026-12-18, unless marked otherwise.

Build machine facts (2026-12-18): no root access (`sudo` fails: "no new privileges"), no `/dev/kvm`, no attached Android phone, 10 GB free on `/`, 8 GB free on `/workspace`. Install toolchains per user under `$HOME/toolchains` and `$HOME/Android/Sdk`. System and home tools may not survive a workspace restore; re-run the install steps after a restore.

## Toolchain check

Run each command. A missing command or a non-zero exit means the toolchain is not ready.

```bash
node --version
npm --version
git --version
flutter --version
dart --version
java -version
rustc --version
cargo --version
rustup --version
rustup target list --installed
echo "ANDROID_HOME=$ANDROID_HOME"
sdkmanager --version
sdkmanager --list_installed
adb version
ls "$ANDROID_HOME/platforms/android-36"
ls "$ANDROID_HOME/build-tools/36.0.0"
ls "$ANDROID_HOME/ndk/27.3.13750724"
ls -l /dev/kvm
emulator -list-avds
```

### Result on 2026-12-18

| Tool | State | Version / note |
|---|---|---|
| Node.js | present | 24.22.1 (`/usr/local/bin/node`) |
| npm | present | 11.19.1 |
| Git | present | 2.43.0 |
| curl | present | 8.5.0 |
| unzip | present | 6.00 |
| Flutter | MISSING | required 3.50.3 stable |
| Dart | MISSING | ships with Flutter 3.50.3 (Dart 3.14.3) |
| Java (JDK) | MISSING | required Eclipse Temurin 17.0.21.1+2 LTS |
| Gradle | MISSING | not installed globally; the Flutter project uses its own wrapper from P01 |
| rustc / cargo / rustup | MISSING | required Rust stable 1.100.1 (cargo 0.101.0) |
| Rust Android targets | MISSING | aarch64-linux-android, armv7-linux-androideabi, x86_64-linux-android, i686-linux-androideabi |
| Android SDK (`ANDROID_HOME`) | MISSING | `ANDROID_HOME` is unset; no `sdkmanager`, `adb`, `emulator` |
| Android platform 36 | MISSING | `platforms;android-36` |
| Android build-tools 36 | MISSING | `build-tools;36.0.0` |
| Android NDK | MISSING | `ndk;27.3.13750724` |
| Emulator or phone | MISSING | no `/dev/kvm`, so no accelerated emulator; no attached phone |

A failing probe is recorded in `VERIFICATION.md` (slice P00-S01, ENG-01). ENG-01 stays open until every line above is present on the build machine and its versions are pasted into `DEPENDENCIES.md`.

## Required versions

Verified on the official release endpoints on 2026-12-18. Do not change a version without re-checking its source and updating `DEPENDENCIES.md`.

| Component | Version | Source |
|---|---|---|
| Flutter | 3.50.3 stable | `https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz` (from `releases_linux.json`) |
| Dart | 3.14.3 | bundled with Flutter 3.50.3 |
| Rust | 1.100.1 (2026-11-25), cargo 0.101.0 | `https://static.rust-lang.org/dist/channel-rust-stable.toml`; installed by rustup |
| Eclipse Temurin JDK | 17.0.21.1+2 (LTS) | Adoptium API `v3/assets/latest/17/hotspot`, Linux x64 JDK |
| Android SDK command-line tools | 24.0 (`commandlinetools-linux-17093898_latest.zip`) | `https://dl.google.com/android/repository/repository2-3.xml` |

## Install steps (per user, no root)

```bash
mkdir -p "$HOME/toolchains" "$HOME/Android/Sdk"

# 1. JDK 17 (Temurin)
curl -fL -o /tmp/jdk17.tar.gz 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz'
tar -xzf /tmp/jdk17.tar.gz -C "$HOME/toolchains"

# 2. Flutter 3.50.3 stable (includes Dart 3.14.3)
curl -fL -o /tmp/flutter.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz
tar -xJf /tmp/flutter.tar.xz -C "$HOME/toolchains"

# 3. Rust stable through rustup
curl -fLsS https://sh.rustup.rs -o /tmp/rustup-init.sh
sh /tmp/rustup-init.sh -y --default-toolchain stable --profile minimal
. "$HOME/.cargo/env"
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-androideabi

# 4. Android SDK command-line tools 24.0
curl -fL -o /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip
mkdir -p "$HOME/Android/Sdk/cmdline-tools"
unzip -q /tmp/cmdline-tools.zip -d "$HOME/Android/Sdk/cmdline-tools"
mv "$HOME/Android/Sdk/cmdline-tools/cmdline-tools" "$HOME/Android/Sdk/cmdline-tools/latest"

# 5. Environment (add to the shell profile)
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export JAVA_HOME="$(ls -d "$HOME/toolchains/jdk-17"* | head -1)"
export PATH="$JAVA_HOME/bin:$HOME/toolchains/flutter/bin:$HOME/.cargo/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"

# 6. Android packages (accept the licences)
yes | sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;27.3.13750724" "emulator"
```

Then repeat the "Toolchain check" commands above and run `flutter doctor -v`.

### Emulator or phone

- Phone: connect an Android device with USB debugging on, then run `adb devices`. It must show the device as `device`.
- Emulator: a Linux emulator needs `/dev/kvm`. This machine has none. On a machine with KVM, list images with `sdkmanager --list | grep 'system-images;android-36'`, install the x86_64 `google_apis` image, create an AVD with `avdmanager create avd`, and start it with `emulator -avd <name>`. Without KVM, use a physical phone or a KVM-capable runner.

Toolchains are not stored in the repository and are not committed.

## The gate
- `node tools/gate.mjs` project checks (tree, reality, registry, generators)
- `node tools/gate.mjs --full` plus flutter analyze/test and cargo fmt/clippy/test/deny when those projects exist
- `node tools/gate.mjs --phase P07B` plus: every row up to that phase must be terminal

## Ledger
- `node tools/ledger.mjs status` / `next` / `start` / `claim` / `waive`
