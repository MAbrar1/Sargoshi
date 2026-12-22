# Sargoshi protocol specification (v1, P02)

Status: implemented in `core/crates/sg-proto`, `core/crates/sg-crypto`,
`core/crates/sg-testvec` and `core/fuzz` as of P02-S08 (with P02-S07 FFI). This document is the
source for the cryptographer review recorded in `BLOCKERS.md` (R-01).

## 1. Scope and conventions

- Protocol version is `1`. All integers are big-endian unless stated.
- Formats use a 4-byte ASCII magic, one version byte, a flags byte with
  reserved bits rejected, fixed fields, then an optional block or opaque body.
- Parsers reject wrong lengths, unknown versions, reserved flag bits, invalid
  header values, duplicate entries and trailing bytes.
- Keys are 32 bytes unless stated. Ed25519 signatures are 64 bytes.
- Not implemented in v1, reserved for later slices: sealed sender, message
  franking, sparse ML-KEM post-quantum ratchet, backup chunk encryption,
  group/MLS messaging. The PQ ratchet design note is `PQ-RATCHET.md`.

## 2. Keys and identity bundle

Account identity (one per account, stable across linked devices):

- `IdentitySigningKey`: Ed25519. Public key `IK_A_sign` (32 bytes).
- `IdentityDhKey`: X25519. Public key `IK_A_dh` (32 bytes), signed with the
  Ed25519 signing key over `"Sargoshi/IK-DH/v1" || IK_A_dh`.
- Signed prekey `SPK`: X25519 key with `id: u32` and `created_at: u64`, signed
  over `"Sargoshi/SPK/v1" || SPK_pub`. Signatures use Ed25519 `verify_strict`.
- Post-quantum signed prekey `PQSPK`: ML-KEM-768 encapsulation key (1,184
  bytes) with `id: u32`, signed over `"Sargoshi/PQSPK/v1" || encapsulation_key`.
- One-time prekey `OPK`: X25519 key with `id: u32`, unsigned.

Bundle v1 layout (magic `SGKB`):

| Offset | Size | Field |
|---|---|---|
| 0 | 4 | magic `SGKB` |
| 4 | 1 | version `1` |
| 5 | 1 | flags: bit 0 = PQSPK present, bit 1 = OPK present; other bits zero |
| 6 | 32 | signing key |
| 38 | 32 | DH identity key |
| 70 | 64 | DH identity signature |
| 134 | 108 | SPK: `id(4) || public(32) || created_at(8) || signature(64)` |
| 242 | 1,252 if flag 0 | PQSPK: `id(4) || encapsulation_key(1184) || signature(64)` |
| next | 36 if flag 1 | OPK: `id(4) || public(32)` |

Base length is 242 bytes; the full bundle is 1,530 bytes with both optional
blocks. `verify_bundle` verifies the DH identity signature, SPK signature and
PQSPK signature, and validates that the ML-KEM-768 encapsulation key encoding
passes the FIPS 203 modulus check (`InvalidPublicKey`). It does not accept a
missing PQSPK for a session (downgrade rejection happens in the handshake).

Known signature-coverage deviation (D-42): the blueprint defines the SPK and
PQSPK signature inputs without `id` or `created_at`, so those fields are not
signed. OPKs are unsigned. The responder rejects mismatched SPK/PQSPK ids with
`PreKeyMismatch`, does not trust `created_at`, and a malicious server could
still swap or alter unsigned metadata. This is a launch risk (R-01).

## 3. PQXDH handshake

The handshake follows blueprint section 19.1 with these points pinned:

- Initiator verifies the bundle, generates ephemeral X25519 `EK_A`, computes
  `DH1 = DH(IK_A, SPK_B)`, `DH2 = DH(EK_A, IK_B)`, `DH3 = DH(EK_A, SPK_B)`,
  optional `DH4 = DH(EK_A, OPK_B)` when an OPK is present, and ML-KEM-768
  `(ct, ss) = Encaps(PQSPK_B)`.
- `SK = HKDF-SHA256(salt = 32 zero bytes, ikm = 0xFF*32 || DH1 || DH2 || DH3 || [DH4] || ss, info = "Sargoshi/PQXDH/v1", len = 32)`.
  The IKM buffer is zeroized after use.
- `AD = IK_A_dh_pub || IK_B_dh_pub || encoded PQSPK public key`.
- Initiator DH signature in the initial header covers
  `"Sargoshi/IK-DH/v1" || IK_A_dh_pub`.
- Responder requires its own PQSPK (missing bundle PQSPK gives
  `DowngradeDetected`), validates the initiator signature, checks the SPK id
  against the current SPK or the 7-day grace window at time `now`, decapsulates
  `ct`, and repeats the derivation.
- `accept_handshake` (handshake-only API) consumes the named OPK immediately;
  reusing it fails with `PreKeyMismatch`.
- `start_session` / `accept_session` attach the first Double Ratchet message
  under the handshake AD. `accept_session` authenticates that first message
  before consuming the OPK. A tampered body, tampered KEM ciphertext, stripped
  OPK flag or missing body leaves the OPK in `PreKeyRotation`.

Initial message v1 layout (magic `SGIH`):

| Field | Size |
|---|---|
| magic `SGIH` | 4 |
| version `1` | 1 |
| flags (bit 0 = OPK id present) | 1 |
| initiator signing key | 32 |
| initiator DH key | 32 |
| DH identity signature | 64 |
| ephemeral key `EK_A` | 32 |
| ML-KEM-768 ciphertext | 1,088 |
| signed prekey id | 4 |
| PQ signed prekey id | 4 |
| optional one-time prekey id | 4 if flags bit 0 is set |
| body: first Double Ratchet envelope | rest, must be non-empty in `accept_session` |

Header base length is 1,262 bytes (1,266 with an OPK id).

No replay cache for OPK-less initial messages is built in P02; the transport and
session layer must keep it, as `accept_handshake` documents.

## 4. Double Ratchet

Implemented in `sg-crypto::ratchet`; envelope framing in `sg-proto::envelope`.

- `KDF_RK = HKDF-SHA256(salt = root_key, ikm = dh_output, info = "Sargoshi/DR/v1/root")`
  expanded to 64 bytes: first 32 bytes are the new root key, last 32 are the
  chain key.
- `KDF_CK`: message-key seed = `HMAC-SHA256(chain_key, 0x01)`, next chain key =
  `HMAC-SHA256(chain_key, 0x02)`.
- Message key expansion: `HKDF-SHA256(salt = empty, ikm = seed, info = "Sargoshi/DR/v1/message")`
  to 44 bytes: 32-byte ChaCha20-Poly1305 key, 12-byte nonce. Each key and
  nonce pair is used once.
- Padding: plaintext is zero-filled and gets a big-endian `u32` plaintext
  length suffix to the next multiple of 160 bytes. Decryption checks every pad
  byte and the suffix range.
- Plain header (41 bytes): version `1`, ratchet public key (32), previous chain
  length (u32), message number (u32). Body AEAD associated data is
  `handshake_AD || header_bytes`.
- Envelope plain form: 41-byte header followed by ChaCha20-Poly1305 ciphertext
  (ciphertext includes the 16-byte tag and is at least 16 bytes).
- Optional header encryption (implemented extension; blueprint only defines the
  plain header as AD): the plain 41-byte header is encrypted with
  ChaCha20-Poly1305 under a session header key
  `HKDF-SHA256(salt = handshake_AD, ikm = SK, info = "Sargoshi/DR/v1/header")`
  with a fresh random 12-byte nonce and `handshake_AD` as header AAD. The outer
  byte is `0x81` (`0x80 | 1`), then nonce (12), encrypted header (57), body
  ciphertext. The decrypted plain header is still the body AAD suffix.
- Skipped keys: at most 1,000 skipped keys per chain step and 2,000 cached
  keys per session. Duplicates, already-used headers and old chain numbers
  return `ReplayDetected`; limit breaches return `SkippedKeyLimit`. A failed
  authentication leaves the state unchanged.
- Ratchet state serialisation: magic `SGDR`, version `1`, flags (remote key,
  sending chain, receiving chain), root key, local DH secret, header key,
  optional remote DH public key, sending number, receiving number, previous
  chain length, optional chain keys, skipped count and entries
  `ratchet_key(32) || message_number(4) || seed(32)`. Secrets zeroize on drop,
  counts are bounded and duplicate skipped entries are rejected. The state blob
  has no MAC; the application must store it in SQLCipher. Parsed state is
  trusted only after that storage boundary.
- `PqRatchetHook` has a default `DefaultPqRatchetHook`; the sparse ML-KEM-768
  ratchet is not implemented in v1.

## 5. Safety number and QR payload

Safety number definition (blueprint 19.1, with the account identifier made
explicit because the blueprint signature line omits it):

1. For each side, input is `version_byte(1) || identity_signing_pub(32) || account_id_bytes`.
   `account_id` is 1 to 256 bytes and is stable for the account.
2. Apply SHA-512, then re-apply SHA-512 to the 64-byte digest 5,199 more times
   (5,200 hashes total). Take the first 30 bytes.
3. Split 30 bytes into six 5-byte big-endian chunks; convert each chunk to
   `chunk mod 100000`, formatted as five decimal digits with leading zeros.
4. Order the two 30-byte digests by unsigned byte comparison (first half then
   second half), then print all 12 groups separated by single spaces: 60 digits
   in 12 groups of 5. Both sides compute the same string.
5. QR payload for one party is ASCII
   `sargoshi:verify:v1:<account-hex>:<identity-key-hex>` with lowercase hex,
   no padding. The parser accepts only canonical lowercase hex, a non-empty
   account id of at most 256 bytes and exactly 32 bytes of identity key.

Test vectors are in `core/crates/sg-testvec/tests/engine_helpers_test.rs`.

## 6. Recovery phrase and backup key

- Entropy is 32 random bytes from the operating system source, encoded as a
  24-word English BIP-39 phrase by `bip39` 3.0.0 (word-list encoding only).
- Phrase parsing accepts only valid 24-word English BIP-39 phrases; wrong
  checksum, wrong word count, unknown words and non-English forms fail with
  `MalformedRecoveryPhrase`.
- Backup key: `HKDF-SHA256(salt = empty, ikm = 32-byte BIP-39 entropy, info = "Sargoshi/Backup/v1", len = 32)`.
  The blueprint says "then HKDF-SHA256 with info ... to a 32-byte key" without
  naming the IKM; v1 uses the decoded entropy, not the phrase text, to avoid
  Unicode normalization ambiguity. This is recorded as a deviation to review.
- Backup chunk encryption (1 MiB ChaCha20-Poly1305 chunks with counter and
  final-chunk flag) is not implemented in P02; it belongs to the backup engine.

## 7. Vault key derivation and stored blob

- Vault key derivation blob v1 is 37 bytes, magic `SGVK`:
  version `1` (1), salt (16), `m_cost_kib` (u32), `t_cost` (u32), `p_cost`
  (u32), `output_len` (u32). It contains public metadata only.
- `generate_vault_kdf_blob` draws a random 16-byte salt and requires parameters
  at or above the OWASP minimum (m = 19,456 KiB, t = 2, p = 1) and a 32-byte
  output.
- `K_pin = Argon2id v1.3(pin, salt, m, t, p, output_len = 32)`. The blob must be
  validated before deriving: weak parameters return `InvalidParameters`, salt
  shorter than 8 bytes returns `InvalidSaltLength`, output length other than 32
  returns `InvalidOutputLength`.
- `K_unlock = HKDF-SHA256(salt = blob salt, ikm = K_pin || K_hw, info = "Sargoshi/Vault/unlock/v1")`.
  `K_hw` is the caller's non-empty hardware-backed key material; empty `K_hw`
  returns `InvalidKeyLength`.
- From the Vault master key `VMK`:
  - database key: `HKDF-SHA256(salt empty, ikm = VMK, info = "Sargoshi/Vault/db/v1")`
  - wrap key: `info = "Sargoshi/Vault/wrap/v1"`
  - index key: `info = "Sargoshi/Vault/index/v1"`
  The db label is from blueprint 19.2; the wrap and index labels are chosen
  here because the blueprint names those keys without labels. They are a
  deviation to confirm with the cryptographer.
- The wrapped `VMK` files and Keystore-backed `K_hw` lifetime are Vault engine
  work, not part of P02.

## 8. Stable error codes

Codes 1 to 27 are stable and tested in `sg-proto/tests/protocol_test.rs`:
1 `UnsupportedVersion`, 2 `InvalidKeyLength`, 3 `InvalidNonceLength`,
4 `InvalidTagLength`, 5 `DecryptionFailed`, 6 `InvalidOutputLength`,
7 `InvalidSaltLength`, 8 `WeakPublicKey`, 9 `InvalidSignature`,
10 `MalformedStream`, 11 `InvalidParameters`, 12 `InvalidPublicKey`,
13 `SigningFailed`, 14 `Io`, 15 `MalformedBundle`,
16 `RandomnessUnavailable`, 17 `MalformedInitialMessage`,
18 `DowngradeDetected`, 19 `PreKeyMismatch`, 20 `ReplayDetected`,
21 `SkippedKeyLimit`, 22 `MalformedEnvelope`, 23 `MalformedRatchetState`,
24 `MalformedSafetyQr`, 25 `MalformedRecoveryPhrase`, 26 `MalformedVaultBlob`,
27 `InternalPanic` (caught at the FFI boundary).

## 9. Fuzz and test surface

`core/fuzz` is a standalone cargo-fuzz crate, excluded from the root workspace.
Targets: `bundle_decode`, `initial_message_split`, `envelope_decode`,
`safety_qr_decode`, `vault_blob_decode`, `ratchet_state_decode`. The normal gate runs
`tools/check-fuzz.mjs`, which checks layout, target parser calls, seed corpus
and `cargo check --locked --bins`; running the fuzzers needs nightly and is
outside the default gate. Seed corpus files come from the fixed fixtures.

## 10. Deviations summary for the cryptographer

1. Bundle SPK/PQSPK signatures do not cover `id` or `created_at`; OPKs are
   unsigned (D-42, R-01).
2. Header encryption is an optional extension beyond the blueprint's plain
   header; it uses a session header key and version byte `0x81`.
3. Safety number includes an explicit account identifier and pins the 5,200
   SHA-512 iteration count; exact Signal compatibility is not claimed.
4. Backup key HKDF uses decoded BIP-39 entropy as IKM.
5. Vault wrap and index HKDF labels are chosen here; the blueprint only names
   the db label.
6. Sparse ML-KEM ratchet, sealed sender, message franking and backup chunk
   encryption are not implemented; only the PQ hook and design note exist.
7. `ml-kem` 0.3.4 and the other primitive crates have the audit status recorded
   in DEPENDENCIES.md; no independent audit of this composition exists yet.
8. The FFI layer is a plain C ABI (allowed by the blueprint), exposes one-shot
   backup chunks and leaves `mls_*` wrappers to the MLS slice; safety number
   FFI takes encoded QR parties so the account identifier is included.

## 11. FFI facade, state blobs and Dart bindings (P02-S07)

The blueprint allows `flutter_rust_bridge` or a plain C ABI. `sg-ffi` uses a
plain C ABI over byte buffers (D-49) so the cache has no code-generation
dependency. Every exported call validates non-null pointers, converts lengths
checked, wraps the work in `std::panic::catch_unwind` and returns a stable
numeric error code (`0` success, `1..26` protocol errors, `27 InternalPanic`).
Outputs are heap buffers owned by the caller and must be released with
`sg_free`, which clears the bytes before freeing them. No secret is logged.

C ABI functions: `sg_protocol_version`, `sg_key_length`, `sg_validate_version`,
`sg_identity_create`, `sg_prekeys_generate`, `sg_session_start`,
`sg_session_accept`, `sg_session_encrypt`, `sg_session_decrypt`,
`sg_safety_number`, `sg_backup_phrase_generate`, `sg_backup_key_from_phrase`,
`sg_backup_encrypt_chunk`, `sg_backup_decrypt_chunk`, `sg_vault_key_derive`,
`sg_free`.

State blobs (all integers big-endian, all secret bytes zeroized on drop in
Rust):

- Identity secret blob: magic `SGID`, version `1`, 32-byte identity seed
  (37 bytes). `IdentityKeys::from_seed` derives the signing and DH keys; the
  public blob is magic `SGIP`, version `1`, signing public key (32), DH public
  key (32), DH signature (64): 133 bytes.
- Prekey secrets blob: magic `SGPK`, version `1`, flags (bit 0 = previous
  signed prekey present), current SPK `id(4) || created_at(8) || secret(32)`,
  PQSPK `id(4) || seed(64)`, `next_opk_id(4) || opk_count(4)`, optional
  previous SPK `id(4) || retired_at(8) || secret(32)`, then each OPK
  `id(4) || secret(32)`. `opk_count` is at most 100. PQSPK uses the same id as
  the SPK in the FFI generator and is re-signed deterministically on load.
  `prekeys_generate` returns the public upload bundle without an OPK; server
  OPK assignment is P03 work. `session_accept` still consumes an OPK after the
  first message authenticates when an initial message names one.
- Session blob: magic `SGSB`, version `1`, `ad_len(4)`, handshake AD bytes,
  then the `SGDR` ratchet state blob. The wrapper binds the AD used for every
  ratchet message; state framing errors return `MalformedRatchetState` or
  `InvalidParameters`.
- FFI session bootstrap: `session_start` encrypts an empty first Double
  Ratchet message under the handshake AD and returns the initial message;
  `session_accept` authenticates it before consuming an OPK. Each
  `session_encrypt` / `session_decrypt` takes the session blob and returns the
  next blob, so the caller stores the blob in SQLCipher. Blob integrity relies
  on that storage boundary, as for `RatchetState`.
- Safety number: because a party includes an account identifier, the FFI
  function takes two UTF-8 safety QR payloads (`sargoshi:verify:v1:...`) and
  returns the 60-digit number.
- Backup chunks: the FFI exposes one-shot ChaCha20-Poly1305 chunk encryption
  with caller-supplied 32-byte key, 12-byte nonce and associated data. The
  backup engine (later phase) owns the 1 MiB chunk framing, counter and
  final-chunk flag in AD. `mls_*` wrappers are not part of P02; they arrive
  with the MLS slice.

## 12. Gateway HTTP and WebSocket transport (P03-S02 to P03-S04)

The gateway stores and relays opaque envelopes. It does not decrypt message
content or inspect message metadata beyond delivery fields.

- Opaque account tokens: random 32 bytes from `getrandom`, base64url without
  padding, prefixes `at_` (access, 15 minute TTL), `rf_` (refresh, 30 day TTL,
  rotated on use) and `rt_` (registration, short TTL). Only SHA-256 hashes are
  stored. Refresh reuse revokes the device and all its tokens.
- One-time codes: 6 digits derived by HMAC-SHA256 with a separate
  `SG_OTP_PEPPER`, 5 minute expiry, 5 attempts, 5 sends per hour per identifier
  and 10 sends per hour per IP. A consumed code cannot be replayed.
- Key bundles: `PUT /v1/keys/{device_id}` decodes the published bundle and
  verifies it with `sg_crypto::identity::verify_bundle` before any database
  write, including the required post-quantum prekey. `GET /v1/keys/{username}`
  returns active device bundles and atomically consumes one one-time prekey per
  returned bundle; lookup is limited to 30 per minute per account.
- Lookup handle: `POST /v1/accounts/lookup-handle` rotates the lowercase
  lookup handle for the authenticated account; the old handle stops resolving.
  Registration lock is stored as an Argon2id PHC hash and checked before code
  consumption.
- Message relay: `POST /v1/messages/{username}` accepts up to 500 envelopes of
  at most 64 KiB each with class `message` or `call`, optional `ttl_s` of 1 to
  30 days, and an optional `Idempotency-Key` (8 to 128 characters). Replays
  with the same key and body return the stored response; a different body is a
  409 conflict. Envelopes are appended to Redis Streams `q:{device_id}` with a
  30 day `MINID` trim. Unknown device ids return in `missing_devices`; revoked
  devices of the target account return in `stale_devices`. Sends are limited
  to 120 per minute per account and 240 per minute per device.
- WebSocket: `GET /ws` requires bearer auth, replays pending stream entries in
  order as `{"id","device_id","ts","bytes"}` and accepts `{"ack":"<id>"}` to
  delete delivered entries. Each connection uses a dedicated blocking reader.
- Binary framing hook (PRF-11): 8-byte header magic `SGF1`, version 1, kind,
  compression, flags, big-endian u16 count and u32 payload length, followed by
  the payload (max 64 KiB). Compression algorithm 0 is none; Zstd is reserved
  and currently rejected with `CompressionUnavailable`. The JSON WebSocket
  form remains the active v1 transport.
- Hardening (P03-S05): all gateway limits and secrets are read from
  environment variables only. Request bodies are capped per route (8 KiB auth,
  64 KiB account and keys, 1 KiB account settings, `SG_MAX_BODY_BYTES` default
  2 MiB for relay). Token buckets keyed by IP, account and device reject with
  429 and `Retry-After`; fixed-window limits stay on the write endpoints.
  Logs pass through a redacting writer and request logging keeps only method,
  path, status and duration. Secret values use `SecretString` (redacted
  `Debug`, zeroized on drop, no `Display`); tokens, codes and lock secrets never
  appear in `Debug` output. The gateway container runs as user 10001 with a
  read-only root filesystem.

Dart bindings live in `apps/mobile/lib/platform/sg_crypto_bridge.dart`. Every
call runs inside `dart:isolate` `Isolate.run`, never on the UI isolate, and
converts a non-zero numeric code to `SgAppError(kind: SgErrorKind.ffi,
code: 'ffi.<code>')`. Android libraries for `arm64-v8a`, `armeabi-v7a` and
`x86_64` are built by `node tools/build-ffi.mjs --android` (called by the
Gradle `preBuild` task), copied to `src/main/jniLibs/<abi>/libsg_ffi.so` and
loaded as `libsg_ffi.so`; the files are generated and ignored by git. Host
tests load `build/native/host/libsg_ffi.so` built by
`node tools/build-ffi.mjs --host` or `SG_FFI_LIBRARY`. The Dart test completes
a real handshake and 100 messages each way.
