# VERIFICATION

Evidence log. Rows are appended by `node tools/verify.mjs` only (run a real command, record its exit code and output tail). A ledger claim for a `proc` row or a phase gate needs a matching PASS row here. Newest at the bottom.

Commands:
- `node tools/verify.mjs run --slice P00-S01 --ids "ENG-01" -- <command>`
- `node tools/verify.mjs note --slice P00-S01 --text "what you checked by hand"`
- `node tools/verify.mjs check`

| Date | Slice | Ids | Command | Result | Output tail |
|---|---|---|---|---|---|
<!-- LOG -->
| 2026-12-18 | P00-S02 | `node tools/gate.mjs` | PASS | ids: ENG-02 ADM-13. PASS registry / / GATE PASSED (out#0df57fb6e4) |
| 2026-12-18 | P00-S01 | `node tools/gate.mjs` | PASS | ids: ENG-01. PASS registry / / GATE PASSED (out#0df57fb6e4) |
| 2026-12-18 | P00-S01 | `bash -lc set -e; . "$HOME/.sargoshi-env.sh"; for t in flutter dart java javac rustc cargo rustup adb sdkmanager emulator node npm git; do command -v "$t" >/dev/null // { echo "MISSING $t"; exit 1; }; done; test -d "$ANDROID_HOME/platforms/android-36"; test -d "$ANDROID_HOME/build-tools/36.0.0"; test -f "$ANDROID_HOME/ndk/27.3.13750724/source.properties"; grep -q "Pkg.Revision = 27.3.13750724" "$ANDROID_HOME/ndk/27.3.13750724/source.properties"; for target in aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-android; do rustup target list --installed / grep -q "$target"; done; emulator -version >/dev/null 2>&1; echo "TOOLCHAIN OK: $(flutter --version --suppress-analytics 2>/dev/null / head -1) / $(dart --version 2>&1) / $(java -version 2>&1 / head -1) / $(rustc --version) / $(cargo --version) / $(adb version / head -1)"` | PASS | ids: ENG-01. TOOLCHAIN OK: Flutter 3.50.3 • channel stable • https://github.com/flutter/flutter.git / Dart SDK version: 3.14.3 (stable) (Tue Dec 8 00:01: (out#b4d333d741) |
| 2026-12-18 | P00-S01 | `bash -lc set -e; . "$HOME/.sargoshi-env.sh"; for t in flutter dart java javac rustc cargo rustup adb sdkmanager emulator node npm git; do command -v "$t" >/dev/null // { echo "MISSING $t"; exit 1; }; done; test -d "$ANDROID_HOME/platforms/android-36"; test -d "$ANDROID_HOME/build-tools/36.0.0"; test -f "$ANDROID_HOME/ndk/27.3.13750724/source.properties"; grep -q "Pkg.Revision = 27.3.13750724" "$ANDROID_HOME/ndk/27.3.13750724/source.properties"; for target in aarch64-linux-android armv7-linux-androideabi x86_64-linux-android i686-linux-androideabi; do rustup target list --installed / grep -q "$target"; done; emulator -version >/dev/null; echo "TOOLCHAIN OK: $(flutter --version --suppress-analytics 2>/dev/null / head -1) / $(dart --version 2>&1) / $(java -version 2>&1 / head -1) / $(rustc --version) / $(cargo --version) / $(adb version / head -1)"` | FAIL | ids: ENG-01.  (out#e3b0c44298) |
| 2026-12-18 | P00-S02 | `node --test infra/scripts/test/handover-viewer.test.mjs` | PASS | ids: ADM-13 SCR-253. ℹ skipped 0 / ℹ todo 0 / ℹ duration_ms 308.697035 (out#df6762d860) |
| 2026-12-18 | P00-S02 | `node tools/check-reality.mjs` | PASS | ids: ENG-02. check-reality: OK (0 source files scanned) (out#34b813baac) |
| 2026-12-18 | P00-S02 | `bash -c printf "// TODO break-and-fix probe\n" > apps/break_probe.dart; node tools/check-reality.mjs; rc=$?; rm -f apps/break_probe.dart; exit $rc` | FAIL | ids: ENG-02. check-reality: 1 violation(s) / apps/break_probe.dart:1 [todo] Unfinished marker or placeholder in production code. / // TODO break-and-fix  (out#a2563aa68b) |
| 2026-12-18 | P00-S01 | `bash -c missing=0; for t in flutter dart java rustc cargo rustup adb sdkmanager emulator; do if command -v "$t" >/dev/null 2>&1; then echo "present $t"; else echo "MISSING $t"; missing=1; fi; done; [ -n "$ANDROID_HOME" ] && [ -d "$ANDROID_HOME/platforms/android-36" ] // { echo "MISSING Android SDK platform 36"; missing=1; }; [ -e /dev/kvm ] // { echo "MISSING /dev/kvm"; missing=1; }; exit "$missing"` | FAIL | ids: ENG-01. MISSING emulator / MISSING Android SDK platform 36 / MISSING /dev/kvm (out#00dc120255) |
