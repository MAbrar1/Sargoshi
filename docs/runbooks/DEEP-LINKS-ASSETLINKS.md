# Deep links and Digital Asset Links (owner runbook)

This runbook covers owner verification and deployment for Sargoshi HTTPS App
Links and passkeys on `https://sargoshi.app`. The code uses the domain
`sargoshi.app` for:

- App Links: `/add`, `/u/{username}`, `/c/{token}` in
  `apps/mobile/android/app/src/main/AndroidManifest.xml`.
- WebAuthn relying party: `SG_WEBAUTHN_RP_ID=sargoshi.app` and
  `SG_WEBAUTHN_ORIGIN=https://sargoshi.app` for the gateway.
- Invite, profile and contact link strings in `apps/mobile/lib/data/sg_contacts.dart`.

## Current result (2026-12-26)

- `sargoshi.app` does not resolve in DNS from this workspace (`getent hosts
  sargoshi.app` returned nothing and `curl https://sargoshi.app/` failed with
  "Could not resolve host").
- `https://sargoshi.app/.well-known/assetlinks.json` cannot be reached for the
  same reason.
- The release signing certificate SHA-256 fingerprints (upload key and Google
  Play App Signing key) are not in this repository.
- Therefore owner verification is **not complete**. It is recorded as an open
  item in `BLOCKERS.md`.

## What the owner must supply

1. Control of the `https://sargoshi.app` domain (DNS A/AAAA or CNAME record to
   the web host that serves `.well-known`). If a different domain is chosen,
   update the manifest host, the Dart link constants, the gateway WebAuthn
   environment variables and this runbook together.
2. The Android signing certificate SHA-256 fingerprints:
   - Upload key: `keytool -list -v -keystore <upload-keystore.jks> -alias <alias>`
     and copy the `SHA256:` value (colon-separated hex).
   - Google Play App Signing key: Play Console > Your app > Setup > App
     integrity > App signing key certificate > SHA-256 certificate fingerprint.
   Add both when the Play-signed APK and locally built APKs must both verify.
3. The Play package name is `app.sargoshi` (already in
   `apps/mobile/android/app/build.gradle.kts`).

## Deployment steps

1. Publish this exact JSON at `https://sargoshi.app/.well-known/assetlinks.json`:

   ```json
   [
     {
       "relation": ["delegate_permission/common.handle_all_urls"],
       "target": {
         "namespace": "android_app",
         "package_name": "app.sargoshi",
         "sha256_cert_fingerprints": [
           "AA:BB:CC:...:FF",
           "11:22:33:...:00"
         ]
       }
     }
   ]
   ```

2. Serve it with HTTP 200, `Content-Type: application/json`, a valid TLS
   certificate and no redirects, login or query string.
3. Set the gateway environment variables to the same domain:
   `SG_WEBAUTHN_RP_ID=sargoshi.app` and
   `SG_WEBAUTHN_ORIGIN=https://sargoshi.app` (defaults in the gateway use these
   values; set them explicitly outside production defaults).
4. Rebuild and install the release/debug APK from the signed build so the
   manifest `android:autoVerify="true"` filter is included.
5. Verify on a real Android device connected with ADB:

   ```bash
   adb shell pm verify-app-links --re-verify app.sargoshi
   adb shell pm get-app-links app.sargoshi
   # Expect: app.sargoshi ... verified
   adb shell am start -a android.intent.action.VIEW \
     -d "https://sargoshi.app/u/ali_123" app.sargoshi
   adb shell am start -a android.intent.action.VIEW \
     -d "https://sargoshi.app/add?invite=sara_k" app.sargoshi
   adb shell am start -a android.intent.action.VIEW \
     -d "https://sargoshi.app/c/validtoken1234567890" app.sargoshi
   ```

   Also test on a clean install (uninstall first) and from a browser link.
   Check that the app opens the public profile or add-friend preview, not the
   browser. Record the result in `docs/quality/DEVICE-RUNS.md` when done.

## Fallback until assetlinks is live

- The manifest also registers the custom scheme `sargoshi://u/{username}`,
  `sargoshi://add?invite={username}` and `sargoshi://c/{token}`. These intent
  filters need no domain verification, so QR codes and pasted links work
  immediately after install.
- `SargoshiApp` normalizes `/...`, `sargoshi://...` and
  `https://sargoshi.app/...` routes in `sgNormalizeDeepLinkRoute`.
- Without a published assetlinks file Android does not auto-open
  `https://sargoshi.app/...` links in the app. Users can still open the link,
  copy it, and paste it into Add a friend; the clipboard banner and QR scan
  remain available.

## Play Install Referrer (GRW-03)

Invite links can survive a fresh install from Google Play. The app reads the
Play Install Referrer once on Android through `com.android.installreferrer`
(2.2) and stores a valid target in the private setting `pending_invite`.
`SargoshiApp` opens `/add?invite=<username>` or `/c/<token>` after the user
has an account and the app is unlocked; the pending value waits through
sign-up and is cleared when the route opens.

Use one of these Play Store referral URLs in the invite share text or an ad:

```text
https://play.google.com/store/apps/details?id=app.sargoshi&referrer=invite%3Dusername
https://play.google.com/store/apps/details?id=app.sargoshi&referrer=link%3Dhttps%253A%252F%252Fsargoshi.app%252Fc%252Ftoken
```

The `referrer` value is URL-encoded. `invite=<username>` and `link=<encoded
contact link>` are both accepted; an unknown or invalid value is ignored and
the app opens normally. The reader has an 8 second timeout, marks the install
check done in private prefs, and never blocks startup. It needs a Play-signed
install; local APK installs and the `sargoshi://` scheme keep working without
it. The Play Console listing link is owner-held, so live Play Store testing is
still an owner/device task.

## Passkeys

Android Credential Manager passkeys for `app.sargoshi` also depend on this
assetlinks file (it binds the app to `sargoshi.app`). Until it is published,
passkey creation and assertion fail with an unavailable error and the screen
shows the recovery-key and one-time-code fallback.
