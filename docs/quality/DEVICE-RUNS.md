# DEVICE RUNS

Evidence for rows that need real hardware or an emulator. A line is valid only if a command was actually run and its outcome copied here. `check-registry` accepts `<ID> ... PASS`.

| ID | device | android | command | result |
|---|---|---|---|---|

## NOT RUN — pending Android hardware

These checks were **not run**: this VM has no Android SDK, `adb`, emulator, KVM
or phone. Do not claim them as passed. Run the steps in
`docs/runbooks/ANDROID-HARDWARE-VALIDATION.md` and add a real table row after a
run.

| Item | device | android | status |
|---|---|---|---|
| GRW-03 Play Install Referrer on a Play-signed install | none | none | NOT RUN |
| ACC-16 notification channels per account | none | none | NOT RUN |
| ACC-16 biometric remote wipe and ALR-20 on device | none | none | NOT RUN |
| TalkBack order, RTL and 60 fps on low-end reference phone | none | none | NOT RUN |
