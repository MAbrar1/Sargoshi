# Android hardware validation runbook

Run these checks on a real Android phone (or an emulator with Play Store for the
referrer). The build agent VM has no Android SDK, `adb`, emulator, KVM or phone,
so the checks below are **NOT RUN** and no result line is claimed in
`docs/quality/DEVICE-RUNS.md`.

Prerequisites:

- A debug or release build installed on the phone:
  `cd apps/mobile && flutter build apk --debug && adb install -r build/app/outputs/flutter-apk/app-debug.apk`
- The gateway running where the phone can reach it, and the phone signed in to a
  test account for the notification and wipe checks.
- `adb` available on the host and the phone unlocked.

## 1. Play Install Referrer (GRW-03)

1. Install the app fresh on a phone with the Play Store (`adb uninstall app.sargoshi.app` first).
2. Run the install referrer check with a test invite link:
   `adb shell am start -a android.intent.action.VIEW -d "https://sargoshi.app/add?invite=ali_123"`
   or install from an internal testing track with `utm_source`/`referrer` value
   `invite=ali_123`.
3. Open the app. Pass criteria: `pending_invite` is set once, the app does not
   block first paint for more than the 8 s timeout, and after sign-up and unlock
   the app opens `/add?invite=ali_123` once.
4. Run `adb logcat -s SargoshiPlatform` and check there is no crash or ANR from
   the Play Install Referrer service binder call when Play Store is missing.
5. Record the device, Android version, command and outcome here and in
   `docs/quality/DEVICE-RUNS.md`.

## 2. Notification channels (ACC-16, STC-11)

1. Sign in to account A. Open Android Settings → Apps → Sargoshi → Notifications
   and confirm the account channel `sg_account_<accountId>` exists with the
   account display name.
2. Add a second account B and confirm a second channel exists. Switch accounts
   and confirm the active account channel is the one used for its notifications.
3. Revoke notification permission and confirm the app still opens without a
   crash and shows the permission-denied state where relevant.
4. Record the device, Android version, command and outcome.

## 3. Biometric remote wipe (ACC-16, ALR-20)

1. On phone A sign in to the test account. On phone B (or the gateway test
   helper) request a remote wipe for phone A through `/v1/devices/{id}/wipe`.
2. On phone A, confirm the wipe prompt needs biometrics and that a failed
   biometric check does not queue the wipe.
3. Approve the wipe with biometrics and confirm the receipt is sent, the undo
   window behaves as tested on host, and on the next connection phone A signs
   out, erases chats, keys, contacts and account rows, and clears platform keys.
4. On the next unlocked open of phone A confirm the ALR-20 notice shows once
   with Sign in again and Learn more.
5. Kill the app during the wipe and reopen it. Pass criteria: the Android
   Keystore alias, wrapped DB key prefs, and SQLCipher files are gone or the
   interrupted wipe finishes and the ALR-20 notice still shows.
6. Record the device, Android version, command and outcome.

## What cannot be verified here

- No device is attached in this VM, so all three checks above stay **NOT RUN**.
- TalkBack order, RTL rendering on hardware, 60 fps on the low-end reference
  phone and Play-signed installs remain unverified on hardware.
