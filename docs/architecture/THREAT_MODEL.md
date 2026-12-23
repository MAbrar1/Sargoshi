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

## 7. Gateway time features, signed updates and backup blobs (P04-S05)

Status: P04-S05 server additions. P04-S02 to P04-S04 (push, linking,
reports, full account deletion) are still open, so their threat-model text
arrives with those slices. The server still cannot read encrypted message,
backup, media or update payload content.

### 7.1 Scheduled and repeating sealed envelopes

- The server learns the sender account and device, the recipient username and
  account, target device UUIDs listed in the sealed envelope wrappers, each
  envelope's byte length, the release time, optional repeat interval/end time,
  every release time and which device queues received an envelope. It does not
  learn plaintext, chat content or message keys; envelope bytes stay opaque.
- The sealed batch is stored in object storage under a random server key and
  deleted after its final release or cancellation. The database keeps sender,
  recipient, schedule timestamps and a release count after completion.
- **Limit:** repeating schedules release the same stored sealed envelopes at
  each interval because the server has no keys to re-seal them. A client that
  needs fresh ratchet keys must upload freshly sealed envelopes for a repeat
  or replace the schedule. The server can refuse, delay or drop releases; it
  only promises a best-effort queue append, and a crash between the queue
  append and the database update can duplicate a release. Clients must reject
  replayed ciphertext at the protocol layer.

### 7.2 Safety check-in timers

- The server learns the owner account, deadline, heartbeat times, timer
  interval, target device UUIDs in the pre-sealed envelopes, envelope byte
  lengths and, at expiry, the trusted contacts' queue activity. It does not
  learn plaintext or live location; the pre-sealed envelopes are opaque.
- The payload object is deleted after release or cancellation. A heartbeat
  only updates the deadline and heartbeat timestamp; optional `extend_s` adds
  at most 30 days and is idempotent through the request key. All writes are
  rate-limited.
- **Limit:** the check-in timer is best effort and depends on the phone,
  network, battery, server availability and database clock. The 5-second
  release worker can be late, the server can fail to release, and anyone who
  can modify the database can change a deadline. It is not a guarantee of
  delivery or a substitute for emergency services. The server learns the
  timing and recipient queue activity; it does not learn the message content.

### 7.3 Signed update manifest and bridge list

- Ed25519 private keys stay offline; the gateway reads only signed JSON files
  and public verifying keys from environment-configured paths. The manifest
  signature covers version, APK URL, APK SHA-256, signing certificate
  fingerprint, release notes and minimum version. The bridge signature covers
  version, update time and every address/fingerprint pair. Both are verified
  at startup with strict Ed25519 checks and invalid files stop startup.
- `GET /v1/updates/manifest` rejects a lower version than the stored highest
  served version and a lower version than the caller's `current_version` with
  409 `manifest_rollback`; the server records the highest served version in
  `update_manifest_state`.
- **Limit:** a compromised server can withhold updates or serve an older
  manifest only until the persisted maximum blocks it; the client must still
  verify the offline signature, monotonic version, APK hash and signing
  certificate fingerprint and show the fingerprint to the person. The server
  does not verify APK downloads. A compromised bridge-list server can withhold
  or replay the list; clients must verify the offline signature and display
  the bridge fingerprint. The endpoints are public and reveal client IP,
  request time and version query to the gateway.

### 7.4 Encrypted backup blobs

- The server learns the account, the client-chosen opaque blob id (a random
  token, not a file name), blob size, the SHA-256 of the ciphertext (computed
  for idempotency), creation and last-reference timestamps and request timing.
  It never parses blob content. Object keys include the account UUID so one
  account cannot address another account's object.
- Quotas are enforced per account in a serialized database transaction; a
  quota-rejected PUT removes its newly stored object. PUT is idempotent for
  identical bytes and conflicts on different bytes; DELETE is idempotent;
  GET/HEAD refresh `last_ref_at`. Writes are rate-limited.
- **Limit:** opaque ids longer than 128 characters or outside the safe
  character set are rejected; a blob above 16 MiB or above the account quota
  is rejected. Account self-deletion and its object-store cleanup remain
  P04-S04; until that slice lands, deletion of an account does not remove its
  backup objects. Backup content is opaque, so integrity and confidentiality
  depend on the client's encryption and key management.
