## 15. Architecture and data flow

```
Phone (Flutter UI, Kotlin native modules)
  ├─ Rust crypto core (FFI): identity, sessions, MLS, backup and vault crypto
  ├─ SQLCipher databases: chats (app) and vault (separate key)
  ├─ Vault engine (native): streaming encrypt and decrypt, viewers, camera, import
  ├─ Backup engine: chunking, manifests, destinations, restore journal
  ├─ On-device AI layer: system model → bundled model → hidden
  └─ WebSocket + HTTPS ──► Gateway (Rust)
                              ├─ PostgreSQL: accounts, usernames, devices, key bundles
                              ├─ Redis Streams: per-device encrypted envelope queues
                              ├─ S3-compatible store: encrypted media and backups
                              ├─ FCM / APNs: content-free wake-ups
                              └─ LiveKit SFU + TURN: calls, presenting
```

### 15.1 Stack

| Layer | Choice | Why |
| --- | --- | --- |
| Mobile client | Flutter and Dart, with Kotlin modules for the vault engine, camera, secure windows, Telecom and screen capture | One codebase, native where the platform demands it |
| State and navigation | Riverpod and go_router, adaptive layouts by window size class | Testable, responsive |
| Local data | Drift over SQLCipher | Offline-first history and search |
| Crypto core | Rust through FFI (flutter_rust_bridge or a plain C ABI) | One implementation for both platforms |
| Gateway | Rust: tokio, axum, WebSocket | One language with the core |
| Server data | PostgreSQL, Redis Streams, S3-compatible storage | Short-lived queues, no readable content |
| Calls | WebRTC, LiveKit SFU, TURN relays | Group calls and presenting |
| Push | FCM high priority on Android, APNs with mutable-content on iOS, PushKit for calls. Payloads carry no text | Confirm on Xiaomi, Oppo, Vivo, Samsung and Pixel in beta |
| Media playback | Media3 with a custom decrypting data source for the Vault | No temp files, no local server |
| Delivery | GitHub Actions, Fastlane, staged rollouts, feature flags | Safe releases |
| Observability | Self-hosted crash and performance tooling. No message content in logs | Keeps the privacy promise |
| Regions | Users and encrypted blobs can be pinned to a region | Pakistan's 2024 PTA draft proposes local data storage |

### 15.2 Multi-device and sync

One account, up to 4 linked devices (ACC-03). Each device has its own sessions with each contact. A sender encrypts once per recipient device (small groups) or once per group (MLS). New devices get recent history through an encrypted sync from the primary (BKP-17). The Vault stays on the device by default. Optional Vault sync is version 2 (VLT-28).

### 15.3 Performance budgets by tier (targets to measure, not results)

| Budget | T1 | T2 | T3 |
| --- | --- | --- | --- |
| Cold start | under 3 s | under 2 s | under 1.5 s |
| Scrolling a 10,000-message chat | 45 fps or better | 60 fps | 60 to 120 fps |
| Install size | under 45 MB | under 45 MB | under 45 MB |
| Memory in chat (resident) | under 220 MB | under 300 MB | under 450 MB |
| Send to delivered, good network | under 1.5 s | under 1 s | under 1 s |
| Vault gallery first screen | under 1.2 s | under 0.8 s | under 0.6 s |
| Restore: chats usable | under 5 min for a 1 GB text history | same | same |

Measure on real devices in the lab (Section 20.1). Set the final numbers from the first beta data.

**Battery and energy budgets (targets to measure, not results).**

| Situation | Target on T2 |
| --- | --- |
| Idle with push | Under 0.5% per hour |
| Active chat | Under 4% per hour |
| Voice call | Under 8% per hour |
| Video call | Under 18% per hour |
| Presenting | Under 20% per hour |
| Backup of 1 GB over Wi-Fi | Under 3% |
| Call cold start to ringing screen | Under 1.2 s |

### 15.4 Scale and cost notes

- Small groups use per-device envelopes. Large groups use MLS so commit size grows slowly with member count. Test 1,000-member groups before promising them.
- Broadcast channels start at up to 1,000 members encrypted. Larger public channels need a separate design (sender keys or an unencrypted public mode) and are out of scope until version 2.
- Cost drivers: TURN and SFU bandwidth, media storage, backup storage, push, audit, store fees. Measure cost per active user in the beta (Section 18.4).

### 15.5 Ordering and idempotency rules

1. Every message has a client-generated idempotency key. The server drops duplicates.
2. Each chat has a sequence number per sender. The receiver sorts by (server time, sender sequence) and never trusts the sender's clock.
3. Edits and deletes are messages that reference the original ID and are applied when they arrive, including after the original.
4. Retries use exponential backoff with jitter. A queue entry never expires silently: after 30 days the sender sees "Not delivered".
5. Receipts are best effort and can arrive before the message. The UI tolerates both.

### 15.6 Outage, censorship and offline resilience

Pakistan has seen platform blocks, VPN rules and cable faults, and a PTA-confirmed cable fault was reported on 18 Nov 2026 (Section 5). A messenger that fails silently loses trust fast, so connection behaviour is a feature.

| Step | Transport | Used when | Notes |
| --- | --- | --- | --- |
| 1 | WebSocket over TLS on port 443 to the gateway | Normal | Default |
| 2 | HTTPS long polling | WebSocket fails or is reset | Slower but widely allowed |
| 3 | QUIC (HTTP/3) | Optional, where UDP works | Falls back quickly |
| 4 | Signed proxy link (SOCKS5 or HTTP) | The person opens a link from someone they trust | Shows a fingerprint and asks before use (NET-07, NET-09) |
| 5 | Nearby messaging over Bluetooth and Wi-Fi Direct | No internet at all (v2) | Text and short voice notes only (NET-08) |

**Rules.** Fall back automatically within a few seconds and return to step 1 when it recovers. Calls fall back to TURN over TCP on 443. **Outage mode (NET-10)** classifies the problem into a cause class (no network, captive portal, DNS failure, connection reset, gateway unreachable) using probes to several endpoints. It says "likely", never claims that something is blocked, and lists the options. No domain fronting is used (R-33). Counsel reviews before NET-09 ships in Pakistan.

### 15.7 Push fallback and distribution outside Google Play

- **Phones without Google services (NTF-15, v2).** UnifiedPush where a distributor is installed, otherwise a persistent connection in a foreground service with a battery guard and a visible notification. Both carry only wake-ups.
- **Direct APK downloads (ADM-08).** Publish a signed update manifest at a fixed address. The app checks the manifest signature, a monotonic version and the APK signing fingerprint, and shows the fingerprint. The download page shows the same fingerprint and a verification guide.
- **Other stores.** Samsung Galaxy Store, Huawei AppGallery and Xiaomi GetApps have their own rules, which were not checked (unverified).
- **Reproducible builds (ADM-09, v2).** Publish build inputs and a script so anyone can compare a build hash with the published one (SET-15).

### 15.8 Companion surfaces

Wear OS and Android Auto (DSK-05, DSK-06) show only what notification privacy level NTF-05 allows, never name a Vault chat, and never bridge the Vault. Driving mode (NTF-17) uses text-to-speech and voice replies and rings only priority contacts.

### 15.9 Performance and speed

Speed is acceptance, not a goal. PERFORMANCE.md holds the budgets (cold start, warm start, chat open, scroll, send tap, search, battery, install size, memory); each is measured on the T1 reference phone and written back with the command that measured it. A slice that breaks a budget is not done.

| Rule | How it is met | Rows |
| --- | --- | --- |
| Instant first frame | A cached shell paints from the first frame; the chat list hydrates progressively; heavy services start after first paint | PRF-03 |
| Nothing heavy on the UI thread | Crypto, database, media decode, parsing and networking run in worker isolates or native threads. A lint and a runtime watchdog flag violations | PRF-02, PRF-09 |
| Windowed lists | Message and chat lists are cursor-paged from the database and virtualised; a 100,000-message chat opens in a bounded time | PRF-04 |
| Lean wire | Binary framing, zstd for text, batching, delta sync, HTTP/3 where available | PRF-11 |
| Media caches | Decoded-image cache sized by tier and trimmed on memory pressure; thumbnails first | PRF-10 |
| Small install | Base install under 40 MB; models, fonts and packs are optional downloads | PRF-16 |
| Battery | Wakelock and alarm budgets per feature, Doze and App Standby tests | PRF-12 |
| Measure in the open | Debug and opt-in performance HUD | PRF-17 |

### 15.10 Reliability and recovery

| Failure | Behaviour | Rows |
| --- | --- | --- |
| App killed while typing | The composer restores the text within one second of reopening | PRF-06 |
| Crash during a database write | Write-ahead logging and atomic outbox writes; a daily integrity check repairs from the last good snapshot and never silently drops messages | PRF-05 |
| Crash loop | After three crashes in five minutes the app starts in Safe mode | PRF-07 |
| A widget throws | An error boundary shows a retry card for that part only | PRF-08 |
| Bad release | Staged rollout at 1, 5, 25 and 100% stops by itself when crash-free sessions or send success drop; a signed kill-switch disables a feature remotely | PRF-14, PRF-15 |
| Ordering and duplicate bugs | Property-based and replay tests with thousands of random interleavings (Section 15.5) | PRF-18 |
| Chaos | Kill during write, flapping network, full storage, clock skew, low battery, 24-hour soak | PRF-13 |

### 15.11 Platforms and the shared core

Android is the first client and the reference. The Rust core, the Flutter UI and the server are shared. **Linux desktop** (DSK-09) builds with the same code and is fully testable here. **iOS and macOS** (DSK-08, DSK-10) need a Mac, an Apple developer account and signing; their ledger rows stay EXTERNAL_BLOCKED until the owner supplies them (BLOCKERS.md, D-22). The Apple Watch companion (DSK-12) needs the iOS app first. Platform differences are isolated in `lib/platform/`; no feature may depend on an Android-only API outside that folder without a documented fallback.
