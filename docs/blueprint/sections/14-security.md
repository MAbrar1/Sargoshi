## 14. Security and cryptography

### 14.1 Target and wording

**Target.** Hybrid post-quantum protection in the first key agreement and in ongoing rekeying, claimed only after an independent audit. Until then the app says **"Post-quantum protected (beta)"**. Never write "unhackable" or "military-grade". After the audit, say "Hybrid post-quantum end-to-end encryption" and link the report.

### 14.2 Layers

| Layer | Design | Note |
| --- | --- | --- |
| Account identity key | One long-term identity key per account, created on the first device and moved to linked devices through the encrypted linking protocol, so safety numbers stay stable across devices | Cryptographer to confirm. Included in backups wrapped under the backup key (Section 12.2) |
| Initial key agreement (1-on-1) | X25519 Diffie-Hellman combined with an ML-KEM-768 encapsulation, mixed through HKDF-SHA-256. Follow Signal's published PQXDH specification as the reference and record every deviation | A composition of vetted primitives, not a new primitive. Needs review |
| Message keys (1-on-1) | Double Ratchet with ChaCha20-Poly1305 and HKDF-SHA-256. Skipped-key limit 1,000 | |
| Ongoing post-quantum rekeying | A sparse ML-KEM-768 ratchet (public key 1,184 bytes, ciphertext 1,088 bytes, against 32 bytes for X25519), so budget the bandwidth | Phase 2 of the crypto work. The hook exists from day one |
| Groups | MLS (RFC 9420) on a standard classical suite | Post-quantum MLS suites are experimental. Groups are labelled classical until a standardised, audited suite exists. Upgrade trigger: an audited PQ suite in the chosen library |
| Calls | Media keys derived from the chat session, frame-level E2EE through the SFU | The SFU sees who is in a call and when |
| Sealed sender (PRV-04) | The sender's identity travels inside the encrypted envelope, and delivery uses an access key derived from the recipient's profile key | v1. Until then the server can see which account sent each envelope. Say so |
| Message franking (SAF-10) | The sender includes a commitment and a franking key in the encrypted message. The server adds a signed tag. A reporter reveals the key so moderators can verify the content was really sent | v1. Without it reports are labelled "unverified" |
| Authentication | Ed25519 signatures now. Plan ML-DSA later | Apple's PQ3 also keeps classical authentication |
| Keys on the phone | Wrapped by hardware-backed keys (Android Keystore with StrongBox where present, iOS Keychain and Secure Enclave) | Secure Enclave handles only P-256 keys, so X25519 and ML-KEM keys sit encrypted under an enclave-protected key |
| Local database | SQLCipher. The key never leaves the device | |
| Vault | Per-object keys under a Vault Master Key, hardware-entangled PIN key, streaming AEAD. Full design in Section 8.3 and 8.4 | |
| Backup | Zero-knowledge, recovery key, chunked AEAD. Full design in Section 12.4 | |
| Verification | Safety numbers and QR check now. Key-change warnings cannot be silently dismissed (ALR-02) | Key transparency in version 2 (14.7) |
| App hardening | Pin certificates for your own API. Play Integrity and App Attest as abuse signals only. Pin dependencies, publish an SBOM. Rooted or jailbroken is a warning (ALR-09), never a block | Attestation is not a security boundary |

### 14.3 Library decision (default, recommended)

**Path C: a Rust core built from vetted primitive crates, plus OpenMLS for groups.** Primitives only from maintained crates, for example `x25519-dalek`, `ed25519-dalek`, `chacha20poly1305` (with its `aead` STREAM support for the Vault), `hkdf`, `hmac`, `sha2`, `argon2`, `zeroize`, and an ML-KEM implementation such as `libcrux-ml-kem` or RustCrypto's `ml-kem`. **Check each crate's version, licence and audit status before pinning.** This is a starting list, not a verified bill of materials. libsignal is avoided (AGPL-3.0, unsupported outside Signal's apps, carried). Never write your own cipher, hash or KEM. Required before public launch: a published protocol document, an independent audit, and a bug bounty.

### 14.4 Abuse controls

| Threat | Controls |
| --- | --- |
| Code spam and SMS cost | 5 code requests per hour per identifier, 10 per hour per IP, 5 attempts per code, email option, device attestation as a signal, cost alarms |
| Username enumeration | Exact-match lookups only, 30 per minute per account, no autocomplete across all users, burner usernames (PER-02) and rotating links (ACC-14) |
| Contact spam | Messages from strangers land in Requests (SAF-03). No media or links until accepted. A cap on first messages to non-contacts per day |
| Group spam | Added-by-stranger preview with "Leave and report" (SAF-07), join questions (GRP-08), slow mode (GRP-06) |
| Fake and look-alike accounts | Look-alike warning and verified badge (SAF-09) |
| Scams | On-device warnings (AI-11) and redact assist (AI-29) |
| Illegal content | Franked reports (SAF-10), human review, appeals (SAF-06), CSAE page, hash-based blocking only for content users report (no scanning of private chats), a named safety contact |
| Automated abuse | Token-bucket rate limits by account, device and IP. Strike system. Temporary holds with a clear reason |
| Denial of service | CDN and WAF in front of public endpoints, queue length caps, connection limits |

### 14.5 Account takeover defences

| Attack | Defence |
| --- | --- |
| SIM swap or intercepted code | New-device approval from an existing device (ACC-12). If none is reachable, a 24-hour wait with alerts on all devices and email. Registration lock PIN (ACC-09). Recovery-key sign-in (ACC-13). Passkeys (ACC-07) |
| Stolen unlocked phone | App lock (PRV-14), separate Vault lock, remote sign-out from any device |
| Phishing for the recovery key | The app never asks for it outside the restore screen. Warnings in the Recovery Kit. Support staff never ask |
| Malicious linked device | ALR-01, device list with last active time, one-tap removal |

### 14.6 Incident response and disclosure

Publish a `security.txt` and a vulnerability disclosure policy with a 90-day coordinated window, run a bug bounty from public launch, keep a key-compromise playbook (rotate signing keys, force-update via ALR-11, revoke tokens), keep a kill switch for each risky feature through feature flags, notify affected users and regulators as the law requires and as quickly as possible after confirmation, and publish a transparency report at least twice a year (ADM-05). Redacted log export (Settings > Advanced) never includes message text, names or keys.

### 14.7 Key transparency (version 2 design note)

Signal shipped Automatic Key Verification in August 2026. Sargoshi will start with manual safety numbers and add an append-only, publicly auditable log of username-to-key bindings that clients check for inclusion and consistency, so a server cannot silently swap a key. Scope this with the cryptographer after the audit.

### 14.8 What the servers store

| Data | Kept | For how long |
| --- | --- | --- |
| Account record (username, display name, creation time) | Yes | Until deletion |
| Devices and public key bundles | Yes | Until the device is removed |
| Encrypted message envelopes | Yes, in a queue | Until delivered, at most 30 days |
| Push tokens | Yes | Until replaced or the device is removed |
| Encrypted media blobs | Yes | 30 days after the last reference |
| Backups (Sargoshi cloud) | Ciphertext only | Per the retention you choose |
| IP addresses | Only in rate-limit counters | At most 24 hours |
| Message content, contacts, Vault, settings | Never in plaintext | n/a |

### 14.9 Additional controls in v5

| Control | Design | Honest limit |
| --- | --- | --- |
| Remote wipe (ACC-16) | A signed wipe command is queued for the target device. On its next connection the app destroys the database key, session state, Vault keys and local files, then signs out. Sent only from an already-approved device, after a confirmation, with a 10-minute undo of the sign-out part | A device that never reconnects keeps its data. App lock and Vault lock are the protection until then. Say so in the confirmation |
| Lockdown mode (PRV-17) | Applies a fixed list: no links or media from non-contacts, no link previews, no auto-download, calls only from contacts and always relayed, new linked devices paused, notification text hidden, screenshots blocked in all chats. The list is shown before applying and is undoable. Security alerts stay on | Cannot stop a compromised operating system or a determined adversary with physical access. Do not market it as spyware protection |
| Device-link scam signals (ACC-17) | The server flags link requests that arrive close to a code request or from an unfamiliar context. The existing device shows a stronger warning (ALR-18) with a plain reason. A person is never blocked from approving | Signals are heuristics. False alarms are expected and are acceptable here |
| Signed updates (ADM-08) | The update manifest is signed with an offline Ed25519 key. The app verifies the signature, a monotonic version number and the APK signing certificate fingerprint, which it shows to the person | A person can still install a fake APK by hand. The in-app check only protects updates |
| Auto-moderation in encrypted groups (GRP-17) | Rules run on the devices of online admins, which see the messages anyway. Actions are delete, mute and flag. The server never reads content | If no admin is online nothing is enforced. The settings screen says so |
| Family accounts (SAF-12) | Pre-teen only. The child sees that the account is parent-managed. Parents control who can contact the child and which groups they can join. Parents cannot read messages. No hidden mode. Review with a child-safety adviser | A parent who also has the child's phone can see what any adult sees. Do not market it as a spy tool |
| Capture notice (PRV-20) | Uses the Android capture-detection signal where the system offers it | Cannot prevent capture and cannot detect a camera pointed at the screen |
| Nearby messaging (NET-08) | Uses existing sessions. Relays carry sealed envelopes with a hop limit of 5 and a 24-hour lifetime. Text and short voice notes only. Rate limits and opt-in | Relays learn that an envelope passed and its size class. Range, battery and background rules limit it. Treat as best effort |
| Content credentials (MED-21) | Reads the C2PA manifest if present and shows the source | Missing credentials do not mean a fake. Never label media "AI-generated" without a credential |
| Legacy contact (ACC-19) | Allows account closure or a memorial notice only | Does not and cannot unlock chats or backups |

### 14.10 Security additions in v6

| Control | What it is | Rows |
| --- | --- | --- |
| Hardware-key unlock | FIDO2 key over NFC or USB-C as a second factor for the app lock and the Vault. Loss of the key never locks the person out: the recovery key still works | PRV-24 |
| Metadata shield | Optional send jitter, padding buckets and relay-only mode. The settings page shows the measured cost in battery and latency | PRV-22 |
| Sandboxed viewers | Untrusted documents open in a separate process with no network and no access to chat data | PRV-23 |
| Username privacy | Choose who can find you by username; username lookups are rate-limited and uncorrelated with phone numbers | PRV-21 |
| Prompt-injection defence | Message content is data, never instructions, for every AI feature; attack suite in CI | AI-59, R-53 |
| AI activity log | A local record of every AI read and action | AI-60 |
| Signed kill-switches | Any feature can be switched off by a signed server message without an update; the signature key is offline | PRF-14 |
| Safe mode | After repeated crashes the app starts with extras off and messages readable, so a bug never locks people out | PRF-07 |
| Honest-limits page | A plain page listing what Sargoshi does not protect against: a compromised phone, screenshots by a camera, a malicious contact, traffic analysis beyond what the shield covers | ADM-12 |

All v5 security promises remain; none was weakened to add a feature (D-03, Reality Contract rule 5).
