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
