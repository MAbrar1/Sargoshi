# LOCAL-DEV

Real commands for the build machine. Everything here was run on Ubuntu 24.04.5 LTS x86_64 on 2026-12-18, unless marked otherwise.

Build machine facts (2026-12-18): no root access (`sudo` fails: "no new privileges"), no `/dev/kvm`, no attached Android phone. Toolchains are installed per user under `$HOME/toolchains`, `$HOME/Android/Sdk`, `$HOME/.cargo` and `$HOME/.rustup`; extra X11/pulse libraries for the emulator are under `$HOME/.local/lib/x11`. Environment variables live in `$HOME/.sargoshi-env.sh`, sourced by `$HOME/.bashrc` and `$HOME/.profile`. System and home tools may not survive a workspace restore; re-run the install steps after a restore.

## Environment

```bash
. "$HOME/.sargoshi-env.sh"   # login shells already source it; run this in non-login shells
```

The file exports `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `JAVA_HOME`, `PATH` and the emulator `LD_LIBRARY_PATH`.

## Toolchain check

Run each command. A missing command or a non-zero exit means the toolchain is not ready.

```bash
. "$HOME/.sargoshi-env.sh"
node --version
npm --version
git --version
flutter --version
dart --version
java -version
javac -version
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
emulator -version
adb devices
```

### Result on 2026-12-18

| Tool | State | Version / note |
|---|---|---|
| Node.js | present | 24.22.1 (`/usr/local/bin/node`) |
| npm | present | 11.19.1 |
| Git | present | 2.43.0 |
| curl | present | 8.5.0 |
| unzip | present | 6.00 |
| Flutter | present | 3.50.3 stable, framework revision 493b58a7f9, engine revision 9512202666 (`$HOME/toolchains/flutter`) |
| Dart | present | 3.14.3 stable, DevTools 2.61.0 |
| Java (JDK) | present | Eclipse Temurin 17.0.21.1+2 LTS: `openjdk version "17.0.21.1" 2026-11-17`, `javac 17.0.21.1` |
| Gradle | wrapper in project | Gradle 9.5.0 wrapper in `apps/mobile/android/gradle/wrapper/gradle-wrapper.properties`; AGP 9.3.1, Kotlin Gradle plugin 2.4.20; first debug build 451.5 s |
| rustc | present | 1.100.1 (20ddd0171 2026-11-25) |
| Cargo | present | 1.100.1 (3acc79c0c 2026-11-05) |
| rustup | present | 1.29.4 (373310ae7 2026-12-15) |
| Rust Android targets | present | aarch64-linux-android, armv7-linux-androideabi, x86_64-linux-android, i686-linux-android (plus x86_64-unknown-linux-gnu) |
| Android SDK (`ANDROID_HOME`) | present | `/workspace/homes/d09f19025106ccf535e68c9d/Android/Sdk` |
| sdkmanager | present | 1.1.17205650 (Android CLI); cmdline-tools 24.0.0 |
| adb | present | Android Debug Bridge 1.0.41, platform-tools 37.0.3 |
| Android platform 36 | present | `platforms;android-36` rev 2 (`platforms/android-36/android.jar`) |
| Android build-tools 36 | present | `build-tools/36.0.0` (`aapt`, `aapt2`, `aidl`, ...) |
| Android NDK | present | `ndk/27.3.13750724`, r27d, 2.0 GB, 8675 files, `source.properties` says `Pkg.Revision = 27.3.13750724` |
| Emulator | present | 37.3.10.0 (build_id 16970787); starts with the libraries in `$HOME/.local/lib/x11` |
| Emulator AVD / device | absent | `emulator -list-avds` is empty; `/dev/kvm` does not exist; `adb devices` is empty (no phone attached) |

`flutter doctor -v` reports the Flutter and Android toolchains OK (platform android-36, build-tools 36.0.0, JDK 17, licences accepted). It also warns about Chrome and the Linux desktop toolchain (clang, CMake, ninja, GTK); neither is needed for the Android build.

A failing probe was recorded in `VERIFICATION.md` (slice P00-S01, ENG-01) before the toolchain was installed. After the per-user install the same checks pass and the passing check is recorded for ENG-01. The real Android phone is on the owner's machine; attach it with USB debugging for device runs.

## Required versions

Verified on the official release endpoints on 2026-12-18. Do not change a version without re-checking its source and updating `DEPENDENCIES.md`.

| Component | Version | Source |
|---|---|---|
| Flutter | 3.50.3 stable | `https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz` (from `releases_linux.json`) |
| Dart | 3.14.3 | bundled with Flutter 3.50.3 |
| Rust | 1.100.1 (2026-11-25); `cargo --version` prints 1.100.1 (3acc79c0c 2026-11-05) | `https://static.rust-lang.org/dist/channel-rust-stable.toml`; installed by rustup 1.29.4 |
| Eclipse Temurin JDK | 17.0.21.1+2 (LTS) | Adoptium API `v3/assets/latest/17/hotspot`, Linux x64 JDK |
| Android SDK command-line tools | 24.0 (`commandlinetools-linux-17093898_latest.zip`) | `https://dl.google.com/android/repository/repository2-3.xml` |

## Install steps (per user, no root)

These are the exact steps that produced the toolchain above.

```bash
mkdir -p "$HOME/toolchains" "$HOME/Android/Sdk" "$HOME/.local/lib/x11"

# 1. JDK 17 (Temurin)
curl -fL -o /tmp/jdk17.tar.gz 'https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz'
tar -xzf /tmp/jdk17.tar.gz -C "$HOME/toolchains"

# 2. Flutter 3.50.3 stable (includes Dart 3.14.3)
curl -fL -o /tmp/flutter.tar.xz https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz
tar -xJf /tmp/flutter.tar.xz -C "$HOME/toolchains"

# 3. Rust stable through rustup
curl -fLsS https://sh.rustup.rs -o /tmp/rustup-init.sh
sh /tmp/rustup-init.sh -y --default-toolchain stable --profile minimal --no-modify-path
"$HOME/.cargo/bin/rustup" target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android

# 4. Android SDK command-line tools 24.0
curl -fL -o /tmp/cmdline-tools.zip https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip
mkdir -p "$HOME/Android/Sdk/cmdline-tools"
unzip -q /tmp/cmdline-tools.zip -d "$HOME/Android/Sdk/cmdline-tools"
mkdir -p "$HOME/Android/Sdk/cmdline-tools/latest"
mv "$HOME/Android/Sdk/cmdline-tools/cmdline-tools"/* "$HOME/Android/Sdk/cmdline-tools/latest/" && rmdir "$HOME/Android/Sdk/cmdline-tools/cmdline-tools"
```

The zip nests the files under `cmdline-tools/cmdline-tools`; `sdkmanager` expects `cmdline-tools/latest/bin`.

```bash
# 5. Environment file and shell profiles
cat > "$HOME/.sargoshi-env.sh" <<'ENV'
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export JAVA_HOME="$HOME/toolchains/jdk-17.0.21.1+2"
export PATH="$JAVA_HOME/bin:$HOME/toolchains/flutter/bin:$HOME/.cargo/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export LD_LIBRARY_PATH="$ANDROID_HOME/emulator/lib64:$ANDROID_HOME/emulator/lib64/qt/lib:$ANDROID_HOME/emulator/lib64/gles_swiftshader:$HOME/.local/lib/x11/usr/lib/x86_64-linux-gnu:$HOME/.local/lib/x11/usr/lib/x86_64-linux-gnu/pulseaudio${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
ENV
echo '[ -f "$HOME/.sargoshi-env.sh" ] && . "$HOME/.sargoshi-env.sh"' >> "$HOME/.bashrc"
echo '[ -f "$HOME/.sargoshi-env.sh" ] && . "$HOME/.sargoshi-env.sh"' >> "$HOME/.profile"
. "$HOME/.sargoshi-env.sh"

# 6. Android packages
yes | sdkmanager --licenses   # this sdkmanager prints "The --licenses option is no longer needed." and exits 0
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;27.3.13750724" "emulator"
```

If the NDK unpack is interrupted or incomplete (the folder has no `source.properties` or far fewer than 8000 files), install it from Google's archive directly:

```bash
curl -fL -o /tmp/ndk.zip https://dl.google.com/android/repository/android-ndk-r27d-linux.zip
rm -rf "$HOME/Android/Sdk/ndk/27.3.13750724"
unzip -q /tmp/ndk.zip -d "$HOME/Android/Sdk/ndk/"
mv "$HOME/Android/Sdk/ndk/android-ndk-r27d" "$HOME/Android/Sdk/ndk/27.3.13750724"
cat "$HOME/Android/Sdk/ndk/27.3.13750724/source.properties"   # Pkg.Revision = 27.3.13750724
```

On a minimal container the emulator binary needs system libraries that are not installed. They were unpacked per user from Ubuntu noble `.deb` files into `$HOME/.local/lib/x11` (no root): `libx11-6`, `libx11-data`, `libxcb1`, `libxcb-shm0`, `libxcb-randr0`, `libxau6`, `libxdmcp6`, `libxext6`, `libxi6`, `libxkbfile1`, `libdrm2`, `libdbus-1-3`, `libpulse0`, `libpulse-mainloop-glib0`, `libsndfile1`, `libasyncns0`, `libogg0`, `libopus0`, `libvorbis0a`, `libvorbisenc2`, `libFLAC12t64`, `libmpg123-0t64`, `libmp3lame0`, `libpng16-16t64`, `libnss3`, `libnspr4`. Example: `curl -fLO https://archive.ubuntu.com/ubuntu/pool/main/libx/libx11/libx11-6_1.8.7-1build1_amd64.deb && dpkg-deb -x libx11-6_1.8.7-1build1_amd64.deb "$HOME/.local/lib/x11"`. Use `ldd "$ANDROID_HOME/emulator/qemu/linux-x86_64/qemu-system-x86_64"` to find missing libraries.

Then repeat the "Toolchain check" commands above and run `flutter doctor -v`.

### Emulator or phone

- The emulator binary works (`emulator -version` prints 37.3.10.0), but a Linux emulator needs `/dev/kvm` to boot an AVD. This VM has none, and no AVD is created. On a machine with KVM, list images with `sdkmanager --list | grep 'system-images;android-36'`, install the x86_64 `google_apis` image, create an AVD with `avdmanager create avd`, and start it with `emulator -avd <name>`.
- Phone: connect an Android device with USB debugging on, then run `adb devices`. It must show the device as `device`. The owner's real Android phone is available on the owner's machine, not on this VM.

Toolchains are not stored in the repository and are not committed.

## Build check (P01-S01)

From `apps/mobile`, with the environment loaded:

```bash
. "$HOME/.sargoshi-env.sh"
cd apps/mobile
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build apk --debug
```

On 2026-12-18 this produced `build/app/outputs/flutter-apk/app-debug.apk` (151 MB debug APK; first build 451.5 s while Gradle downloaded its wrapper and dependencies into `$HOME/.gradle`). `android/gradle.properties` uses `-Xmx3G -XX:MaxMetaspaceSize=1G` to fit this 8 GB VM. `android/.kotlin/` is Gradle/Kotlin build output and is ignored. The debug APK is not the store-split release size.

Release size measurement (P01-S02):

```bash
cd apps/mobile
flutter build apk --release --split-per-abi --target-platform android-arm64
```

On 2026-12-18 this built `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (14.8 MB; Gradle task 199.8 s). The 60 MB install-size budget in `PERFORMANCE.md` is met by this shell build; the result is recorded in `PERFORMANCE.md` Results.

## Performance collection (PRF-01)

`tools/perf-collect.mjs` measures one connected Android phone over adb and checks the result with `tools/perf-gate.mjs`:

```bash
. "$HOME/.sargoshi-env.sh"
node tools/perf-collect.mjs --device t1 \
  --apk apps/mobile/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk \
  --serial <adb-serial> --battery-seconds 7200 --update-baseline
```

Use `--device t2` and `--device t3` for the other two reference phones. The collector installs the arm64 release split APK, measures cold start (median of 3 force-stopped launches), frame p95 from `dumpsys gfxinfo` after a reset and real scroll swipes (at least 30 rendered frames are required, so the non-scrollable shell fails honestly), memory PSS from `dumpsys meminfo`, APK size and idle battery over at least 7200 s (the battery level is whole-percent, and charging phones are rejected). A passing run creates `perf/baselines/<device>.json`; an existing baseline changes only with `--update-baseline`. A failing run exits non-zero and keeps the old baseline. Candidate traces go to `perf/traces/<device>.json` (git-ignored).

This VM has no `/dev/kvm` and no attached phone, so the collector has not been run on a real device here. The parser tests run with `node --test infra/scripts/test/perf-collect.test.mjs`; real T1/T2/T3 baselines are still pending (see `BLOCKERS.md` and `PERFORMANCE.md`).

## CI

`.github/workflows/gate.yml` runs `node tools/gate.mjs` (including `tools/check-workflows.mjs`), the Node tooling tests, Flutter pub get, `flutter analyze --fatal-infos`, `flutter test`, `flutter build apk --debug`, and `node tools/perf-gate.mjs` on every stored baseline in `perf/baselines/`. It uses Flutter 3.50.3, Temurin JDK 17, Android platform 36, build-tools 36.0.0 and NDK 27.3.13750724. Check the workflow locally with `node tools/check-workflows.mjs`.

## Gateway stores and compose stack (P03-S01)

`infra/compose/docker-compose.yml` runs PostgreSQL 16.15, Redis 7.4.12, MinIO-compatible `pgsty/silo` object storage and Mailpit, all pinned by digest with healthchecks (D-51). Copy `infra/compose/.env.example` to `infra/compose/.env`, replace the placeholder passwords, and never commit `.env`. From the repository root:

```bash
docker compose --env-file infra/compose/.env -f infra/compose/docker-compose.yml up -d --wait postgres redis minio mailpit
docker compose --env-file infra/compose/.env -f infra/compose/docker-compose.yml run --rm minio-init
export SG_TEST_DATABASE_URL=postgres://sargoshi:<postgres-password>@127.0.0.1:5432/sargoshi
export SG_TEST_REDIS_URL=redis://:<redis-password>@127.0.0.1:6379
export SG_TEST_S3_ENDPOINT=http://127.0.0.1:9000
export SG_TEST_S3_ACCESS_KEY=sargoshi
export SG_TEST_S3_SECRET_KEY=<s3-password>
export SG_TEST_S3_REGION=us-east-1
export SG_TEST_S3_BUCKET=sargoshi-test
cargo test --workspace --locked
```

Without `SG_TEST_*` the integration tests print a skip message and pass; with it they run against real Postgres, Redis and object storage. The ignored benchmark runs with `cargo test --release -p sg-gateway --test health_bench_test -- --ignored --nocapture`. The gateway binary uses `SG_GATEWAY_ADDR` (default `127.0.0.1:8080`) and serves `GET /health`; `StoreConfig::from_env` reads `DATABASE_URL`, `REDIS_URL` and `S3_*` variables.

This VM has no Docker daemon, so the compose stack was not started here. Local evidence for P03-S01 and P03-S02 used extracted native PostgreSQL 16.16 and Redis 7.0.15 binaries under `/tmp/sg-tools` (and S3/Mailpit are exercised by CI); the compose startup is checked in GitHub Actions (`Start local services` and `Rust tests against real compose services` steps).

### P03-S01 review: healthchecks, migrations and CI credentials

- Healthchecks: PostgreSQL waits on TCP `pg_isready -h 127.0.0.1` so the temporary `initdb` server cannot report healthy; Redis uses `REDISCLI_AUTH` so its password stays out of the healthcheck process arguments; object storage checks `/minio/health/ready` first and falls back to `/minio/health/live`; `minio-init` waits for the healthy object store before creating the bucket. Start periods are 5 to 10 seconds.
- Forward-only migrations: files in `server/migrations/` are numbered SQL applied once by sqlx inside a transaction. There are no down scripts and no rollback command. Do not add `-- no-transaction` or drop existing tables or columns. The migration test proves a failing migration rolls back its partial schema while earlier migrations stay recorded and successful. To recover on a developer machine, fix the SQL forward or reset local data with `docker compose ... down -v` (this deletes local volumes). In production, restore from backup/PITR or ship a new forward migration.
- CI credentials: the CI workflow generates random per-run local service passwords and the auth HMAC secret in `$GITHUB_ENV`; no password is written in the workflow file. Later steps build `SG_TEST_*` URLs from those variables. Local values stay in the git-ignored `infra/compose/.env`.

## Gateway authentication (P03-S02)

Routes: `POST /v1/auth/otp` (`{identifier}`), `POST /v1/auth/verify` (`{identifier, code, device_name}`), `POST /v1/accounts` (`{registration_token, username, display_name}`) and `POST /v1/auth/refresh` (`{refresh_token}`). Identifiers are email addresses or E.164 phone numbers (`+` and 8 to 15 digits). Codes are 6 digits, valid for 5 minutes, allow 5 attempts, and are limited to 5 requests per identifier per hour and 10 per IP address per hour. Access tokens last 15 minutes; refresh tokens last 30 days; reuse of a rotated refresh token revokes the device.

Environment for the gateway (only environment variables, all required at startup):

```bash
export SG_AUTH_HMAC_SECRET=<at least 32 random bytes, for example openssl rand -hex 32>
export SG_SMTP_HOST=127.0.0.1 SG_SMTP_PORT=1025 SG_SMTP_FROM=no-reply@sargoshi.local SG_SMTP_TLS=none
export SG_SMS_URL=https://sms-provider.example/send SG_SMS_API_KEY=<provider key> SG_SMS_FROM=Sargoshi
```

`SG_SMTP_TLS` is one of `starttls` (default), `tls` or `none` for local Mailpit only. Optional `SG_SMTP_USERNAME` and `SG_SMTP_PASSWORD` must be set together. `SG_SMS_ALLOW_HTTP=true` is only for local tests; production SMS URLs must use HTTPS. The SMS adapter posts JSON `{"from","to","text"}` with `Authorization: Bearer <key>`. Local Mailpit accepts SMTP on 127.0.0.1:1025 and shows mail on 127.0.0.1:8025; there is no local SMS provider, so integration tests use a local HTTP capture server. Real provider accounts are listed in `BLOCKERS.md`.

Tests: `SG_TEST_DATABASE_URL` runs the domain flow, limits and reuse tests in `sg-auth`; adding `SG_TEST_REDIS_URL` runs the HTTP flow in `sg-gateway` with real SMTP and HTTP SMS capture servers. `cargo test --workspace --locked` in CI also runs the store, health and S3 tests against the compose stack.

## Usernames, key bundles and registration lock (P03-S03)

Usernames are 3 to 32 lowercase ASCII characters (letters, digits, underscore; must start with a letter) and reject reserved service names (`admin`, `support`, `sargoshi`, `sargoshi_*`, and the list in `server/crates/sg-auth/src/identity.rs`). Authenticated routes use `Authorization: Bearer <access_token>`:

- `PUT /v1/keys/{device_id}` with `{identity, signed_prekey, pq_prekey, one_time_prekeys}` replaces the device keys atomically (identity signing key 32 bytes, DH key 32 bytes, DH signature 64 bytes, SPK public 32 + signature 64, PQ ML-KEM key 1,184 bytes + signature 64, up to 100 OPKs of 32 bytes; all keys base64).
- `GET /v1/keys/{username}` and `POST /v1/keys/lookup {lookup_handle}` return one bundle per active device and consume one one-time prekey per device; both share 30 lookups per minute per account and return the same 404 `not_found` for unknown, reserved, deleted or bundle-less targets. Account creation returns a random `lookup_handle` once for blinded lookups.
- `GET /v1/keys/count` returns `{one_time_prekeys}` for the calling device.
- `PUT /v1/accounts/registration-lock {pin, current_pin?}` sets or changes a 6 to 12 digit PIN; `DELETE /v1/accounts/registration-lock {pin}` removes it. `POST /v1/auth/verify` accepts optional `registration_lock_pin`; after a matching code, an account with a lock requires the PIN within 10 checks per account per hour (Argon2id over 19 MiB). A wrong PIN leaves the code challenge unconsumed.

The ignored auth write benchmark runs with `SG_TEST_DATABASE_URL` and `SG_TEST_REDIS_URL`: `cargo test --release -p sg-gateway --test auth_bench_test -- --ignored --nocapture`. It starts local SMTP/SMS capture servers and prints p95 for OTP request, verify, account creation and refresh (250 ms host budget).

## The gate
- `node tools/gate.mjs` project checks (tree, reality, registry, generators)
- `node tools/gate.mjs --full` plus flutter analyze/test and cargo fmt/clippy/test/deny when those projects exist
- `node tools/gate.mjs --phase P07B` plus: every row up to that phase must be terminal

## Ledger
- `node tools/ledger.mjs status` / `next` / `start` / `claim` / `waive`
