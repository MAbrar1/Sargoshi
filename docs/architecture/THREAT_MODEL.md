# Sargoshi threat model (P02 crypto core)

Status: P02-S08 baseline for the crypto core. It describes what the P02 code
protects, what it does not protect yet, and what the owner or a cryptographer
must review before launch.

## 1. Assets

- Account identity keys (Ed25519 signing and X25519 DH), signed prekeys,
  post-quantum ML-KEM-768 prekeys, one-time prekeys and session secrets.
- Message plaintext, message keys, skipped message keys and session state.
- Vault master key wrapped under the PIN-derived and hardware-derived unlock
  key; backup key derived from a 24-word recovery phrase.
- Safety number and verification QR payload used to compare identities.
- Service metadata: sender, recipient, timing, message size, prekey ids.

## 2. Adversary capabilities

The core assumes the server and network are untrusted for message
confidentiality and key authenticity. A network or server adversary can:

- read, delay, reorder, duplicate, drop or truncate any wire bytes;
- substitute bundles, prekeys or initial messages;
- strip optional post-quantum prekeys or one-time prekeys from a bundle;
- alter unsigned bundle metadata (`id`, `created_at`, OPKs);
- observe message sizes, header fields when plain headers are used, and timing.

A local adversary with access to app storage or memory is outside the P02
boundary. The application must store session state and secrets in SQLCipher and
use the Android Keystore for hardware-backed keys; those storage layers arrive
in later slices. Neither P02 nor the tests claim a hardened runtime against a
compromised operating system.

## 3. Mitigations in P02

| Threat | Mitigation | Limit |
|---|---|---|
| Server swaps identity or signed prekey | Ed25519 bundle signatures over DH identity, SPK and PQSPK; initiator verifies all before handshake | SPK/PQSPK `id` and `created_at` are unsigned; OPKs are unsigned |
| Post-quantum downgrade | Bundle without PQSPK is rejected with `DowngradeDetected`; first message is authenticated | PQ ratchet is not implemented, so long-term post-quantum forward secrecy is absent |
| One-time prekey replay / burn | `accept_session` authenticates the first ratchet message under the handshake AD before consuming the OPK; replay after consumption fails `PreKeyMismatch` | OPK-less initial messages need a transport replay cache (not built in P02) |
| Tampered or reordered messages | AEAD over `AD || header`; header encryption option; skipped keys keyed by ratchet key and message number; strict parsers | Plain header leaks routing metadata; encrypted header is optional |
| Message replay | Used header and skipped-key removal checks return `ReplayDetected`; failed AEAD does not mutate state | A full transport-level replay cache for initial messages is still required |
| Memory DoS from skipped keys | At most 1,000 skipped keys per chain step and 2,000 cached keys per session; parser length checks reject trailing or oversized input | Argon2id and ML-KEM resource costs still need phone measurement |
| Secret copies in memory | `SecretKey` and X25519 secret zeroize on drop; padded plaintext and HKDF IKM use `Zeroizing`; no `Debug`/`Display` on key types; no secret logging | Allocator copies and operating-system swap are outside this guarantee |
| Weak Vault PIN stretching | Argon2id v1.3 with random 16-byte salt and OWASP minimum enforced; parameters live in the versioned blob | Target 250 to 500 ms on a mid-range phone is unmeasured (no phone); PIN entropy is user-dependent |
| Recovery phrase loss or corruption | BIP-39 24-word English phrase with checksum validation; key derived from the bound entropy with a domain label | Losing the phrase loses the backup; no key escrow exists by design |

## 4. Trust boundaries

1. **Phone app / Rust core**: callers pass plaintext and associated data into
   `sg-crypto`; keys never leave the core except through explicit secret blobs.
   `sg-ffi` exposes a plain C ABI over byte buffers with pointer/length checks,
   stable numeric errors and `catch_unwind`; output buffers are cleared by
   `sg_free`. The Dart bridge runs every call on worker isolates. Limit: Dart
   heap copies of returned secret/plaintext bytes cannot be zeroized, and
   persisted blobs rely on SQLCipher storage in later phases.
2. **Core / transport**: the server relays opaque `sg-proto` payloads. The
   protocol parsers must treat every input as hostile and must not panic;
   `check-fuzz.mjs` compiles fuzz targets for every parser.
3. **App storage**: `RatchetState` serialisation has no MAC. It relies on
   SQLCipher encryption and integrity at rest. A caller that stores the blob in
   plaintext weakens the guarantee.
4. **Human verification**: safety numbers are 60 digits generated from both
   parties' account identifiers and identity signing keys. Users must compare
   them out of band; P20 builds the UI and key-change warning.

## 5. Known gaps and launch risks

- R-01: no independent cryptographer review yet; `ml-kem` 0.3.4 has no
  published independent audit; bundle metadata signature coverage has an open
  design question (D-42).
- No sparse PQ ratchet (design note in `PQ-RATCHET.md`), no sealed sender, no
  message franking, no backup chunk encryption.
- No phone or emulator hardware here, so Vault Argon2id timing (250 to 500 ms)
  and phone performance baselines are unmeasured.
- Safety numbers are not Signal-compatible; the account identifier input is
  explicit and needs product/cryptographer agreement.
- RNG failures map to `RandomnessUnavailable`; a compromised OS RNG cannot be
  detected by this code.
- The Dart side receives secret blobs and plaintext as ordinary `Uint8List`
  values; Dart cannot guarantee zeroization of garbage-collected copies. The
  Dart bridge runs calls on worker isolates and never on the UI isolate.

## 6. Out of scope for P02

Group/MLS messaging, backup storage and restore flows, Vault file formats,
calls, AI features, notification content, account recovery approval and
registration lock. Their threat models arrive with their phases.

## 7. Gateway services (P04)

- Reports are stored as sent by the reporter and labelled `unverified`; message franking is a later upgrade (SAF-10), so moderators cannot prove a reported message was really sent. Reports about a deleted account remain as moderation records with the account references cleared; reports written by a deleted account are removed.
- Backup blobs are opaque ciphertext: the server never parses them. The account row keeps only a verified email address for the 24-hour new-device approval fallback email; phone identifiers remain HMAC-only. The short-lived registration-token copy of the email is cleared on use.
- Remote wipe commands are signed by the requesting device's Ed25519 identity key and verified by the target device with the requesting device's public key from the account bundles; the gateway cannot forge a wipe command without that device key. A device that never reconnects keeps its local data until it does.
- Push payloads carry no sender, text or count (D-63). APNs is the trait default until P21B.

### 7.1 Scheduled and repeating sealed envelopes

- The server learns the sender account and device, the recipient username and account, target device UUIDs listed in the sealed envelope wrappers, each envelope's byte length, the release time, optional repeat interval/end time, every release time and which device queues received an envelope. It does not learn plaintext, chat content or message keys; envelope bytes stay opaque.
- The sealed batch is stored in object storage under a random server key and deleted after its final release or cancellation. The database keeps sender, recipient, schedule timestamps and a release count after completion.
- **Limit:** repeating schedules release the same stored sealed envelopes at each interval because the server has no keys to re-seal them. A client that needs fresh ratchet keys must upload freshly sealed envelopes for a repeat or replace the schedule. The server can refuse, delay or drop releases; it only promises a best-effort queue append, and a crash between the queue append and the database update can duplicate a release. Clients must reject replayed ciphertext at the protocol layer.

### 7.2 Safety check-in timers

- The server learns the owner account, deadline, heartbeat times, timer interval, target device UUIDs in the pre-sealed envelopes, envelope byte lengths and, at expiry, the trusted contacts' queue activity. It does not learn plaintext or live location; the pre-sealed envelopes are opaque.
- The payload object is deleted after release or cancellation. A heartbeat only updates the deadline and heartbeat timestamp; optional `extend_s` adds at most 30 days and is idempotent through the request key. All writes are rate-limited.
- **Limit:** the check-in timer is best effort and depends on the phone, network, battery, server availability and database clock. The 5-second release worker can be late, the server can fail to release, and anyone who can modify the database can change a deadline. It is not a guarantee of delivery or a substitute for emergency services. The server learns the timing and recipient queue activity; it does not learn the message content.

### 7.3 Signed update manifest and bridge list

- Ed25519 private keys stay offline; the gateway reads only signed JSON files and public verifying keys from environment-configured paths. The manifest signature covers version, APK URL, APK SHA-256, signing certificate fingerprint, release notes and minimum version. The bridge signature covers version, update time and every address/fingerprint pair. Both are verified at startup with strict Ed25519 checks and invalid files stop startup.
- `GET /v1/updates/manifest` rejects a lower version than the stored highest served version and a lower version than the caller's `current_version` with 409 `manifest_rollback`; the server records the highest served version in `update_manifest_state`.
- **Limit:** a compromised server can withhold updates or serve an older manifest only until the persisted maximum blocks it; the client must still verify the offline signature, monotonic version, APK hash and signing certificate fingerprint and show the fingerprint to the person. The server does not verify APK downloads. A compromised bridge-list server can withhold or replay the list; clients must verify the offline signature and display the bridge fingerprint. The endpoints are public and reveal client IP, request time and version query to the gateway.

## 8. Client local database (P05)

- The local SQLCipher database is encrypted at rest with a random 256-bit key. On Android the key is wrapped by an AES-256-GCM Android Keystore key (`sargoshi_database_key_v1`) and only the wrapped bytes are stored in private preferences; Dart receives raw key bytes and zeroizes them on release. The raw SQLCipher hex string is transient in Dart memory, cannot be zeroized as a string, and is never logged, shown in alerts or written to files on Android.
- **Limit:** desktop builds and host tests use `FileSgDatabaseKeyStore` with an owner-only `database.key` file (chmod 600); this is not hardware-backed. A rooted or compromised device, a debug build, or a memory dump while the database is open can recover the key and plaintext. There is no key rotation or re-key flow yet.
- WAL and `synchronous=FULL` protect committed data on power loss or SIGKILL; the outbox message and its outbox row commit in one transaction. SQLite WAL sidecars (`-wal`, `-shm`) sit next to the encrypted database and use the same encryption. Snapshots are `VACUUM INTO` copies of the encrypted database and use the same key; they share the device and are not separately encrypted or off-device.
- On an integrity failure the runtime quarantines the corrupt file as `sargoshi.db.corrupt-<ms>`, restores from the newest snapshot that passes `PRAGMA integrity_check`, or rebuilds an empty database. The corrupt file is kept on the device until removed by a later cleanup; receipts in it remain encrypted.
- ALR-25 and the `security_alerts` rows store only the alert id, severity, localisation keys, timestamps and repair counts or step names; they hold no message content or keys. The `/repair` screen shows progress and counts, not row data.
- The daily check runs at most once per 24 hours; `run_now` (STN-15) defers checks to an explicit Run backup check action. A damaged database that opens but returns wrong rows (logical corruption) is not detected by `PRAGMA integrity_check`; restoring from backup is the recovery path.

## 9. Client transport, outbox, key rotation and Safe mode (P05-S02 to P05-S04 follow-ups)

- Worker isolates receive only sendable bytes and strings; the database integrity worker gets the SQLCipher key as hex across the isolate boundary and returns only a boolean. Worker errors return a short type name, never payload data.
- Logs are structured and redacted before ring-buffer storage: tokens, emails, phone-like numbers, long hex keys and secret assignments are replaced, and error entries keep only typed codes. Diagnostics bundles contain version, mode, crash count, database phase and redacted log entries; they never include message content, addresses, keys or tokens.
- Outbox retries reuse the message id as `Idempotency-Key`; the server drops duplicates, and delivery is per-chat FIFO. A permanent 4xx or 30-day age marks the message `failed` instead of retrying forever.
- Key rotation snapshots first, rekeys database and snapshots to a new 256-bit key, verifies both, then saves the wrapped key; a save failure rolls back. The recovery-phrase handoff encrypts the database key with the Rust core backup primitives (ChaCha20-Poly1305, AAD `Sargoshi/DBKeyHandoff/v1`) and never stores the phrase. Recovery stores the key only after decrypting and verifying; a wrong phrase or tampered envelope throws and leaves the key store untouched.
- The five-minute crash window and crash candidates live in private app preferences on Android; Safe mode keeps chats readable, hides extras and offers a redacted diagnostics bundle. There is no clock tamper resistance for crash timestamps.

## 10. Composer journal, settings catalogue and Safe mode actions (P05-S04 and P05-S06)

- Composer drafts (unsent text, reply target and attachment ids) live only in `composer_journals` inside the SQLCipher database (schema v3). They are written through the same key, WAL and integrity checks as messages; no draft text, attachment id or reply id is logged. `SgComposerJournal` keeps only the latest pending values in memory and writes them within 300 ms; a write failure stores the error type for diagnostics, not the draft. Drafts are removed when sent or discarded; they stay in snapshots until the snapshot rotates out.
- The generated settings catalogue is engine data from the repository CSV; it stores no user values. Overrides live in memory until the settings persistence slice (P18) stores them; scope validation rejects an override whose scope the setting does not support.
- Manual "Restart in Safe mode" (STN-14) records ALR-24 with `manual: true` and turns Safe mode on in the current session. It does not add crash candidates, so a manual Safe mode start alone does not count toward the crash-loop breaker; Restart normally clears crash history as before.

## 11. Instant start cache (P05-S05)

- `startup_cache.json` in the app support directory holds only the five
  startup settings values, non-identifying device facts (RAM size, low-RAM
  flag, SoC vendor/model, SDK level and thermal status) and Safe mode flags
  (active, recent crash count, database failed). It never stores message
  content, attachments, tokens, account identifiers, keys or recovery data.
- Reads validate the version, shape and database check-mode value; any I/O
  error, invalid JSON, truncation or type mismatch is treated as a cache miss
  and the app reads fresh values from the platform bridge. Writes use a
  temporary file and rename. A corrupt cache can only delay fresh settings
  until hydration finishes, not bypass Safe mode or the database integrity
  gate: `SgStartupGate` still runs after the first frame before the runtime is
  marked healthy.
- The cache file stays inside the app's private support directory, which is
  protected by the same OS sandbox as the encrypted database key file.

## 12. Sign-up and age gate (P06-S01)

- The gateway sees the phone number or email identifier, the chosen channel, request times and IP address when it sends a one-time code. For phone identifiers only an HMAC is stored; the code is sent through the configured SMS, SMTP or voice adapter. SMS text contains the 6-digit code and an optional 11-character app hash for Android SMS Retriever, never a link or account data. The code and app hash are redacted from configuration debug output.
- The registration token and the returned access and refresh tokens are stored only in the SQLCipher `local_accounts` row on the device; the device identity seed, prekey secrets, tokens and account ids are never logged or shown in alerts. The app hash is public (derived from package name and signing certificate), not a secret.
- The age gate collects the date of birth on the device only. It sits in the encrypted `age_profiles` row together with the age band and the chosen default-setting ids; the server receives only `age_band` through `PUT /v1/accounts/age-band`, and date-of-birth fields are rejected. No ID or document is requested or uploaded.
- **Limit:** the age band is self-declared and can be set once per account; the server locks it after the first write but cannot verify the date of birth, and a reinstall or new account can declare a different band. Parent-managed accounts (SAF-12) are only explained on the screen, not yet enforced by a parent account. SMS Retriever auto-fill depends on Google Play services on the phone; without it the code is still typed by hand. The 30-second resend timer is a client back-off only; the server rate limit remains the enforcement point.

## 13. Username, profile, status and cards (P06-S02)

- Usernames are validated and reserved on the gateway. `GET /v1/accounts/username` and `PUT /v1/accounts/username` require authentication and rate limits; the old username is reserved for the changing account for 30 days, while other accounts get `reserved` or `taken`. Burner usernames are also blocked. The client cannot bypass the cooldown: it only displays the remaining seconds returned by the gateway and the local calculation.
- Profile, status and card data are stored only in the encrypted SQLCipher `profiles` and `statuses` rows on the device. Photo and name-pronunciation audio stay as local file paths or bytes in the encrypted database; they are never sent to the gateway by this slice. Visibility is enforced client-side from the stored per-field visibility values, with a preview by audience; a later sharing slice must re-check visibility before exposing fields externally.
- The share card QR encodes only the public profile URL `https://sargoshi.app/u/<username>`; it contains no keys, tokens or private fields. Sharing the rendered PNG uses the platform share sheet and stores no extra copy beyond the OS share flow.
- Status text and emoji are local-only and include an end time; expired statuses are hidden by `isActiveAt`. Profile and status writes bump the identity revision so the shell reloads without cross-feature imports.
- The instant-start cache still contains no account identity, profile, status or username data; the shell shows the welcome card until the encrypted runtime starts and providers reload. Native media capture, selection, sharing and printing remain behind the platform bridge and are exercised only through the debug/CI Android build.

## 14. App lock and registration lock (P06-S03)

- The app lock (PRV-14) is separate from the Vault lock and uses its own 6-digit PIN with a random 16-byte salt and an Argon2id verifier stored in private app preferences (`app_lock_credential`). The PIN and derived verifier are never logged. Derivation runs inside the Rust core on a worker isolate.
- Wrong PINs add a persisted delay: 0 s for the first four wrong tries, then 30 s, 60 s, 120 s, 240 s and a 5 minute cap. During the delay the controller refuses PIN and biometric attempts without deriving a verifier. Delays and failed-attempt counts survive process death.
- The lock is on at every process start while a lock mode is stored, so killing and reopening the app returns to the gate. Lock-after presets (Immediately, 1 min, 5 min, 30 min; default 1 min) lock on pause/resume when the chosen time has passed. The gate replaces the whole app shell before shell content is built.
- Biometrics use the Android framework `BiometricPrompt` on API 28+ after checking a secure lock screen and enrolled biometrics; API 26 to 27 and unavailable devices fall back to the PIN keypad. A failed or cancelled prompt leaves the PIN fallback. The biometric result comes from the platform channel and cannot unlock a PIN-mode lock.
- Limits: the lock protects the UI and app content, not the SQLCipher database key, which stays wrapped by the Android Keystore for the app process. Preferences are app-private but not hardware-backed beyond the OS sandbox; a rooted or physically attacked unlocked device is out of scope for this slice. Forgetting the PIN has no in-app reset because that would bypass the lock; clearing app data removes the lock and the local data together.
- Registration lock (ACC-09, STC-03): the PIN is sent only to the authenticated gateway `PUT /v1/accounts/registration-lock`, hashed there with Argon2id and checked before one-time code verification. The client keeps no hint and no recovery copy and says so. The client stores only whether the lock is on and when it was last confirmed in private preferences; it shows a re-enter reminder after 14 days. The gateway limits lock changes to 5 per hour per account and returns 429 with `Retry-After`, which the screen shows. Removing the lock asks for confirmation.
- Native `BiometricPrompt` code compiles only in the Android build; this VM has no Android SDK or phone, so the host tests exercise the platform boundary through a test implementation and the policy logic directly.

## 15. Account security: recovery key, passkeys and registration lock status (P06-S04)

- The 24-word recovery phrase and its derived backup key never leave the device. The device sends only a 32-byte verifier (Argon2id over the phrase with fixed salt `sargoshi-rec-key`) to `PUT /v1/accounts/recovery-key`; the gateway stores an Argon2id hash of that verifier and compares in constant time at `POST /v1/auth/recovery`. Sign-in is rate limited 10 per 15 minutes per identifier and returns the same 401 for unknown, missing or wrong keys. Recovery-kit QR payloads contain the words (`sargoshi://recovery/v1?phrase=...`), so anyone who sees the paper or QR can sign in: the UI says so and the phrase is never logged. The stable recovery phrase is stored in the encrypted SQLCipher `recovery_keys` row so the Recovery Kit words do not rotate; it stays inside the database encryption boundary, is never sent to the server, and the device sends only the Argon2id verifier. The backup engine derives per-chunk keys from the backup key for encrypted archives (D-84).
- Registration-lock status (`GET /v1/accounts/registration-lock`) is authenticated and rate limited 60/min. Changing or removing an existing PIN requires the current PIN in the request body (400 `registration_lock_current_required` or `invalid_registration_lock_current`); PUT and DELETE are limited to 5/h per account.
- Passkeys and security keys use Android Credential Manager; only credential id, display name, kind, creation time, test time and last-use time are stored locally in private preferences. No private key or biometric data reaches Dart or the network. Passkey sign-in currently does not verify the assertion at the gateway: that server-side WebAuthn verification is a known gap, and recovery-key or one-time-code sign-in remains the fallback. If a key is lost, support cannot recover it.
- Native Kotlin code is compiled only in CI. Hardware passkey, USB-C/NFC security key, QR scanner, TalkBack and 60 fps behaviour remain unverified on a device.

## 16. Message scheduling, reminders, message info and wallpapers (P07A-S05)

- Scheduled messages and time capsules are sealed on the sender device before upload. The gateway stores opaque sealed envelopes and only the recipient account, the sender, the release time and the optional repeat rule; it has no keys and cannot read message bodies. Cancellation is authenticated and owner-checked by the gateway.
- Scheduled send is enforced by the gateway, which queues the stored envelopes at `release_at` even when the sender is offline. **Limit:** a time capsule is delivered immediately and its `opens_at` value travels inside the sealed payload. Because the recipient device holds the decryption key, the cover until the open date is a client-side lock: it hides the body from the normal UI and from notifications, but a modified client can reveal it early. The capsule is not a cryptographic time lock and gives no protection against the recipient.
- Reminders store the message id, chat id, a short preview text and the reminder time in the encrypted database, and register an inexact local alarm through `AlarmManager`. The reminder channel `sg_reminders` uses the app's normal notification visibility; it does not bypass Do Not Disturb or Focus profiles, and a denied notification permission drops the notification. The server is not told about reminders, and reminder content stays on the device.
- Message info reads per-member delivered and read receipts from the local encrypted `message_receipts` table and does not call the network for receipt data beyond the existing message state. Group membership is not yet wired (P14); the sheet is tested with supplied member lists. Above 50 members the sheet shows counts only and no per-person list.
- Wallpapers are static token-only paintings with no image files, network fetches or disk reads on the UI isolate. Per-chat wallpaper and accent choices, and the global Message info switch, contain no personal data; the switch is stored as `message_info` on/off in private platform preferences and validated in Kotlin.
- The Kotlin alarm, receiver and notification code compiles only in the Android build; hardware rows for alarms and notifications (GRW-03, ACC-08, ACC-16) remain NOT RUN because this VM has no Android SDK or phone.

## 17. Organisation and identity: stars, saved, pins, labels, personas and burners (P07A-S06)

- Starred messages, pins, labels, personas, saved items, tags and media metadata live in the encrypted local database and add no network surface.
- Saved Messages quick capture from the Android share sheet copies shared files into private app storage (`filesDir/quick_capture`, max 25 MB) and text up to 32k chars. The pending payload is JSON in private SharedPreferences and is removed on read. The app accepts only `text/plain`, `image/*`, `audio/*`, `video/*` and `application/pdf`; unreadable shares are ignored, and content is not logged.
- Burner usernames are created, listed, extended once and revoked through authenticated gateway endpoints. The extend endpoint is owner-checked and rejects a second extension (409). The gateway stores only username, owner, timestamps and the extended flag, no message content. Expiry archives local chats; it does not delete server data.
- Personas are local profile overlays (name, photo, bio, colour ring) and do not change account identity or keys; a misleading persona is a social risk, not an authentication bypass.
- Limits: burner countdown uses device time; auto-extend works once; Kotlin share and widget code compiles only in the Android build; hardware rows GRW-03, ACC-08 and ACC-16 remain NOT RUN because this VM has no Android SDK or phone.
