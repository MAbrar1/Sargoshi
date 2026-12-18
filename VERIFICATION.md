# VERIFICATION

Evidence log. Rows are appended by `node tools/verify.mjs` only (run a real command, record its exit code and output tail). A ledger claim for a `proc` row or a phase gate needs a matching PASS row here. Newest at the bottom.

Commands:
- `node tools/verify.mjs run --slice P00-S01 --ids "ENG-01" -- <command>`
- `node tools/verify.mjs note --slice P00-S01 --text "what you checked by hand"`
- `node tools/verify.mjs check`

| Date | Slice | Ids | Command | Result | Output tail |
|---|---|---|---|---|---|
<!-- LOG -->
| 2026-12-18 | P00-S01 | `bash -c missing=0; for t in flutter dart java rustc cargo rustup adb sdkmanager emulator; do if command -v "$t" >/dev/null 2>&1; then echo "present $t"; else echo "MISSING $t"; missing=1; fi; done; [ -n "$ANDROID_HOME" ] && [ -d "$ANDROID_HOME/platforms/android-36" ] // { echo "MISSING Android SDK platform 36"; missing=1; }; [ -e /dev/kvm ] // { echo "MISSING /dev/kvm"; missing=1; }; exit "$missing"` | FAIL | ids: ENG-01. MISSING emulator / MISSING Android SDK platform 36 / MISSING /dev/kvm (out#00dc120255) |
