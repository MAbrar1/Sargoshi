## 12. Backup, restore, export and migration

### 12.1 Principles

1. **Chats first.** A restore makes chats usable within minutes. Media follows in the background.
2. **You hold the key.** Our servers and any cloud you choose see only ciphertext.
3. **Proven, not hoped.** A backup you have never restored is a guess, so Sargoshi tests backups with restore drills (BKP-09).
4. **Your choice of place.** Local folder, Sargoshi cloud, your own cloud, or all of them.
5. **Honest about loss.** If the recovery key is gone, the backup is gone. The app says this clearly and often.

### 12.2 What is backed up

| Data | Included | Notes |
| --- | --- | --- |
| Messages, reactions, edits, pins, stars, drafts | Yes | Incremental |
| Media and files | Yes, by your scope (BKP-07) | Deduplicated |
| Contacts, personas, folders, labels | Yes | |
| Settings and customisation | Yes, automatically (SET-04) | |
| Account identity key | Yes, wrapped under the backup key | Keeps safety numbers stable after a restore. A design choice to confirm with the cryptographer |
| Chat session keys (ratchet state) | **No** | Protects forward secrecy. Sessions are re-established after restore |
| Vault | Off by default. If on (BKP-08), a separate backup under the Vault's own key | Needs Vault PIN and Vault recovery key to restore |
| AI models | No | Re-downloaded on demand |

### 12.3 Destinations

| Destination | Who sees what | Notes | Phase |
| --- | --- | --- | --- |
| Local folder (BKP-01) | You only | Any folder you choose, including SD card or USB-OTG. Written through the system file picker | MVP |
| Sargoshi Secure Backup (BKP-02) | We store ciphertext under opaque names | Zero-knowledge. Free tier and paid tier (Section 18.3) | v1 |
| Google Drive app data (BKP-03) | Google stores ciphertext in the app's hidden space | Needs Google sign-in. Uses a narrow app-data scope. Confirm OAuth verification needs before building (unverified) | v1 |
| S3-compatible storage (BKP-03) | Your provider stores ciphertext | You supply endpoint and keys | v1 |
| WebDAV (BKP-03) | Your server stores ciphertext | For self-hosters | v1 |
| Phone to phone (BKP-11) | Direct encrypted link over local Wi-Fi | No internet, no cloud | v1 |

### 12.4 Backup engine design

| Topic | Design |
| --- | --- |
| Recovery key (BKP-04) | 24 words from a standard word list (256 bits). Optional passphrase mixed in through Argon2id, so both are needed. A printable Recovery Kit PDF with the words and a QR |
| Key hierarchy | Recovery key to a backup master key by HKDF. Per-chunk keys derive from it. A separate Vault backup key exists only if BKP-08 is on |
| Snapshots | Each backup is a snapshot: an encrypted manifest listing chunk hashes plus encrypted chunks. Names are opaque |
| Chunking | Message records in batches of 1 to 5 MB. Media in fixed 4 MiB chunks |
| Deduplication | By a keyed hash of each chunk, so a server cannot confirm that it holds a known file |
| Encryption | Authenticated encryption per chunk. Manifest authenticated and carries a monotonic counter |
| Versions (BKP-05) | Keep 7 daily, 4 weekly, 6 monthly snapshots. Removed chunks are garbage-collected by reference counting |
| Rollback | The app remembers the last counter it wrote. A restore shows the snapshot date so the person can spot an old copy |
| Scope (BKP-07) | Choose chats, media types, per-file size cap, last N days of media, or text only. A size estimate is shown before the first run |
| Schedule (BKP-06) | Daily, weekly or manual. Conditions: Wi-Fi only, charging only, battery above 30%. Runs through the system's background work scheduler. Manual backups run as expedited work |
| Resume | Uploads resume at the chunk. Interrupted backups never corrupt the last good snapshot |
| Verification (BKP-09) | After each upload, verify sizes and hashes. Monthly restore drill: download a random sample (at least 20 chunks or 5%), decrypt, compare with the manifest, report pass or fail (ALR-17) |
| Health dashboard (BKP-14) | Last success, size, next run, destinations, restore-readiness score |

**Restore-readiness score** (0 to 100): 40 points for a successful backup in the last 24 hours, 30 for a passed drill in the last 30 days, 20 for a saved Recovery Kit confirmed by a key quiz, 10 for a second destination. Below 60 shows a Warning card.

### 12.5 Restore scenarios

| Scenario | Steps | Notes |
| --- | --- | --- |
| New phone, cloud (BKP-10) | Install, verify account and approve the device (ACC-12), enter recovery key, choose a snapshot, restore | Chats open first. Thumbnails next. Full media in the background |
| New phone, local file | Same, choosing the folder or file | Works with no internet except for account verification |
| New phone, direct transfer (BKP-11) | Scan the QR on the old phone. Transfer over local Wi-Fi | Fastest. Old phone must be working |
| Same phone, reinstall | Same as new phone | |
| One chat only | Pick snapshot, pick chat, merge | Never overwrites newer messages |
| Time travel | Pick any kept version | Restores into a separate view first |
| Interrupted restore | A restore journal resumes at the last chunk | Progress and ETA shown |
| Low storage | Restore chats and thumbnails, leave media as "tap to restore" (BKP-15) | Shows needed space |
| Lost recovery key | Cannot restore. Offer to start fresh | R-06 |
| Vault restore | Needs the Vault PIN or passphrase and the Vault recovery key | Separate screen so the Vault never appears in the normal restore |

### 12.6 Smart storage, export and portability

- **Smart storage (BKP-15).** Offload old media to your backup and keep thumbnails. Tap to restore.
- **Export (BKP-13).** HTML, PDF, JSON or text per chat, or all chats, with media in a zip, optionally encrypted.
- **Data request (ACC-15).** An encrypted file of what the servers hold about you (profile, device list, settings, queue sizes). Message content is not on the servers.

### 12.7 Importing from other apps

| Source | How | Limits |
| --- | --- | --- |
| WhatsApp (GRW-01) | The person uses WhatsApp's own "Export chat" (with media) and shares the file to Sargoshi. The import runs on the phone, parses text and media, handles different date formats by locale, maps senders to imported contacts, and marks messages "Imported" | Only WhatsApp's official export. No reading of its encrypted database. Authorship is as exported, not cryptographically proven |
| Telegram (GRW-02) | The person uses Telegram's export (JSON) | Same limits |
| Contacts | None are uploaded. Invites by link or QR (GRW-03) | Friends find you through the link, not your address book |

### 12.8 Key quiz and storage forecast (v5)

**Recovery key quiz (BKP-18).** After the Recovery Kit is shown, the app asks for three random words from the 24 (positions chosen at random). A pass is stored locally with the date and counts for 20 points of the readiness score. Reminders at 7, 30 and 90 days ask for a fresh quiz. The app never stores the words and never asks for them outside the quiz and the restore screen.

**Storage forecast (BKP-19).** From the growth of the last 90 days the app shows the likely backup size in 3 and 12 months for each destination and warns when a destination's quota will run out. The forecast is local arithmetic only.
