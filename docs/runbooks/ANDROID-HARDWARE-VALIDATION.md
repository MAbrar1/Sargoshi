# Android hardware validation (owner runbook)

This runbook records the real-device checks for P06-S07 and P06-S08 Android
features. The build workspace has no Android SDK, no `adb`, no emulator and no
attached phone, so the checks below are **NOT RUN** in this workspace. Run each
check on a real Android phone (or an emulator with Play Store) and copy the
outcome into `docs/quality/DEVICE-RUNS.md`.

Prerequisites:

- A debug or release APK installed on the phone: `app.sargoshi`.
- `adb` on the host and USB debugging enabled.
- A second Android phone signed in to the same test account for remote wipe.
- Google Play installed for the install-referrer check.

## 1. Play Install Referrer (GRW-03)

1. Install the build on the phone with a referrer value:
   ```sh
   adb shell am start -a android.intent.action.VIEW \
     -d "market://details?id=app.sargoshi&referrer=invite%3Dsara_k"
   ```
2. Complete install from Play Store, open Sargoshi and sign up.
3. Expected: after sign-up and unlock, the app opens `/add?invite=sara_k`.
4. Check the pending value is cleared:
   ```sh
   adb shell run-as app.sargoshi cat shared_prefs/sargoshi_settings.xml
   ```
   Expected: `pending_invite` is `none` after the add-friend screen opens.
5. Also check `link=` parsing with an encoded `/c/<token>` link, and check
   that a malformed referrer does nothing.

## 2. Per-account notification channels (ACC-08)

1. Sign in to one account, then add a second account and switch to it.
2. Inspect channels:
   ```sh
   adb shell cmd notification list_channels app.sargoshi
   adb shell dumpsys notification --noredact | grep -A10 sg_account_
   ```
3. Expected: one channel for each account with id `sg_account_<accountId>`, the
   account name as the channel name, and the localized description from the ARB
   file (English or Urdu). Check the channel description is not hard-coded.
4. Switch the system language to Urdu, add or switch an account and confirm the
   new channel description is Urdu.

## 3. Biometric remote wipe (ACC-16, STC-11)

1. On phone A open `/you/devices`, select a linked phone B.
2. Set STC-11 to Always or choose sign out and wipe in Ask mode.
3. Confirm the erased-data list and pass the biometric prompt.
4. Expected: phone A shows the wipe queued notice. Phone A does not sign phone B
   out before the wipe request.
5. On phone B, reconnect to the network and open Sargoshi. Expected: after the
   undo window, phone B verifies the signed wipe, acknowledges with a receipt,
   clears chats, keys, contacts, accounts and snapshots, then shows the ALR-20
   wiped notice on the next unlocked open.
6. Try a tampered wipe command (change a byte in the stored signature on a debug
   build). Expected: the app does not acknowledge or erase data.

## 4. Inactive account reminder (ACC-18)

1. Open `/security/inactive`, choose 6, 12 or 24 months and save.
2. Tap `I am still here` and confirm the timer resets.
3. With a server test clock, move `last_seen_at` so 30, 7 and 1 day remain and
   confirm the device shows the matching reminder banner and the email arrives.

## Recording

Add a row per run to `docs/quality/DEVICE-RUNS.md` only after it really ran:

```
GRW-03 | <phone model> | <android version> | adb install referrer check | PASS
ACC-08 | <phone model> | <android version> | adb cmd notification list_channels app.sargoshi | PASS
ACC-16 | <phone model A+B> | <android version> | two-device biometric wipe | PASS
```
