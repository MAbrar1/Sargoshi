## 8. The Private Vault

### 8.1 What the Vault is

The Vault is a separate, locked space inside Sargoshi for everything private: chats, photos, videos, audio, voice notes, files, notes, contacts and ID scans. It has its own lock, its own keys and its own storage. **Items in the Vault never appear in the phone gallery, Google Photos, file managers, system search, recent apps, notifications, widgets, shortcuts, clipboard history, Android backups, or the app's own global search.** That promise is the product, so Section 8.6 turns it into a leak matrix and Section 8.10 turns it into automated tests that must pass on every build.

**Relationship to other protections.** App lock (PRV-14) locks the whole app. The Vault has a stronger and separate lock inside it. Android's own Private Space (introduced in Android 15, as far as I know) is an alternative at the system level; Sargoshi works inside it, but apps in a locked Private Space are stopped, so notifications will not arrive until it is unlocked (unverified, test before advising users).

### 8.2 What lives in the Vault

| Area | Registry | What it holds | Viewer | Notes |
| --- | --- | --- | --- | --- |
| Gallery | VLT-02 | Photos, videos, GIFs | In-app viewer, pinch zoom, swipe, slideshow. Video through a decrypting player | Albums, favourites, privacy blur grid (VLT-23), encrypted thumbnails |
| Files | VLT-03 | Documents, PDFs, archives, any type | PDF and images in-app. Other types export only | No "Open with" for other apps |
| Audio | VLT-04 | Music, recordings, voice notes | In-app player with speed control | Local transcript if AI is on |
| Notes | VLT-05 | Rich text, checklists, attachments | In-app editor | Notes never sync to the cloud unless BKP-08 is on |
| Chats | VLT-06 | Whole chats with history and media | The normal chat screen, in vault colours | Media from these chats lands in the Vault only |
| Contacts | VLT-07 | Private contact cards | In-app | Never written to the phone's Contacts |
| ID wallet | VLT-08 | CNIC, passport, licence, card scans | In-app with expiry reminders | Reminder text is generic |
| Camera and recorder | VLT-09 | New photos, video, voice | In-app camera | Never touches the gallery |
| Trash | VLT-19 | Deleted items for 30 days | In-app | Auto-purge, then key destroyed |

### 8.3 Keys, lock model and unlocking

| Key | What it is | Where it lives |
| --- | --- | --- |
| Vault Master Key (VMK) | 32 random bytes, generated on the phone | Only ever stored wrapped (encrypted) |
| PIN or passphrase key | Argon2id of the PIN or passphrase with a random 16-byte salt. Parameters benchmarked on a mid-range phone (target 250 to 500 ms) and never below current OWASP minimums | Derived at unlock, never stored |
| Hardware entanglement key | A non-exportable HMAC key inside the Android Keystore (StrongBox where present) | Hardware-backed Keystore |
| Unlock key | HKDF-SHA-256 over the PIN key and an HMAC from the entanglement key | Derived at unlock |
| Wrapped VMK (PIN copy) | VMK encrypted under the unlock key | File `vault_key.bin` |
| Biometric key | A Keystore AES-GCM key that needs strong biometric authentication for every use and is invalidated when the enrolled biometrics change | Hardware-backed Keystore |
| Wrapped VMK (biometric copy) | VMK encrypted under the biometric key | File `vault_bio.bin` |
| Recovery wrap | VMK encrypted under a key from the Vault recovery key (24 words shown once at setup) | File `vault_rec.bin` |
| Derived keys | From the VMK by HKDF: database key, file-key wrapping key, search-index key | Memory only while unlocked |
| File keys | A fresh random key per object, wrapped under the file-key wrapping key | Inside each object header |

**Why entangle the PIN with hardware.** Without it, someone who copies the app's files could try a million 6-digit PINs on a fast computer. With it, every guess needs the phone's Keystore, so guessing is limited to the phone itself. Be honest about what is left: on a rooted or otherwise compromised phone an attacker can still call the Keystore from the app's own process. At about 300 ms per guess, a 6-digit PIN falls in roughly 3.5 days of nonstop guessing (1,000,000 guesses at 0.3 seconds each). A passphrase of 8 or more characters is far stronger, so the setup screen recommends one for high-risk users and shows a strength meter. PINs shorter than 6 digits are not allowed.

**Lock rules (VLT-14).** The Vault locks immediately, after 30 seconds, 1 minute or 5 minutes (default: 30 seconds), on screen off, and when the app goes to the background if that option is on. Biometrics re-authenticate on each open if enabled. Wrong PINs trigger delays of 30 s, 1 min, 5 min, 15 min, then 1 hour for every further failure, with an alert (ALR-04). The failure counter lives in a no-backup file signed with the Keystore HMAC key so tampering is detectable. "Wipe the Vault after N wrong attempts" exists but is **off by default**, because a child or a thief could trigger it on purpose.

**PIN entry.** A custom in-app PIN pad (not the system keyboard) with no key-press sounds or animations that leak digits, and an option to scramble digit positions.

### 8.4 Storage format and layout

| Item | Spec |
| --- | --- |
| Location | The app's private internal storage, `filesDir/vault/<vault id>/`. Never external storage, never shared storage, never a content provider |
| File names | Random identifiers. Real names, dates, albums and types live only in the encrypted vault database |
| Object format | Header (magic `SGO1`, version, cipher id, chunk size, 16-byte file id, nonce prefix, wrapped file key) then chunks. Each chunk is up to 64 KiB of plaintext plus a 16-byte authentication tag |
| Cipher | ChaCha20-Poly1305 in a STREAM construction (a counter per chunk and a last-chunk flag), from a maintained crate. The old Jetpack Security `EncryptedFile` is **not** used because Google deprecated it in June 2024 |
| Random access | Chunk i sits at a known offset, so video and audio can seek by decrypting only the chunks they need |
| Tamper and truncation | Reordered, swapped, edited or truncated chunks fail authentication and are reported by the Vault checkup |
| Database | SQLCipher, key derived from the VMK. Holds item names, albums, tags, notes, search index and AI tags |
| Thumbnails | Separate encrypted objects (160, 256 or 384 px by device tier). Never in the system thumbnail cache |
| Size leakage | Sizes round up to chunk boundaries. The database stores true sizes |
| Delete | Destroy the item's wrapped key (cryptographic erase), then overwrite and delete the file as a best effort. Flash storage cannot guarantee overwrites, which is why the key destruction is the real mechanism |

### 8.5 Core flows

| Flow | How it works |
| --- | --- |
| Import (VLT-10) | The person picks items with the system Photo Picker or document picker (no storage permission needed). Each stream is encrypted straight into the Vault. Then "Remove original" asks the system to delete the source: Android 11 and above show a system consent dialog (`MediaStore.createDeleteRequest`, which skips the trash), Android 10 handles a recoverable-security prompt, Android 9 and below need the legacy storage permission. If the picker URI cannot be deleted by the app, show "Delete originals in your gallery" with a one-tap shortcut and a checklist (Verify on device) |
| Leftover report | After import: "Original removed. Check these places too: Google Photos and its Trash, chat apps' media folders, Downloads, cloud drives." Footprint scan (VLT-27) can find some of them on the phone |
| Camera and recorder (VLT-09) | Photos: the camera hands JPEG bytes to memory and then to the encryptor, no file. Voice: audio frames are encoded and encrypted as they arrive. Video: record through a muxer that writes to a stream where possible. If a platform muxer needs a seekable file, write to a no-backup scratch file, encrypt, then destroy it at once, and show that behaviour in the Vault checkup (verify the muxer behaviour per Android version) |
| Receive while locked (VLT-06) | Messages for Vault chats are decrypted by the chat session, then sealed (public-key encryption) to a Vault inbox key and stored. Attachments stay as encrypted blobs. On unlock they are opened, re-encrypted under the VMK, and the inbox entries are removed. The chat session state itself lives in the normal app database because the app must keep receiving while locked. It contains no message text |
| Move a chat in | History is copied into the Vault database, removed from the normal database with `secure_delete` on and a vacuum, and the full-text index entries are deleted |
| Send from Vault (VLT-24) | The attachment is encrypted for the recipient straight from the Vault with no cache copy and follows the chat's Message Rules |
| Export (VLT-11) | Unlock, warning, choose a destination through the system file picker, strip location and camera data, then write. The exported copy is outside the Vault by definition |
| Trash (VLT-19) | Deleted items move to the Vault trash for 30 days, then the keys are destroyed |

### 8.6 Leak matrix: every way private content could escape

| # | Leak vector | Control | Proven by |
| --- | --- | --- | --- |
| 1 | Phone gallery and MediaStore | Never write to shared storage or MediaStore | MediaStore row count before and after every operation |
| 2 | System thumbnail caches | Nothing in shared storage, so the system never sees a file to thumbnail | Thumbnail directory scan |
| 3 | Google Photos and other cloud backup of originals | Vault storage is app-private. Leftover report and footprint scan for originals | Manual checklist in the beta |
| 4 | Android Auto Backup and device-to-device transfer (both on by default) | `allowBackup="false"` and data-extraction rules that exclude everything for cloud backup and device transfer. Sargoshi uses its own encrypted backup (Section 12) | `bmgr` backup test restores nothing |
| 5 | File managers and other apps | Internal storage only. No file provider exposure except a short-lived, single-item export | Provider and permission audit |
| 6 | Temporary plaintext files and caches | No plaintext temp files. Image, video and network caches are disabled for Vault views. Cache, code-cache and no-backup folders are scanned | Plaintext scanner (file magic bytes and test strings) after every flow |
| 7 | Local web server for video | None. Media3 uses a custom data source that decrypts chunks on demand. No listening sockets | Socket listing during playback |
| 8 | Share sheet and "Open with" | Disabled for Vault items. Only the export flow exists | UI and intent audit |
| 9 | Screenshots, screen recording, casting, recent apps | Secure window flag on every Vault screen, recents screenshot disabled, Vault activities excluded from recents, Vault never appears in a screen share | Automated screenshot test returns black |
| 10 | Notifications | Vault chats show "New message" or nothing. ID reminders say "Document reminder" | Notification text test |
| 11 | Widgets, shortcuts, Direct Share, assistants | No shortcuts or share targets are published for Vault chats | Shortcut manager dump |
| 12 | System and app search | Vault content is excluded from global search and from the global AI index. The Vault has its own encrypted index | Index inspection |
| 13 | Clipboard | Copy disabled in Vault viewers. Sensitive-content flag and auto-clear for anything copied from notes | Clipboard test |
| 14 | Keyboard learning and suggestions | Personalised learning disabled for Vault text fields. PIN uses an in-app pad. Third-party keyboards are warned about | Field flag audit |
| 15 | Autofill | Vault fields are excluded from autofill | View flag audit |
| 16 | Accessibility services reading the screen | A secure window does not stop accessibility services. Vault checkup lists non-system services and warns. Optional "lock while one is active" | Checkup test |
| 17 | Overlays and tapjacking | Hide overlay windows and filter obscured touches on Vault screens | Overlay test app |
| 18 | Logs and crash reports | Redaction layer. No names or paths in logs | Log scanner |
| 19 | Sargoshi's own backups | Vault excluded unless BKP-08 is on, then encrypted under its own key | Backup content test |
| 20 | Memory | Decrypted data lives in memory only while viewed, cleared on lock | Lock test |
| 21 | Before first unlock after reboot | Vault storage uses credential-encrypted storage | Boot test |
| 22 | ADB backup and debugging | Release builds not debuggable, backup off | Build check |
| 23 | Deleted originals on flash storage | Honest note. Android's file-based encryption protects data at rest on modern phones | Copy review |
| 24 | Photos of the screen by a camera | Cannot be stopped. Honest label | Copy review |
| 25 | Contacts and calendar providers | Vault contacts and reminders stay inside Sargoshi | Provider test |
| 26 | Links opened from notes | A warning explains that the browser keeps history | Copy review |
| 27 | Launcher shortcuts and widgets (SET-13, SET-21) | Only New chat, Scan QR and Record voice note are published. No Vault names. Widgets show counts, never text | Shortcut manager dump |
| 28 | Live progress and ongoing notifications (NTF-16) | Text is generic ("Backup in progress"). Vault backup shows no item names or counts | Notification text test |
| 29 | Wear OS and Android Auto surfaces (DSK-05, DSK-06) | Vault chats are never bridged. Notification text follows NTF-05 and never names a Vault chat | Companion app test |

### 8.7 Decoy and duress modes

- **Decoy vault (VLT-15).** The person sets a second PIN. It opens a believable vault with content they choose (the setup offers a neutral starter set). Both wrapped keys always exist in the same size, and a disabled decoy is filled with random bytes, so an observer cannot tell whether a decoy is set up. Unlock tries both and takes the same time.
- **Duress PIN (VLT-16).** A third PIN opens the decoy, hides the real Vault entry and the Vault tab until the real PIN is entered twice, and can quietly send a prewritten alert to one trusted contact. It never wipes anything by default.
- **Disguise (VLT-17).** The person can switch the app icon and name to Calculator, Notes or Clock (alternative launcher entries), and hide the Vault tab so it opens only by a long-press on the logo plus the PIN. Disguised icons can conflict with store policy, so only person-chosen alternatives are offered and Play policy must be checked before launch.
- **Intruder log (VLT-18).** Records time and count of failed attempts. An optional front-camera photo stays inside the Vault, is off by default, and has a consent screen. Check local law before enabling by default anywhere.

### 8.8 Vault screens (see Figure 7)

| Screen | Layout |
| --- | --- |
| Vault lock | Dark indigo gradient, the vault keyhole glyph, in-app PIN pad, biometric button, "Forgot PIN?" leads to recovery key |
| Vault home | Storage ring, tiles for Gallery, Files, Audio, Notes, Chats, IDs, Trash. A speed-dial button with Camera, Voice, Scan, Note and Import |
| Gallery | Album chips, grid with optional blur, multi-select, favourites, top bar with Search and Select |
| Viewer | Full screen, swipe between items, pinch zoom, info sheet, send and export in a bottom bar |
| Vault chats | The normal chat list in Indigo with a lock badge on each chat |
| ID wallet | Cards with expiry chips (green, amber, red) |
| Vault checkup | Score, list of findings with one-tap fixes, last scan time |

### 8.9 What the Vault cannot do

It cannot protect against a phone that is already compromised at the system level, a person with your unlocked phone and your Vault PIN, a camera pointed at your screen, copies of the original photos that already exist in other apps or the cloud, or forensic recovery of originals you deleted before importing. The footprint scan and leftover report reduce the last two. The Vault screen says this in plain words once, at setup.

### 8.10 Leak test harness (required on every build)

1. **Plaintext scanner.** After every Vault flow, scan the app's files, cache, code-cache and no-backup directories, and the shared MediaStore, for known test files (JPEG, MP4, PDF, M4A signatures and a known test string). Zero hits allowed.
2. **Socket check.** No listening sockets during playback.
3. **Backup check.** Run an Auto Backup and a device-transfer simulation. Zero Vault files restored.
4. **Screen check.** Automated screenshot of each Vault screen returns black.
5. **Notification and shortcut check.** Dump notifications and shortcuts after receiving a Vault-chat message. No text, no names.
6. **Log check.** Scan logs for names, paths and message text.
7. **Lock check.** After lock, memory-held thumbnails are released and image caches are empty.
8. **Fuzz and tamper check.** Flip bytes in objects. Authentication must fail and the checkup must report it.
9. **Companion check.** With a paired watch and car emulator, receive a Vault-chat message and a Vault backup progress update. No text, names or counts reach either surface.

### 8.11 Vault additions in v5

| Feature | Design | Honest limit |
| --- | --- | --- |
| Smart ID capture (VLT-29) | The Vault camera detects a document and reads its type and expiry date with on-device text recognition. The reminder text stays generic ("Document reminder"). Latin digits first. Urdu text on a CNIC is read only if the chosen engine passes the quality gate (Section 10.4, AI-14) | Wrong reads are possible. The person confirms the date before the reminder is saved |
| Vault secrets (VLT-30, v2) | Logins, recovery codes, Wi-Fi keys and card notes are stored as encrypted records in the Vault database. No autofill, no clipboard by default, "reveal for 10 seconds" with biometric check | Not a full password manager. Do not market it as one |
| Secure one-time share link (VLT-31, v2) | A view-only copy is re-encrypted for one recipient under a one-time key, uploaded as an expiring blob, and opened in a secure viewer. The link carries no key in the URL fragment sent to servers | The recipient can photograph the screen. A copy leaves the Vault by design, and the sheet says so before sending |
| Companion surfaces | No bridge to Wear OS or Android Auto for the Vault | None |
