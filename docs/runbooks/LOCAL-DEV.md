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
export SG_TEST_SMTP_URL=smtp://127.0.0.1:1025
export SG_TEST_MAILPIT_URL=http://127.0.0.1:8025
cargo test --workspace --locked
```

Without `SG_TEST_*` the integration tests print a skip message and pass; with it they run against real Postgres, Redis, object storage and Mailpit. The ignored release benchmarks run with `cargo test --release -p sg-gateway --test health_bench_test -- --ignored --nocapture` and `cargo test --release -p sg-gateway --test gateway_read_bench_test -- --ignored --nocapture`.

The gateway binary uses `SG_GATEWAY_ADDR` (default `127.0.0.1:8080`), reads `DATABASE_URL`, `REDIS_URL` and `S3_*` through `StoreConfig::from_env`, and requires `SG_AUTH_HMAC_SECRET` and `SG_OTP_PEPPER` (each at least 32 characters). OTP delivery uses `SG_SMTP_URL` (`smtp://host:port` for plain SMTP such as local Mailpit, or `smtps://host:port` for implicit TLS), `SG_SMTP_FROM`, optional `SG_SMTP_USERNAME`/`SG_SMTP_PASSWORD`, and the generic HTTP SMS adapter `SG_SMS_URL`/`SG_SMS_TOKEN` (D-57). Never log these values or commit them. Real SMTP/SMS provider credentials are owner blockers in `BLOCKERS.md`.

Hardening limits are env-only too (D-61): `SG_MAX_BODY_BYTES` (default 2 MiB, range 256 to 16 MiB), `SG_RATE_IP_CAPACITY`/`SG_RATE_IP_REFILL_PER_SEC` (default 1000/100), `SG_RATE_ACCOUNT_CAPACITY`/`SG_RATE_ACCOUNT_REFILL_PER_SEC` (default 600/100) and `SG_RATE_DEVICE_CAPACITY`/`SG_RATE_DEVICE_REFILL_PER_SEC` (default 600/100). Request bodies are capped per route (8 KiB auth, 64 KiB account/keys, 1 KiB account settings, relay by max body); token buckets by IP, account and device reject with 429 and `Retry-After`; logs pass through `RedactingWriter`. The load test `SG_TEST_*=<local URLs> cargo test -p sg-gateway --test gateway_load_test -- --nocapture` verifies the PERFORMANCE.md p95 budgets for reads (80 ms) and online relay delivery (400 ms) against a real gateway process. The gateway container is `infra/docker/Dockerfile` (pinned `ubuntu:noble-20261120.1`, UID 10001, read-only friendly); CI builds it and checks `/health` with `--read-only`, the UID and that `/tmp` writes fail. This VM has no Docker daemon, so container checks run only in CI; see `infra/docker/README.md`.

Routes in P03-S02 to P03-S04: `POST /v1/auth/otp`, `POST /v1/auth/verify`, `POST /v1/auth/refresh`, `POST /v1/accounts`, `POST /v1/accounts/lookup-handle`, `PUT`/`DELETE /v1/accounts/registration-lock`, `GET /v1/keys/count`, `GET`/`PUT /v1/keys/{target}` (`GET` takes a username, `PUT` takes a device id), `POST /v1/messages/{username}` and `GET /ws` (bearer auth; JSON frames with `ack`). The protocol summary and PRF-11 binary framing hook are in `docs/architecture/PROTOCOL.md` section 12.

P04-S01 media routes (D-62, D-64): `POST /v1/media` requires `Idempotency-Key` and JSON `{"size": <bytes>}` (1 byte to 2 GiB), returns a random `m_...` id and 1 MiB chunk plan; `PUT /v1/media/{id}/chunks/{index}` takes raw client-encrypted bytes capped at 1 MiB and is idempotent for the same bytes; `GET /v1/media/{id}/status` returns uploaded chunk indexes; `POST /v1/media/{id}/complete` hashes and finalizes; `GET /v1/media/{id}` serves the ciphertext with optional single `Range` (206/416); `POST /v1/media/{id}/reference` refreshes the 30-day retention clock; `DELETE /v1/media/{id}` lets the owner remove the blob and all stored chunks immediately (idempotent, rate limited). The binary purges expired or soft-deleted-account media hourly; a delete trigger writes `media_delete_queue` rows so hard account-row deletion (which cascades `media_blobs` away) still cleans S3 chunks on the next sweep. `SG_TEST_*=<local URLs> cargo test -p sg-gateway --test media_test -- --nocapture` runs the interrupted/resumed upload, kill/restart, range, owner delete, hard-delete cleanup, retention and sequential range note against real services; `SG_TEST_*=<local URLs> cargo test -p sg-gateway --test gateway_load_test -- --nocapture` asserts the 80 ms range budget at concurrency 8. The migration test covers `0003_media_chunks.sql` and `0004_media_cleanup_queue.sql`.

P04-S02 content-free push (D-63): `POST /v1/push/token` (authenticated, upsert, 30/min per device) stores `{platform: "android"|"ios", token}`; relay queues a wake-up only for accepted devices with no live WebSocket presence key, and only when push is enabled. Set `SG_FCM_SERVICE_ACCOUNT_PATH` to a Firebase service-account JSON file to enable the FCM HTTP v1 sender (RS256 OAuth JWT, cached access token, fixed `{"v":"1","t":"wake"}` data payload, at most one wake per device per 2 s via Redis `SET NX PX`). When the variable is unset FCM stays disabled. APNs is behind the `ApnsSender` trait with an honest `ApnsNotConfigured` default until P21B. `SG_TEST_REDIS_URL=... cargo test -p sg-gateway --test push_test -- --nocapture` runs the fixed-payload, coalescing, APNs trait and offline-relay tests; the relay test also needs the full `SG_TEST_*` set. A live FCM staging check is available but ignored in normal runs: put a real Firebase service-account JSON outside the repo, point `SG_FCM_SERVICE_ACCOUNT_PATH` at it and set `SG_FCM_STAGING_DEVICE_TOKEN` to a staging Android FCM registration token, then run `cargo test -p sg-gateway --test push_test fcm_live_staging_wake -- --ignored --nocapture`. It uses the production `FcmSender` to send the fixed wake payload to FCM HTTP v1 and prints the project id with `status=accepted` when FCM accepts it; never commit the JSON or the device token.

P04-S03 device lifecycle (D-65): the gateway binary also runs the approval fallback sweep every 60 s. New devices on an existing account call `POST /v1/devices/link-requests` with `Idempotency-Key` and an OTP registration token, then poll `POST /v1/devices/link-requests/{id}/poll` with the returned poll token; an existing approved device lists `GET /v1/devices/approvals` and sends a signed decision `POST /v1/devices/approvals/{id}/decision` (`approve` or `deny`, signature over `Sargoshi/DeviceApproval/v1` + approval id + `:` + decision with the device identity key). After 24 hours the fallback job alerts existing devices, and the new device can complete with a second OTP verification at `POST /v1/devices/link-requests/{id}/fallback`. Contact links use `GET/POST/DELETE /v1/accounts/contact-link` and resolve at `GET /v1/contacts/{token}`; burner usernames use `GET/POST /v1/accounts/burners` and `DELETE /v1/accounts/burners/{username}` and resolve beside account usernames for keys and relay. Remote wipe uses `POST /v1/devices/{id}/wipe` with `{"confirm":true,"wipe_id":"<uuid>","signature":"<base64>"}` where the signature is Ed25519 over `Sargoshi/RemoteWipe/v1` + wipe id + `:` + target device id + `:` + requesting device id (D-67); the target verifies it with the requesting device's key from the account bundles, then `GET /v1/devices/me/wipe` returns `requested_by` and `signature`, `POST /v1/devices/wipe/{id}/undo` cancels within 10 minutes and `POST /v1/devices/wipe/{id}/ack` revokes the target. The 24-hour fallback sends device alerts and a content-free SMTP email to the account's verified email address. `SG_TEST_*=<local URLs> cargo test -p sg-gateway --test lifecycle_test -- --nocapture` runs the approval clock, signed decisions, fallback alerts (including real Mailpit email), contact link, burner, target-verified remote wipe and read-latency checks against real services; the migration test covers `0005_device_lifecycle.sql`.

P04-S04 safety routes (D-68): `POST /v1/reports` (auth, required `Idempotency-Key`, 20/h) stores reporter-supplied reason and optional base64 attachments (at most 4, 64 KiB each, 256 KiB total) in `reports` with status `unverified`; `POST /v1/appeals` (auth, required `Idempotency-Key`, 10/h) lets the reported account open an appeal (`case_id` = report id); `PUT /v1/accounts/age-band` stores only `under_13`, `13_15` or `16_over` with the set time and rejects date-of-birth fields; `DELETE /v1/accounts` removes the account and dependent rows, device Redis queues, backup objects and media chunks immediately. Backup blobs use opaque ids (8 to 128 ASCII letters, digits, `_` or `-`): `PUT`/`GET`/`HEAD`/`DELETE /v1/backup/blobs/{id}` and `GET /v1/backup/blobs?prefix=`, stored under `backup/{account_id}/{id}`; quotas come from `SG_BACKUP_FREE_QUOTA_BYTES` (default 104857600) and `SG_BACKUP_PAID_QUOTA_BYTES` (default 5368709120), with `accounts.backup_tier` `free` or `paid`. `SG_TEST_*=<local URLs> cargo test -p sg-gateway --test safety_test -- --nocapture` runs report, appeal, age band, deletion cleanup (Postgres, Redis, S3), quota and read-latency checks; the migration test covers `0006_reports_deletion_backup.sql`.

P04-S05 time features and backup blobs (D-63): `POST /v1/messages/{username}/scheduled` and `POST /v1/checkins` need `Idempotency-Key` and accept sealed envelopes with Unix-second `release_at` or `deadline`; `POST /v1/checkins/{id}/heartbeat` needs `Idempotency-Key` and optional `{"extend_s": <seconds>}`; `DELETE /v1/scheduled/{id}` and `DELETE /v1/checkins/{id}` are idempotent. The worker releases due payloads every 5 s and deletes payload objects after release/cancel. `GET /v1/updates/manifest` and `GET /v1/bridges` serve files configured by `SG_UPDATE_MANIFEST_PATH`/`SG_UPDATE_PUBLIC_KEY` and `SG_BRIDGES_PATH`/`SG_BRIDGES_PUBLIC_KEY` (hex Ed25519 public keys); manifest rollback returns 409. `tools/sign-updates.mjs` creates keys and signs the two JSON formats offline. Backup blobs use `PUT`/`GET`/`HEAD`/`DELETE /v1/backup/blobs/{id}` and `GET /v1/backup/blobs?prefix=` with `SG_BACKUP_QUOTA_BYTES` (default 100 MiB). Run `SG_TEST_*=<local URLs> cargo test -p sg-gateway --test time_features_test -- --nocapture`; it covers scheduled release, check-ins, signed manifest rollback, signed bridges, backup quota/idempotency and the concurrency-8 backup PUT measurement.

This VM has no Docker daemon, so the compose stack was not started here. Local evidence used native PostgreSQL 16.16, Redis 7.0.15, Silo RELEASE.2026-12-16 and Mailpit v1.35.1 binaries under `/tmp/sg-tools`; the compose startup and Mailpit test service are checked in GitHub Actions (`Start local services`, `Rust tests against real compose services` steps).

## The gate
- `node tools/gate.mjs` project checks (tree, reality, registry, generators)
- `node tools/gate.mjs --full` plus flutter analyze/test and cargo fmt/clippy/test/deny when those projects exist
- `node tools/gate.mjs --phase P07B` plus: every row up to that phase must be terminal

## Ledger
- `node tools/ledger.mjs status` / `next` / `start` / `claim` / `waive`
