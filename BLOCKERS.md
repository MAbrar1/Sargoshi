# BLOCKERS (needs the owner, credentials or a third party)

Every row marked DONE_NEEDS_CREDENTIALS or EXTERNAL_BLOCKED must have its id on a line here. One line per item. `node tools/status.mjs` counts the open lines.

| Item | Needed from | Blocks (ids) | Status |
|---|---|---|---|
| Cryptographer review before launch of docs/architecture/PROTOCOL.md, THREAT_MODEL.md, PQ-RATCHET.md and AUDIT-PREP.md (include: bundle SPK/PQSPK ids and created_at are not signed, OPKs are unsigned; ml-kem 0.3.4 has no independent audit; header-encryption extension; safety-number account id; Vault wrap/index labels; P02-S07 C ABI/state blobs and Dart heap copies) | Owner / external expert | public launch (R-01) | open |
| Native Urdu reviewer for all Urdu copy, Roman Urdu converter, scam packs | Owner | public launch | open |
| Firebase project and FCM server credentials | Owner | push delivery in production | open |
| Real SMS provider account for one-time codes (generic HTTP SMS adapter is built and configured by `SG_SMS_URL`, `SG_SMS_API_KEY`, `SG_SMS_FROM`; owner supplies provider URL, key and sender name) | Owner | production sign-up | open |
| Production SMTP relay account for verification emails (SMTP adapter is built and configured by `SG_SMTP_*`; Mailpit is local development only) | Owner | production email delivery | open |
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
