# BLOCKERS (needs the owner, credentials or a third party)

Every row marked DONE_NEEDS_CREDENTIALS or EXTERNAL_BLOCKED must have its id on a line here. One line per item. `node tools/status.mjs` counts the open lines.

| Item | Needed from | Blocks (ids) | Status |
|---|---|---|---|
| Cryptographer review before launch of docs/architecture/PROTOCOL.md, THREAT_MODEL.md, PQ-RATCHET.md and AUDIT-PREP.md (include: bundle SPK/PQSPK ids and created_at are not signed, OPKs are unsigned; ml-kem 0.3.4 has no independent audit; header-encryption extension; safety-number account id; Vault wrap/index labels; P02-S07 C ABI/state blobs and Dart heap copies) | Owner / external expert | public launch (R-01) | open |
| Native Urdu reviewer for all Urdu copy, Roman Urdu converter, scam packs | Owner | public launch | open |
| Firebase project (FCM) service-account JSON for HTTP v1 saved outside the repo at `SG_FCM_SERVICE_ACCOUNT_PATH`, plus a staging Android FCM registration token in `SG_FCM_STAGING_DEVICE_TOKEN` | Owner | push wake delivery in production (P04-S02) and the live FCM staging check `fcm_live_staging_wake`; configuration and local mock tests pass, but the live check was not run because neither value is present in this environment | open |
| SMS provider account and credentials for one-time codes (`SG_SMS_URL`, `SG_SMS_TOKEN`, optional `SG_SMS_APP_HASH` for the Android SMS Retriever body; generic HTTP adapter is built and tested only against test doubles) | Owner | production sign-up | open |
| Voice one-time-code provider or in-app call bridge for the voice channel (`SG_VOICE_OTP_URL`, optional `SG_VOICE_OTP_TOKEN`; the HTTP adapter is built and returns delivery_failed or not_configured until configured) | Owner | voice code delivery in production | open |
| Production SMTP relay credentials and sender domain for one-time code and 24-hour fallback security email (`SG_SMTP_URL`, `SG_SMTP_FROM`, optional `SG_SMTP_USERNAME`/`SG_SMTP_PASSWORD`; local tests use Mailpit) | Owner | production sign-up | open |
| Google Play developer account, signing keys, Data safety form, CSAE standards page | Owner | release | open |
| Offline release key for the direct APK channel | Owner | release | open |
| LiveKit / TURN deployment and TLS domain | Owner | calls in production | open |
| Object storage and database hosting | Owner | production | open |
| Trademark search for the Sargoshi name and logo | Owner / counsel | launch | open |
| Real-device matrix for the Vault leak harness (LKV-*) | Owner / testers | Vault claims | open |
| Lawyer review of privacy policy, terms, PTA position | Owner / counsel | launch | open |
| Apple Mac, Apple developer account and signing | Owner | iOS and macOS clients (P21B) | open |
| Hosted or on-device model files and licences for AI tiers | Owner | AI features at full quality | open |
| Three reference phones (T1, T2, T3) for PRF-01 performance baselines | Owner / testers | PRF-01 phone metrics (cold start, frame p95, memory, idle battery, data) and PERFORMANCE.md Results | open |
| Build machine without Flutter 3.50.3, Dart, JDK 17, Rust 1.100.1 + Android targets, Android SDK 36 + NDK + emulator/phone (resolved 2026-12-18: toolchain installed per user; see docs/runbooks/LOCAL-DEV.md; this VM still has no /dev/kvm or attached phone, so device/emulator boot runs need the owner's phone or a KVM runner) | Owner / build environment | P00-S01 (ENG-01) and every build slice that runs flutter, cargo, gradle or adb | resolved |
| Native Android profile media paths (audio recording, photo picker, share sheet, print) in `MainActivity.kt` (P06-S02) | Owner / CI | native photo, audio, share and print behaviour on a real phone | open |

- P06-S04 passkey/security-key sign-in, Credential Manager creation/assertion, Google Code Scanner QR scanning, TalkBack semantics and 60 fps are not verified on hardware (no Android SDK, emulator, KVM or phone in this VM). Kotlin compiles only in CI. Server-side passkey assertion verification is not built; the app performs the platform assertion and updates local last-use metadata only. Recovery sign-in stops at the accepted state with a registration token because device-linking UI is P06-S06. Recovery Kit words rotate each visit until backup P12 binds the recovery key.

- P06-S04/S06 follow-up limits after D-82 to D-84: Android Credential Manager passkeys need Digital Asset Links (`https://sargoshi.app/.well-known/assetlinks.json`) for the package and signing certificate, and non-default deployments must set `SG_WEBAUTHN_RP_ID`/`SG_WEBAUTHN_ORIGIN`; hardware passkey, USB-C/NFC security key, QR scanning, TalkBack and 60 fps remain unverified on a real phone (no Android SDK/device/KVM here, Kotlin compiles only in CI). P06-S06 device list, rename and per-device revoke endpoints, push/WebSocket approval notifications and server-side approval fallback automation beyond the existing gateway paths are not built. P12 destinations, retention/GC, scheduling, restore drills, restore planner and cloud blob upload UI are not built; only the encrypted archive engine, FFI archive create/restore and local stable recovery phrase are implemented. Real Postgres/Redis Rust tests skip locally (no Docker) and run in CI compose.

- 2026-12-26 update: P12 engine (ENG-33..ENG-35) now implemented and tested in `sg-backup`; remaining P12 work is cloud blob upload UI and real device/drill verification. P06-S06 device list/rename/revoke endpoints and UI are implemented; push/WebSocket approval notifications and server-side approval fallback automation beyond existing gateway paths remain unbuilt. ACC-02 Nearby BLE/NFC handshake remains unimplemented (no hardware/platform support).
