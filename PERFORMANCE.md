# PERFORMANCE (budgets are acceptance criteria)

Reference device: a low-end Android phone with 3 GB RAM, Android 10, mid-2019 CPU (tier T1). Measure on it or the nearest emulator profile and write real numbers in the Results table. A budget that has no measured result by P22 blocks the release.

## Budgets

| Area | Budget | Measured by |
|---|---|---|
| Cold start to interactive chat list | under 1.2 s (T1), under 0.7 s (T3) | macrobenchmark, P22 |
| Warm start | under 400 ms | macrobenchmark |
| Open a chat with 10,000 messages | first frame under 150 ms | integration test |
| Scroll chat and list | 60 fps, under 1% janky frames | frame timing test |
| Send tap to bubble | under 100 ms | widget test with clock |
| Message delivered, both online | p95 under 400 ms on good network | server load test |
| Search 100,000 messages | first results under 200 ms | benchmark |
| Idle battery (app in background) | under 1% per hour | battery run |
| APK size (arm64, store split) | under 60 MB without models | build report |
| Memory, chat open | under 220 MB T1 | profiler |
| Vault open and first thumbnail | under 400 ms | benchmark |
| Backup incremental run | no UI jank; under 5% battery per full run | battery run |
| Gateway p95 for read endpoints | under 80 ms | load test |

## Rules
See ARCHITECTURE.md "Performance rules". Regression of more than 10% against the last recorded result fails the slice.

## Results
| Date | Slice | Metric | Value | Device | Command |
|---|---|---|---|---|---|
| 2026-12-18 | P01-S02 | APK size (arm64, store split) | 14.8 MB | Build host (no phone; Flutter 3.50.3 release build) | `cd apps/mobile && flutter build apk --release --split-per-abi --target-platform android-arm64` |
| 2026-12-20 | P01-S09 / P02-S01 | APK size (arm64, store split) | 22.0 MiB (22,995,850 bytes; sha256 c03735244c5e55edd8a7159930236ba8e5a9b5db38790e9ed10a9116f34b0739); release `libapp.so` 4,322 KiB has no gallery strings | Build host (no phone; Flutter 3.50.3 release build, Gradle 422.6 s) | `cd apps/mobile && flutter build apk --release --split-per-abi --target-platform android-arm64` |
| 2026-12-20 | P02-S02 | Crypto host baseline: HKDF-SHA256 32-byte derive 0.77 us/op; HKDF key 0.78 us/op | First crypto baseline (single release run) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S02 | Crypto host baseline: X25519 DH 93.7 us/op; Ed25519 sign+verify 75.2 us/op | First crypto baseline (single release run) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S02 | Crypto host baseline: ChaCha20-Poly1305 64 KiB encrypt 60.4 us (1035 MiB/s), decrypt 65.0 us | First crypto baseline (single release run) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S02 | Crypto host baseline: STREAM 64 KiB chunks, 16 MiB encrypt 212.7 MiB/s, decrypt 730.3 MiB/s | First crypto baseline (single release run) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S02 | Crypto host baseline: Argon2id 19 MiB, t=2, p=1, 32-byte output 30.7 ms | First crypto baseline; phone target is 250 to 500 ms and is not measured | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S03 | Identity host baseline: identity generate 162.1 us/op | First identity baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test identity_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S03 | Prekeys host baseline: initialize 100 one-time prekeys 380.1 us; signed prekey sign 42.0 us; signed prekey rotate 135.6 us | First prekey baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test identity_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S03 | Bundle host baseline: verify 144.5 us; encode 0.026 us; decode 0.054 us | First bundle baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test identity_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S04 | ML-KEM-768 host baseline (median of 3 release runs): keygen 171.0 us; encapsulate 202.6 us; decapsulate 159.8 us | First ML-KEM baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test handshake_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S04 | Hybrid PQXDH host baseline (median of 3 release runs): initiate with OPK 1287.7 us; accept without OPK 676.1 us; accept with OPK 909.4 us | First handshake baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test handshake_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S05 | Double Ratchet host baseline (median of 3 release runs): encrypt 25.0 us/op; decrypt with a continuous chain 7.5 us/op | First ratchet baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test ratchet_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S05 | Double Ratchet encrypted-header baseline (median of 3 release runs): encrypt with encrypted header 34.9 us/op | First encrypted-header baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test ratchet_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S05 | Handshake recheck (median of 3 release runs): initiate 547.8 us; accept without OPK 354.8 us; accept with OPK 445.2 us | All three are below the P02-S04 baseline (1287.7 / 676.1 / 909.4 us); no regression over 10%; host variance still applies | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test handshake_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S06 | Engine helper host baseline (median of 3 release runs): safety number 3032.8 us/op; QR payload 0.23 us/op; pad 1 KiB 0.04 us/op; unpad 1 KiB 0.05 us/op | First engine helper baseline (no earlier value, so no 10% regression check applies) | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test helpers_bench_test -- --ignored --nocapture` |
| 2026-12-20 | P02-S06 | Recovery and Vault host baseline (median of 3 release runs): backup phrase from entropy 0.78 us/op; backup key from phrase 3.66 us/op; Vault PIN Argon2id 32.26 ms/op; Vault unlock key 0.53 us/op; Vault db subkey 0.46 us/op | First recovery/Vault baseline; Vault PIN timing on a phone is still unmeasured against the 250 to 500 ms target; no 10% regression check applies | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test helpers_bench_test -- --ignored --nocapture` |
| 2026-12-21 | P02-S07 | FFI stateless state host baseline (median of 3 release runs): safety number 2940.5 us/op; session_start 522.7 us/op; session_accept 589.0 us/op; session_encrypt_stateless 19.75 us/op; session_decrypt_stateless 151.23 us/op | First FFI state baseline; includes state deserialisation and serialisation per call; no phone | Build host x86_64 (no phone) | `cargo test --release -p sg-ffi --test ffi_bench_test -- --ignored --nocapture` |
| 2026-12-21 | P02-S07 | Double Ratchet and handshake recheck (median of 3 release runs): ratchet encrypt 16.5 us; decrypt 4.4 us; encrypted-header encrypt 21.4 us; PQXDH initiate 433.3 us; accept without OPK 274.7 us; accept with OPK 292.0 us | All below the P02-S05 baselines (25.0 / 7.5 / 34.9 us and 547.8 / 354.8 / 445.2 us); no regression over 10%; host variance applies | Build host x86_64 (no phone) | `cargo test --release -p sg-crypto --test ratchet_bench_test -- --ignored --nocapture`; `cargo test --release -p sg-crypto --test handshake_bench_test -- --ignored --nocapture` |
| 2026-12-21 | P03-S01 | Gateway `/health` p95: 12,935 us (12.9 ms) median of 3 back-to-back release runs (10,990 / 16,822 / 12,935 us; first run after build 25,877 us) against real local PostgreSQL 16.15, Redis 7.0.15 and MinIO RELEASE.2025-09-07 | Inside the 80 ms read-endpoint p95 budget; first gateway baseline (no 10% regression check applies); host x86_64, no phone, and not load-tested | Build host x86_64 with native local services (no phone) | `SG_TEST_*=<local URLs> cargo test --release -p sg-gateway --test health_bench_test -- --ignored --nocapture` |

## Measurement loop
- Collector: `node tools/perf-collect.mjs --device t1|t2|t3 --apk apps/mobile/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk [--serial <adb-serial>] [--battery-seconds 7200] [--frame-swipes 4] [--update-baseline]`.
- The collector installs the arm64 release split APK on one connected phone, measures cold start (median of 3 force-stopped launches), frame p95 after a `gfxinfo` reset and real scroll swipes, memory PSS, arm64 APK size and idle battery over the requested window (at least 7200 s because battery level is reported in whole percent), then checks the result with `tools/perf-gate.mjs`.
- Frame p95 requires scrollable content: the collector fails if the scroll workload renders fewer than 30 frames, so the minimal non-scrollable shell cannot produce a baseline. Battery runs fail on a charging phone.
- A passing run creates `perf/baselines/<device>.json` when missing; an existing baseline is replaced only with `--update-baseline`. A failing run exits non-zero and leaves the old baseline untouched. CI runs `tools/perf-gate.mjs` on every stored baseline.
- Pending: cold start, frame p95, memory, idle battery and data rows for T1, T2 and T3 need real phones. This VM has no `/dev/kvm` and no attached phone, so no phone rows are recorded yet. Do not invent values.

- Host variance note (P02-S04): this shared x86_64 VM has wide run-to-run variance. Running old commit `541bc53` and the P02-S04 tree back to back gave overlapping ranges (for example HKDF 0.56 to 1.36 us, X25519 70 to 120 us, bundle verify 111 to 232 us, stream decrypt 408 to 826 MiB/s). The P02-S02 and P02-S03 rows above stay as their single-run records; the new P02-S04 rows are medians of three runs. No primitive code changed in P02-S04, so the overlap is host noise, not a code regression. Phone budgets still need real devices.
- Host variance note (P02-S05): ratchet median of three release runs was encrypt 25.2 / 25.0 / 19.7 us, decrypt 7.5 / 7.8 / 6.9 us, encrypted-header encrypt 34.9 / 45.3 / 28.7 us. The P02-S04 handshake recheck was faster than its earlier baseline on the same shared VM; no primitive code changed in P02-S05 and the medians stay below the old rows. Phone budgets still need real devices.
- Host variance note (P02-S06): run values were safety number 2796.4 / 3165.6 / 3032.8 us, Vault PIN Argon2id 30.26 / 32.26 / 33.34 ms, backup key from phrase 3.73 / 3.64 / 3.66 us; the table uses medians.
- Host variance note (P02-S07): FFI run values were session_start 522.7 / 577.9 / 440.4 us, session_accept 496.1 / 684.4 / 589.0 us, stateless encrypt 16.67 / 28.03 / 19.75 us, stateless decrypt 93.38 / 151.23 / 151.84 us; the table uses medians. The ratchet and handshake recheck values also varied widely but stayed below the P02-S05 rows. No phone measurements exist.
