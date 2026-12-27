# DEVICE RUNS

Evidence for rows that need real hardware or an emulator. A line is valid only if a command was actually run and its outcome copied here. `check-registry` accepts `<ID> ... PASS`.

| ID | device | android | command | result |
|---|---|---|---|---|
GRW-03 | none (no adb/device/ANDROID_HOME in VM) | n/a | Play Install Referrer adb check | NOT RUN — runbook docs/runbooks/ANDROID-HARDWARE-VALIDATION.md; owner phone required
ACC-08 | none (no adb/device/ANDROID_HOME in VM) | n/a | adb cmd notification list_channels app.sargoshi | NOT RUN — runbook docs/runbooks/ANDROID-HARDWARE-VALIDATION.md; owner phone required
ACC-16 | none (no second device/adb in VM) | n/a | two-device biometric remote wipe | NOT RUN — runbook docs/runbooks/ANDROID-HARDWARE-VALIDATION.md; owner phones required
