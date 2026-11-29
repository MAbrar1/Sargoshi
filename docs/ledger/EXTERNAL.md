# EXTERNAL (needs the owner, credentials or a third party)

Every row marked DONE_NEEDS_CREDENTIALS or EXTERNAL_BLOCKED must have its id on a line here. Keep one line per item.

| Item | Needed from | Blocks (ids) | Status |
|---|---|---|---|
| Independent cryptographer review of docs/architecture/PROTOCOL.md | Owner / external expert | public launch (R-01) | open |
| Native Urdu reviewer for all Urdu copy, Roman Urdu converter, scam packs | Owner | public launch | open |
| Firebase project and FCM server credentials | Owner | push delivery in production | open |
| Google Play developer account, signing keys, Data safety form, CSAE standards page | Owner | release | open |
| Offline release key for direct APK channel | Owner | release | open |
| LiveKit / TURN deployment and TLS domain | Owner | calls in production | open |
| Object storage and database hosting | Owner | production | open |
| Trademark search for the Sargoshi name and logo | Owner / counsel | launch | open |
| Real-device matrix for Vault leak harness (LKV-*) | Owner / testers | Vault claims | open |
| Lawyer review of privacy policy, terms, PTA position | Owner / counsel | launch | open |
| Machine with Flutter, Dart, Android SDK platform 36 + NDK, Rust Android targets, Docker, emulator or phone (P00 toolchain check, P01 and all Flutter/Kotlin phases, device evidence) | Owner | P01, P05-P11 UI, P15-P18 UI, all DEVICE-RUNS rows | open |
| Argon2id calibration: time `derive_pin_key` on a mid-range Android phone and choose memory, iterations and parallelism that take 250 to 500 ms, never below the OWASP minimum (19 MiB, 2, 1) | Owner (needs a phone) | P10 Vault unlock and P16 backup defaults | open |
