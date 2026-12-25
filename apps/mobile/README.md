<!-- @summary Sargoshi Flutter Android client shell. -->
# apps/mobile
Flutter Android app for Sargoshi (application id `app.sargoshi`).
Dart source lives under `lib/`; design tokens are generated into `lib/core/theme/generated/sargoshi_tokens.g.dart` by `node tools/gen-tokens.mjs`.
Run `flutter pub get`, `flutter analyze --fatal-infos`, and `flutter test` from this folder with the toolchain environment loaded.
## Local database (P05-S01)
- Drift 2.36.0 on SQLCipher 4.21.0 community through `sqlite3` 3.9.3: `hooks.user_defines.sqlite3.source: sqlcipher` in `pubspec.yaml` makes the native-asset hook build/use SQLCipher on host and Android; `dart run` pure-Dart tools must not import `package:flutter`.
- App startup opens `sargoshi.db` in the application support directory, checks `PRAGMA integrity_check`, snapshots healthy databases to `backups/snapshot_<ms>.db` (3 kept) and repairs from the newest valid snapshot on failure.
- Android key custody is in `android/app/src/main/kotlin/app/sargoshi/MainActivity.kt` (Keystore alias `sargoshi_database_key_v1`, wrapped key in prefs `sargoshi_db_key`); desktop/host uses `FileSgDatabaseKeyStore` in `lib/data/sg_database_key_file.dart`.
- Regenerate Drift code: `dart run build_runner build --force-jit --build-filter="lib/data/sg_database.g.dart"`.
- Golden databases for schema versions 1 and 2 live in `test/data/golden/`; regenerate only when a schema version is frozen: `dart run tool/generate_golden_dbs.dart --force` (test-only key in `test/support/sg_golden_database.dart`).
- Tests: `flutter test test/data` covers golden migrations, engine/key custody, health and repair, STN-15 setting, benchmark and 200 SIGKILL writes; `flutter test test/app/database_repair_screen_test.dart` covers SCR-185 and ALR-25.
## App lock and registration lock (P06-S03)
- Whole-app lock (`PRV-14`, `/lock`): mode `Off`, `PIN` or `Biometrics` with a 6-digit PIN (Argon2id verifier through the Rust core on a worker isolate), lock-after presets `Immediately`, `1 min`, `5 min`, `30 min`, persisted wrong-PIN delays and a gate that covers the shell from process start. Biometrics use Android `BiometricPrompt` (API 28+, PIN fallback). Settings keys in `MainActivity.kt`: `app_lock_mode`, `lock_after`, `app_lock_credential`, `app_lock_failed_attempts`, `app_lock_next_attempt_ms`.
- Registration lock (`ACC-09`, `/security/reglock`): set, change, re-enter and remove the PIN through `PUT`/`DELETE /v1/accounts/registration-lock`; hint-free copy and a 14-day re-enter reminder. Local status keys: `reg_lock_enabled`, `reg_lock_last_confirmed_ms`.
- Tests: `test/data/app_lock_test.dart`, `test/app/lock_screen_test.dart`, `test/app/lock_golden_test.dart`.

## Account security (P06-S04)

- `/you/recovery` (SCR-008): 24-word Recovery Kit, QR, save/print, three-word quiz, STC-05 Allow/Disallow. Words rotate each visit; only timestamps are stored.
- `/signin/recovery` (ACC-13): word autocomplete, per-word checksum feedback, QR scan, gateway `POST /v1/auth/recovery`; stops at the accepted state until P06-S06 device linking.
- `/security/passkeys` (SCR-018): named passkeys and security keys, test, last use, remove, recovery/code fallback; Android uses Credential Manager. Server-side assertion verification is not built yet.
- `GET /v1/accounts/registration-lock` and current-PIN checks on `PUT`/`DELETE` are covered in `test/data/app_lock_test.dart` and `test/app/lock_screen_test.dart`.
