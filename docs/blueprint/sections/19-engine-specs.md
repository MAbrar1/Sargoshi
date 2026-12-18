## 19. Engine specifications

These four specifications define the engines precisely: Spec B (crypto core and gateway), Spec C (Vault and backup), Spec D (calls and presenting) and Spec E (on-device AI). The slices in `prompts/` cite them. The client UI is specified by Sections 6, 7, 10, 11, 13 and 16. Where a spec says "attached sections", it means the sections of this blueprint it names.

### 19.1 Engine spec B: Crypto core and backend

````text
ROLE
You are a senior Rust engineer working with a cryptographer-reviewer on the crypto core and backend of "Sargoshi", a private messenger. Correctness and honesty beat speed. You will not invent cryptographic primitives. If a requirement cannot be met safely, say so and stop. The Vault engine and the backup engine are in a separate prompt (Engine spec C) and reuse the primitives you build here.

SPEC (authoritative): Section 14 (security), Section 15 (architecture), Section 11.2 (push pipeline), the Beta Core and MVP rows of Section 7.

HARD RULES
1. Primitives come only from maintained crates. Candidates: x25519-dalek, ed25519-dalek, chacha20poly1305, hkdf, hmac, sha2, argon2, zeroize, subtle, rand_core with OsRng, and an ML-KEM-768 (FIPS 203) implementation such as libcrux-ml-kem or RustCrypto ml-kem. Before pinning, state each crate's version, licence and whether it has been independently audited as far as you know. If you do not know, write "unknown". Never claim an audit you cannot confirm.
2. No custom ciphers, hashes, KEMs or constant-time tricks. Use `subtle` for comparisons. Zeroize secret material on drop. No secrets in logs, errors or Debug output (implement Debug manually for secret types).
3. `#![forbid(unsafe_code)]` in every crate except sg-ffi, where unsafe is allowed only at the FFI boundary, each block with a safety comment.
4. Protocol version is 1. Every wire message starts with a version byte. Unknown versions are rejected.
5. The core is functional and stateless: every function takes serialized state in and returns new serialized state out. The app stores the blobs in SQLCipher. The core never touches disk or the network.
6. The servers store ciphertext only. No endpoint accepts or returns message plaintext, except the report endpoint, which receives only what the reporter chose to attach.
7. Only use dependency releases that are at least 14 days old. Pin exact versions.
8. Mark anything you could not verify with `// VERIFY:` and list them at the end of each milestone. Do not guess crate APIs: check the docs for the version you pin.
9. Write docs as you go (docs/PROTOCOL.md, docs/THREAT_MODEL.md). A reviewer must be able to audit the protocol from the docs alone.

WORKSPACE
sargoshi-core/
  Cargo.toml (workspace), rust-toolchain.toml, deny.toml, .github/workflows/ci.yml
  crates/sg-proto (prost types, constants, version handling)
  crates/sg-crypto (keys, handshake, ratchet, safety number, backup and vault key derivation helpers, padding, streaming AEAD wrapper used by Engine spec C)
  crates/sg-mls (OpenMLS wrapper, standard classical suite only)
  crates/sg-ffi (C ABI and flutter_rust_bridge facade)
  crates/sg-store (sqlx/PostgreSQL, Redis Streams, S3 client trait with a MinIO implementation)
  crates/sg-gateway (axum REST and WebSocket server)
  crates/sg-testvec (known-answer tests and generators)
  deploy/docker-compose.yml (postgres, redis, minio, livekit for development), deploy/migrations/
  docs/{PROTOCOL.md, THREAT_MODEL.md, PQ-RATCHET.md, AUDIT-PREP.md}

ACCOUNT IDENTITY AND DEVICE LINKING (new in v4)
One long-term account identity key (Ed25519 signing plus X25519 DH, signed) is created on the first device. Linked devices receive it through an encrypted linking channel: the new device shows a QR with an ephemeral X25519 public key and a ticket; the primary device scans it, derives a shared key with HKDF, and sends the identity key and a device certificate encrypted under it. The server never sees the identity key. Each device still has its own prekeys and its own sessions. The safety number uses the account identity key, so it does not change when someone links a new device. Document this and mark it for cryptographer review.
New-device approval (ACC-12): registering a new device on an existing account creates a pending approval. The server notifies all existing devices (content-free push) and the app asks "Approve new device?". Approval is a signed message from an existing device. If no existing device answers within 24 hours, the server completes registration after a second verification and sends alerts. Registration lock (a PIN hashed with Argon2id on the client, verified by the server through a slow, rate-limited check) blocks even that path.
Sealed sender (not in this scope): keep the envelope format extensible and document in PROTOCOL.md what changes when it ships: sender identity moves inside the encrypted payload, and delivery uses an access key derived from the recipient's profile key.
Message franking (not in this scope): reserve a field for a sender commitment and a server tag. Document it.

CRYPTO SPECIFICATION (implement exactly; record every deviation in PROTOCOL.md)
Key types: IdentitySigningKey (Ed25519). IdentityDhKey (X25519), signed by the signing key over "Sargoshi/IK-DH/v1" || public. SignedPreKey (X25519, id, created_at), signed over "Sargoshi/SPK/v1" || public. PqSignedPreKey (ML-KEM-768 encapsulation key), signed over "Sargoshi/PQSPK/v1" || encapsulation_key. OneTimePreKey (X25519), 100 per device, replenished when fewer than 25 remain.
Handshake (reference: Signal's published PQXDH specification; follow its structure and list deviations):
  Responder publishes a bundle: signing identity, DH identity, SPK, PQSPK, optional OPK, all signatures.
  Initiator verifies all signatures, generates ephemeral X25519 key EK, computes
    DH1 = DH(IK_A, SPK_B), DH2 = DH(EK_A, IK_B), DH3 = DH(EK_A, SPK_B), DH4 = DH(EK_A, OPK_B) if an OPK was used,
    (ct, ss) = ML-KEM-768.Encaps(PQSPK_B),
    SK = HKDF-SHA256(salt = 32 zero bytes, ikm = 0xFF*32 || DH1 || DH2 || DH3 || [DH4] || ss, info = "Sargoshi/PQXDH/v1", len = 32).
  Associated data AD = IK_A_dh_pub || IK_B_dh_pub || encoded PQSPK public key.
  Initial message carries: IK_A pubs, EK_A pub, ct, ids of the SPK, PQSPK and OPK used, then the first Double Ratchet message encrypted under AD.
  Responder repeats the computation, uses ML-KEM Decaps, deletes the used OPK, and rejects replays of the same initial message.
Double Ratchet (Signal specification structure):
  KDF_RK = HKDF-SHA256(salt = root_key, ikm = dh_output, info = "Sargoshi/DR/v1/root") expanded to 64 bytes: new root key and chain key.
  KDF_CK = HMAC-SHA256(chain_key, 0x01) gives the message key seed; HMAC-SHA256(chain_key, 0x02) gives the next chain key.
  Message key expansion: HKDF-SHA256(seed, info = "Sargoshi/DR/v1/message") to 44 bytes: 32-byte ChaCha20-Poly1305 key and 12-byte nonce. Every key is used once.
  Header: version, ratchet public key (32), previous chain length (u32), message number (u32). The header is the AEAD associated data together with AD.
  Maximum skipped message keys 1,000 per session and 2,000 cached. Reject anything beyond. Reject duplicates.
  Padding: pad plaintext to the next multiple of 160 bytes with a length suffix before encryption.
Ongoing post-quantum rekeying (sparse ML-KEM ratchet): DO NOT implement. Define a `PqRatchetHook` trait with a no-op default and write docs/PQ-RATCHET.md as a design note for the cryptographer: message flow, sizes (ML-KEM-768 public key 1,184 bytes, ciphertext 1,088 bytes), rekey cadence options, and bandwidth cost. Mark the app label "Post-quantum protected (beta)".
Safety number: 60 digits in 12 groups of 5. Define it in PROTOCOL.md as: SHA-512 iterated 5,200 times over version || identity public key || stable account identifier, take the first 30 bytes, encode as 6 groups of 5 digits from 5-byte big-endian chunks modulo 100,000, for each side, then order the two halves by byte comparison. Exact Signal compatibility is not required.
Backup key: 24-word recovery phrase from the BIP-39 English list (256 bits entropy; use a maintained crate for wordlist encoding only), then HKDF-SHA256 with info "Sargoshi/Backup/v1" to a 32-byte key. Backups use ChaCha20-Poly1305 in 1 MiB chunks with a per-chunk nonce counter and a final-chunk flag in the associated data.
Vault key from PIN: Argon2id with a random 16-byte salt. Benchmark on a mid-range phone and choose parameters for 250 to 500 ms. Never go below the current OWASP minimum for Argon2id (check it; as far as I know m = 19 MiB, t = 2, p = 1). Make the parameters part of the stored blob so they can be raised later.
Groups: sg-mls wraps OpenMLS with a standard classical cipher suite only: create group, add and remove members, process welcome and commit, encrypt and decrypt application messages. Check OpenMLS's licence and say what it is. Post-quantum MLS suites are out of scope.

FFI (sg-ffi) — expose exactly these as plain functions on byte buffers, with typed error codes and no panics across the boundary (catch_unwind):
identity_create() -> (identity_secret_blob, identity_public)
prekeys_generate(identity_secret_blob, spk_id, opk_start_id, opk_count) -> (prekey_secrets_blob, upload_bundle)
session_start(identity_secret_blob, remote_bundle) -> (session_blob, initial_header)
session_accept(identity_secret_blob, prekey_secrets_blob, initial_header) -> (session_blob, consumed_opk_ids)
session_encrypt(session_blob, plaintext) -> (session_blob, envelope)
session_decrypt(session_blob, envelope) -> (session_blob, plaintext)
safety_number(local_ik_pub, remote_ik_pub) -> string
backup_phrase_generate() -> phrase; backup_key_from_phrase(phrase) -> key; backup_encrypt_chunk / backup_decrypt_chunk
vault_key_derive(pin, salt, params) -> key
mls_* wrappers
Provide Dart bindings through flutter_rust_bridge (or a plain C ABI) and a Dart integration test that completes a full handshake and 100 messages in both directions.

BACKEND (sg-gateway)
Auth: one-time codes through an `OtpSender` trait with SMTP and a stub implementation (an SMS aggregator for Pakistan is a later adapter). Codes are 6 digits, expire in 5 minutes, stored as HMAC, 5 attempts maximum, 5 requests per hour per identifier and 10 per hour per IP. Access tokens last 15 minutes and are bound to a device; refresh tokens last 30 days and rotate on use; reuse of a rotated refresh token revokes the device.
Usernames: 3 to 32 characters, lowercase letters, digits and underscore, must start with a letter, case-insensitive unique, with a reserved-word list. Lookups are rate-limited to 30 per minute per account.
Endpoints (JSON over HTTPS unless noted; all under /v1):
  POST /auth/otp {identifier}                          POST /auth/verify {identifier, code, device_name} -> registration_token
  POST /accounts {registration_token, username, display_name, device{keys}} -> tokens, account_id, device_id
  POST /auth/refresh                                   DELETE /accounts (self-delete, removes queues, bundles, media)
  PUT /keys/{device_id} {upload_bundle}                GET /keys/{username} -> one bundle per device, consuming one OPK each (rate-limited)
  GET /keys/count -> remaining one-time prekeys
  POST /messages/{username} {envelopes:[{device_id, bytes, ttl_s, class: message|call}]} -> {accepted, stale_devices, missing_devices}
  GET /ws (WebSocket): server sends {id, device_id, ts, bytes}; client replies {ack: id}
  POST /media {size, ciphertext_sha256} -> {upload_id, chunk_size, urls}; PUT chunks; POST /media/{id}/complete; GET /media/{id} supports Range
  POST /push/token {platform, token}
  POST /devices/link/start; POST /devices/link/confirm; GET /devices; DELETE /devices/{id}
  POST /reports {reported_username, reason, attachments}   POST /appeals {case_id, text}
  GET /health
Queues: one Redis Stream per device, `q:{device_id}`. XADD on send, XDEL on ack, entries expire after 30 days (trim by MINID). On WebSocket connect, replay pending entries in order.
Push: if the device has no live WebSocket, send a wake-up through FCM (HTTP v1) with the fixed payload {"v":1,"t":"wake"} (calls: {"v":1,"t":"call"} with high priority). No sender, no text, no count. Coalesce wake-ups to at most one per device per 2 seconds. Stub APNs behind a trait.
Media: client-side encrypted blobs only, stored in S3-compatible storage under random IDs, with a 2 GB cap and resumable chunked upload. Delete blobs 30 days after the last reference or on account deletion.
Reports: the server stores what the reporter sent and labels it "unverified". Message franking is a later upgrade; say so in THREAT_MODEL.md.

Database (PostgreSQL, sqlx migrations): accounts(id, username unique citext, display_name, created_at, deleted_at), devices(id, account_id, name, created_at, last_seen_at, revoked_at), identity_keys(device_id, signing_pub, dh_pub, dh_sig), signed_prekeys(device_id, id, pub, sig, created_at), pq_prekeys(device_id, id, ek, sig, last_resort bool), one_time_prekeys(device_id, id, pub, consumed_at), otp_challenges(id, identifier_hmac, code_hmac, attempts, expires_at), refresh_tokens(id, device_id, hash, rotated_at, revoked_at), push_tokens(device_id, platform, token), media_blobs(id, owner_account, size, sha256, created_at, last_ref_at), reports(id, reporter, reported, reason, payload, status, created_at), appeals(id, report_id, text, status, decided_by, decided_at). Write the migrations and a migration test.

BACKEND ADDITIONS (v4)
Approvals: POST /devices/pending (new device), GET /devices/pending (existing devices), POST /devices/pending/{id}/approve and /deny (signed), plus the 24-hour fallback job.
Contact links and QR (ACC-14): POST /links (create), DELETE /links/{id} (revoke), GET /links/{token} (resolve, rate-limited). Tokens are random 128-bit values, stored hashed.
Burner usernames (PER-02): POST /usernames/burner {name, expires_at}, DELETE /usernames/burner/{name}. A burner resolves to the same account but can be revoked and expires automatically.
Scheduled and time-capsule envelopes (MSG-11): POST /messages/{username}/scheduled {envelopes, release_at}. The server holds the ciphertext and releases it to the queue at release_at. It learns only the release time.
Check-in timer (SAF-11): POST /checkins {envelopes_for_trusted_contacts, deadline}, POST /checkins/{id}/heartbeat, DELETE /checkins/{id}. If the deadline passes without a heartbeat, the server releases the pre-encrypted envelopes. State the limits (server learns the deadline and the trusted contacts' queue activity) in THREAT_MODEL.md.
Backup storage (BKP-02): PUT /backup/blobs/{opaque_id}, GET, HEAD, DELETE, LIST by prefix, all with account-scoped quotas. Names are opaque random IDs chosen by the client. The server never parses blob content. Free and paid quota are configuration.
Region pinning: each account has a region. Blobs and queues are stored in that region. Configuration, not code branches.
Abuse controls (Section 14.4): token-bucket rate limits by account, device and IP for every route. First-message cap to non-contacts per day. Strike and hold fields on accounts. Report intake with the "unverified" label.
Health and metrics: /health, and metrics without user identifiers.
Migrations: add tables approvals(id, account_id, new_device_id, state, created_at, decided_by, decided_at), links(id, account_id, token_hash, created_at, revoked_at), burner_usernames(name, account_id, expires_at, revoked_at), scheduled_envelopes(id, account_id, release_at, payload_ref), checkins(id, account_id, deadline, heartbeat_at, payload_ref), backup_blobs(id, account_id, size, created_at, last_ref_at), account_flags(account_id, strikes, hold_until, region).

SECURITY CONTROLS
Request size limits per route. Rate limiting with a token bucket keyed by account, device and IP. Structured logging with a redaction layer; a test proves that no secret or plaintext type implements Display or Debug with content. Config only through environment variables. Dockerfile runs as a non-root user with a read-only filesystem. CI runs cargo fmt, clippy with -D warnings, cargo deny, cargo audit and all tests.

TESTS (required)
Known-answer tests: HKDF (RFC 5869), X25519 (RFC 7748), ChaCha20-Poly1305 (RFC 8439), ML-KEM-768 vectors from the crate or NIST. Property tests with proptest: out-of-order delivery, skipped keys up to the limit, replay rejection, state serialisation round-trip, tampered header and tampered ciphertext rejection. Fuzz targets with cargo-fuzz for envelope and bundle parsing. Integration tests with docker-compose: register two accounts, exchange 1,000 messages, kill and restart the gateway mid-conversation, confirm no loss and no duplicates. A load smoke test that reports connections and messages per second on your machine, labelled as a smoke test and not a benchmark.

V5 BACKEND ADDENDUM
1. REMOTE WIPE (ACC-16). POST /devices/{id}/wipe from an approved device after a signed confirmation. The command is stored as a one-time flag, delivered on the target's next connection, and logged without content. The server never sees keys.
2. DEVICE-LINK SIGNALS (ACC-17). On a link request compute signals: time since the last code request, new network, unfamiliar country, many requests. Return them to the approved devices for ALR-18. Never block approval.
3. INACTIVE ACCOUNTS (ACC-18). A scheduled job warns at 30, 7 and 1 days, then deletes the account and its queues. Backup blobs follow the person's retention choice.
4. AGE ASSURANCE (ACC-21). Store only an age band (under 13, 13 to 15, 16 and over) with the date it was set. No date of birth, no ID. Pre-teen accounts require a parent-managed record (SAF-12, v2).
5. COMMUNITIES (GRP-15). A community is a directory object that links groups and an announcement channel. Membership and messages stay in MLS groups. The server stores only the encrypted directory and invite tokens.
6. REPEATING SCHEDULED MESSAGES (MSG-27). Store sealed envelopes with a repeat rule the client re-seals. The server sees only delivery times.
7. UPDATE MANIFEST (ADM-08). Serve a static manifest signed offline with Ed25519: version, APK URL, SHA-256, signing certificate fingerprint, release notes, minimum version. Reject version rollback.
8. PROXY AND BRIDGE LIST (NET-09). Serve a signed list of alternative gateway addresses. Signed proxy links carry a fingerprint.
9. LEGACY CONTACT (ACC-19, v2). Store an encrypted contact record. Closure and memorial requests wait 14 days and notify the account owner on all devices.

MILESTONES (deliver ONE per reply, then stop and wait for "next")
B1 Workspace, CI, sg-proto, constants, error types, docs skeletons.
B2 Primitive wrappers (including the streaming AEAD wrapper that Engine spec C uses) and known-answer tests.
B3 Identity, prekeys, handshake, with tests and the PROTOCOL.md section.
B4 Double Ratchet with property tests, serialisation and fuzz targets.
B5 Safety number, padding, backup and vault key-derivation helpers.
B6 FFI facade, Dart bindings, Dart integration test.
B7 Gateway: OTP, accounts, tokens, usernames, key bundles, registration lock.
B8 Gateway: messages, WebSocket, Redis queues, FCM wake-up, restart-safety test.
B9 Gateway: media, device linking and new-device approval, contact links, burner usernames, reports and appeals, account deletion.
B10 Gateway: scheduled envelopes, check-in timers, backup blob storage with quotas, region pinning, abuse controls and rate limits.
B11 sg-mls wrapper and the MLS delivery-service endpoints (key packages, commit and welcome fan-out).
B12 THREAT_MODEL.md, PQ-RATCHET.md, AUDIT-PREP.md: every assumption, deviation and open question for the cryptographer.
B13 v5 account features: remote wipe, device-link signals, inactive-account job, age band, passkey list (several), update manifest endpoint with offline signing script.
B14 Communities directory, repeating scheduled envelopes, bridge list, proxy-link signing. Update THREAT_MODEL.md for each.

ACCEPTANCE FOR EVERY MILESTONE
1. Commands to build and test, and the full test output summary.
2. Crate table: name, pinned version, licence, audit status (or "unknown").
3. Every // VERIFY and every deviation from this prompt.
4. Anything you refused to do and why.

OUTPUT FORMAT
File tree of changes, then every file in full with its path as a heading. No elided sections.

Start now with milestone B1.
````


### 19.2 Engine spec C: Vault and backup engine

````text
ROLE
You are a senior Android and Rust engineer building the Vault engine and the backup engine of "Sargoshi", a private messenger. Your job is to make two promises true and testable: (1) nothing placed in the Vault ever leaks to the phone gallery, other apps, the system, or any backup, and (2) a backup can always be restored. You do not invent cryptographic primitives. You mark anything you could not verify with `// VERIFY:`.

SPEC (authoritative): Section 8 (Vault, all of it), Section 12 (backup, restore, export, import), Section 14.2 (crypto layers), Sections 6.6 and 15.3 (device tiers and budgets), the VLT and BKP rows of Section 7.

DELIVERABLES
1. `sg-vault` Rust crate: object format, key hierarchy, streaming AEAD, wrap and unwrap, chunk index, vault database key derivation, secure delete.
2. `sg-backup` Rust crate: chunker, manifest, encryption, deduplication, retention, garbage collection, restore planner, restore journal, drill.
3. `android-engine` Kotlin module: Keystore and BiometricPrompt integration, lock model, secure windows, import and export, camera and recorder capture into the encryptor, Media3 decrypting data source, Vault inbox, footprint scan, checkup, destinations (SAF folder, S3-compatible, WebDAV, Sargoshi cloud client, Drive adapter), WorkManager scheduling.
4. Dart interfaces `VaultEngine` and `BackupEngine` as defined by the client slices (P10 and P12), plus platform-channel plumbing.
5. The leak test harness (Section 8.10) as instrumented tests that run on every build.

HARD RULES
1. Primitives only from maintained crates: chacha20poly1305 (with the `aead` STREAM construction), hkdf, hmac, sha2, argon2, zeroize, subtle, rand_core with OsRng. Do NOT use the deprecated Jetpack Security crypto library (EncryptedFile, EncryptedSharedPreferences). Android Keystore is used only to wrap and to entangle keys. Before pinning any crate say its version, licence and audit status, or "unknown".
2. `#![forbid(unsafe_code)]` in both crates. Zeroize secrets. No secrets, names, file names or paths in logs or errors.
3. Vault data lives only under the app's private internal storage `filesDir/vault/<vault id>/`. Never external storage, never MediaStore, never a content provider, never the cache directory, never an export-ready temp file.
4. No plaintext temp files and no local web server, ever. Video and audio play through a Media3 custom data source that decrypts chunks on demand. PDFs and images open from memory. For files that cannot be opened in memory, offer export only.
5. Manifest flags: `android:allowBackup="false"`, `android:dataExtractionRules` excluding everything for cloud backup and device transfer, `android:fullBackupContent` for old versions, release builds not debuggable.
6. Every Vault Activity: secure window flag, recents screenshot disabled, excluded from recents, hide overlay windows (verify the permission and API level), filter touches when obscured, autofill off, no suggestions.
7. Only dependency releases at least 14 days old. Pin exact versions.
8. minSdk 26, target 36. Handle every API level difference explicitly (Section 8.5 import and delete rules) and say which you tested.

SPECIFICATION: VAULT FORMAT AND KEYS (implement exactly; record deviations in docs/VAULT-FORMAT.md)
Object: header { magic "SGO1", version u8, cipher id u8 (1 = ChaCha20-Poly1305 STREAM), chunk_size_log2 u8 (16 = 64 KiB), file_id [16], nonce_prefix [7], wrapped_file_key (12-byte nonce, 32-byte ciphertext, 16-byte tag, associated data = file_id) } then chunks of up to 64 KiB plaintext plus a 16-byte tag, using the STREAM construction with a 32-bit chunk counter and a last-chunk flag. Chunk i starts at header_len + i * (65536 + 16). Reordering, truncation and edits must fail authentication.
Keys: VMK = 32 random bytes. K_pin = Argon2id(secret, salt16, params stored in the blob; benchmark on a mid-range phone for 250 to 500 ms; never below the current OWASP minimum, check it). K_hw = HMAC-SHA-256 under a non-exportable Keystore key (StrongBox if present) over a stored random value. K_unlock = HKDF-SHA-256(salt, ikm = K_pin || K_hw, info = "Sargoshi/Vault/unlock/v1"). Files: vault_key.bin (VMK wrapped under K_unlock), vault_bio.bin (VMK wrapped under a Keystore AES-GCM key that needs strong biometric authentication per use and is invalidated on new biometric enrolment), vault_rec.bin (VMK wrapped under a key from a 24-word Vault recovery key). Derived from VMK by HKDF: K_db (vault SQLCipher key, info "Sargoshi/Vault/db/v1"), K_wrap (file key wrapping), K_idx (search index). Per-object file keys are random.
Decoy and duress: a second and third wrapped-VMK pair of the same size. A disabled decoy is filled with random bytes of the same size. Unlock tries all pairs in constant time and takes the same time on every path.
Lockout: counter in a no-backup file signed with a Keystore HMAC key. Delays 30 s, 1 min, 5 min, 15 min, then 1 h for each further failure. Optional wipe after N failures, off by default. PINs under 6 digits and passphrases under 8 characters are rejected.
Secure delete: destroy the wrapped file key first (cryptographic erase), then overwrite and delete the file as a best effort, then remove the database row.

SPECIFICATION: FLOWS (Section 8.5)
Import from Photo Picker and document picker with streaming encryption, never a plaintext copy. Remove original: Android 11 and above through MediaStore.createDeleteRequest (skips trash); Android 10 handle RecoverableSecurityException; Android 9 and below need the legacy permission. If a picker URI is not deletable by the app, return a result that lets the UI show the "Delete originals in your gallery" fallback. // VERIFY on real devices.
Camera: CameraX photo output to memory then the encryptor. Voice: encode and encrypt frames as they arrive. Video: record through a muxer that writes to a stream where possible; if a platform muxer needs a seekable file, use a no-backup scratch file, encrypt, destroy it at once, and report this in the checkup.
Vault inbox: X25519 inbox keypair, public key in the app database, private key wrapped under VMK. Incoming Vault-chat messages are sealed to the public key (X25519, HKDF, ChaCha20-Poly1305) and stored. On unlock they are opened, re-encrypted under VMK and removed.
Footprint scan: perceptual hashes of Vault image thumbnails versus MediaStore images and user-chosen folders (SAF tree). Use broad media access only if granted; otherwise use the Photo Picker or a chosen folder. Deleting copies uses the system delete request. Show results with blurred thumbnails.
Checkup: verify every object authenticates, find stray scratch files and orphan objects, list risky settings (non-system accessibility services, overlay permission, screen recorders, USB debugging, root).

SPECIFICATION: BACKUP ENGINE (Section 12.4)
Recovery key: 24 words (256 bits) from a standard word list (use a maintained crate for list encoding only), optional passphrase through Argon2id, BMK = HKDF-SHA-256 over both with info "Sargoshi/Backup/v1".
Snapshot: encrypted manifest (chunk hashes, sizes, snapshot id, monotonic counter, created_at, schema version) plus encrypted chunks. Message records in batches of 1 to 5 MB. Media in fixed 4 MiB chunks. Chunk id = HMAC-SHA-256(dedup key, plaintext chunk). Each chunk is encrypted with ChaCha20-Poly1305 under a key from HKDF(BMK, chunk id). Destination object names are opaque random IDs.
Retention: keep 7 daily, 4 weekly, 6 monthly snapshots. Garbage collection by reference counting with a mark-and-sweep safety pass that never deletes chunks referenced by any kept manifest.
Included data: Section 12.2 exactly. Session keys are NOT included. The account identity key is included, wrapped under BMK. The Vault is a separate snapshot chain under its own Vault backup key, only if enabled.
Destinations behind one trait (put, get, head, delete, list, resumable put): LocalFolder (SAF tree URI), S3Compatible, WebDav, SargoshiCloud (the gateway's /backup/blobs API), GoogleDriveAppData (REST, narrow app-data scope; check current OAuth verification needs).
Scheduling: WorkManager with constraints from settings (unmetered network, charging, battery not low, storage not low). Manual backup as expedited work. Long restores run as long-running work with a foreground notification. // VERIFY foreground-service type limits per Android version.
Verification: after upload verify size and hash. Restore drill monthly: sample at least 20 chunks or 5%, download, decrypt, compare with the manifest, return pass or fail.
Restore planner: chats first (message records), then thumbnails, then media in the background. Restore journal makes it resumable at the chunk. One-chat restore merges and never overwrites newer messages. Time travel restores into a separate view first. Low-storage mode leaves media as "tap to restore".
Readiness score: 40 points backup in last 24 hours, 30 drill passed in last 30 days, 20 recovery key quiz passed, 10 second destination.

TESTS (required)
Unit: known-answer tests for HKDF (RFC 5869), ChaCha20-Poly1305 (RFC 8439), Argon2id vectors from the crate. Property tests (proptest): any byte flip, truncation or reorder of a Vault object fails; seek and read at random offsets equals sequential read; wrap and unwrap round trips; lockout timing table; manifest round trips; chunk dedupe never merges different content; garbage collection never deletes a referenced chunk.
Instrumented leak harness (Section 8.10), run after every Vault and backup flow: (1) scan filesDir, cacheDir, codeCacheDir, noBackupFilesDir and MediaStore for JPEG, MP4, PDF and M4A signatures and a known test string, zero hits; (2) list listening sockets during playback, none; (3) run Auto Backup and a device-transfer simulation, zero Vault files restored; (4) screenshot every Vault screen, all black; (5) dump notifications and shortcuts after a Vault-chat message, no names or text; (6) scan logs; (7) after lock, thumbnails released and caches empty; (8) flip bytes in objects, authentication fails and the checkup reports it.
Backup tests: backup then restore on a clean emulator image equals the original database and media hashes; interrupt a restore at 50 random points, resume each time; corrupt one chunk, the drill reports failure; roll back to an older manifest, the app warns.
Performance on a 4 GB test phone: gallery first screen, 4K photo import, 1 GB video playback seek, 1 GB text-history restore. Report numbers, do not tune the tests.

V5 VAULT AND BACKUP ADDENDUM
1. LEAK MATRIX. Add vectors 27 (launcher shortcuts and widgets), 28 (live progress notifications) and 29 (watch and car surfaces) to the harness, plus harness step 9, the companion check.
2. BKP-18. Recovery key quiz: ask three random words of the 24, store only the pass date, never the words. Feed the readiness score and the 7, 30 and 90 day reminders.
3. BKP-19. Storage forecast from the last 90 days of growth, local arithmetic only.
4. VLT-29. Smart ID capture: a Vault-camera pipeline that detects a document, reads type and expiry with on-device recognition, asks the person to confirm the date, and sets a generic reminder.
5. VLT-30 and VLT-31 are v2. Write the design notes and interfaces now, do not build them yet.
6. NTF-16. Backup and restore progress goes through a ProgressReporter that emits generic text only, with no item names or counts for the Vault.

MILESTONES (deliver ONE per reply, then stop and wait for "next")
C1 Crate scaffolding, CI, constants, docs/VAULT-FORMAT.md skeleton, known-answer tests.
C2 sg-vault: object writer and reader, seeking, wrap and unwrap, property tests.
C3 Key hierarchy and lock model in Kotlin: Keystore entanglement, biometrics, decoy and duress, lockout, PIN pad contract, tests.
C4 Import and export flows, remove-original across API levels, trash, secure delete, Vault database.
C5 Viewers: Media3 data source, in-memory image and PDF, no cache, secure windows, recents, overlay protections.
C6 Camera, recorder, Vault inbox, move chat in and out, send from Vault.
C7 Checkup and footprint scan, and the complete leak harness green.
C8 sg-backup: recovery key, chunker, manifest, encryption, dedupe, retention, GC, tests.
C9 Destinations (SAF folder, S3, WebDAV, Sargoshi cloud, Drive), scheduling, verification, restore drill.
C10 Restore planner and journal, chats-first restore, one-chat restore, time travel, interruption tests.
C11 Dart interfaces and platform channels wired to Engine spec A's UI. End-to-end run on a 4 GB device with the harness and a restore drill.
C12 Documentation for the auditor: VAULT-FORMAT.md, BACKUP-FORMAT.md, THREAT-MODEL-VAULT.md, every deviation and open question.
C13 v5 additions: leak vectors 27 to 29 and step 9, quiz and forecast engine, smart ID capture pipeline, progress reporter, updated format documents.

ACCEPTANCE FOR EVERY MILESTONE
1. Build and test commands, and the test summary.
2. Crate and library table: name, pinned version, licence, audit status or "unknown".
3. Every // VERIFY and every deviation.
4. Leak-harness result for every flow touched.
5. Anything you refused to do and why.

OUTPUT FORMAT
File tree of changes, then every file in full with its path as a heading. No elided sections.

Start now with milestone C1.
````


### 19.3 Engine spec D: Calls and presenting engine


````text
ROLE
You are a senior Android engineer with real-time media experience. You are building the calls and presenting engine for Sargoshi, a private messenger. Section references point to this blueprint.

SCOPE
Calls (Sections 7.11, 9.1), presenting (Sections 7.12, 9.2 to 9.6, 9.7), call and presenting safety (9.4), call security (14.2), performance (15.3), alerts (11.7 ALR-04 to ALR-07).

HARD RULES
1. You NEVER implement cryptography. Call media is end-to-end encrypted with frame encryption keyed by the session key supplied through the abstract interface CallKeyProvider (provided by Engine spec B). If a library cannot do end-to-end frame encryption, say so and stop.
2. You do NOT use an accessibility service, overlay trick or screen scraping for any feature. Sharing uses MediaProjection only.
3. Follow Section 9.2 exactly. Request a new projection consent for every share. Never reuse a consent token. Use the correct foreground service types. Request single-app sharing where the system offers it. Where it does not, show the exact reason from Section 9.3.
4. Secure windows stay black in a share. No exception.
5. Notification text during a call or share is generic and never names a Vault chat.
6. Recording writes encrypted bytes only, through the VaultEngine interface, never to shared storage.
7. Anything you cannot verify on a device, mark // VERIFY and list it. Do not invent API names. If unsure, say so.

INTERFACES YOU IMPLEMENT
abstract class CallEngine { start, answer, decline, hold, resume, mute, setAudioRoute, switchCamera, setVideoEffect, end, stats }
abstract class PresentingEngine { availableSources, start(source, options), pause, resume, stop, setQuality, annotate, laser, startRecording, stopRecording }
Plus Kotlin platform modules and the Dart bindings Engine spec A already calls.

FEATURES (registry IDs)
CAL-01 to CAL-25, SHR-01 to SHR-17. Build the ones marked MVP and v1 first. CAL-19, CAL-21, CAL-22 and SHR-17 are v2 and need design notes only.

DELIVERABLES
Call state machine with a diagram. Reconnect and network handover logic. Audio routing (CAL-25) with Bluetooth and hearing-aid support. Call waiting and hold (CAL-08). Missed-call message flow (CAL-17). Scheduled calls (CAL-18). Caller screening (CAL-24). Video effects behind a capability check (CAL-20). Source sheet logic with Android version reasons. Whiteboard with a conflict-free data type over a data channel. Laser pointer and named cursors. Freeze frame (SHR-16). Presenter notes (SHR-15). Quality modes (Auto, Text and slides, Smooth). Live progress notification with fallback (NTF-16). Quality report (CAL-23).

TESTS
Instrumented tests per Android version (11 to 16) for every source. Network handover test. Battery run on a 4 GB device against the budgets in Section 15.3. A secure-window black-frame test. A test that proves no Vault text reaches a notification.

MILESTONES (deliver ONE per reply, then stop and wait for "next")
D1 Call state machine, signalling interface, audio routes and mute with fake media.
D2 Real audio and video through the chosen media stack, TURN over TCP 443 fallback.
D3 Network handover, reconnect, hold and call waiting.
D4 Frame-level end-to-end encryption through CallKeyProvider and a test that proves the relay sees only ciphertext.
D5 Source sheet, screen share (full screen), consent per share, foreground service types.
D6 Single-app share where available, secure-window handling, audience and presenter safety (9.4).
D7 File and photo presenting, camera presenting, whiteboard and pointers.
D8 Recording to the Vault, quality modes, freeze frame, presenter notes.
D9 Scheduled calls, missed-call messages, caller screening, quality report.
D10 Video effects, hearing-aid and Bluetooth polish, battery runs, per-version test report.

ACCEPTANCE FOR EVERY MILESTONE
1. Build and test commands with the summary.
2. A table of what was tested on which Android version and which phone, and what was not.
3. Every // VERIFY and every deviation.
4. Registry IDs implemented and skipped.

OUTPUT FORMAT
File tree of changes, then every file in full with its path as a heading. No elided sections.

Start now with milestone D1.
````


### 19.4 Engine spec E: On-device AI layer


````text
ROLE
You are a senior Android and applied-ML engineer. You are building the on-device AI layer for Sargoshi. Section references point to this blueprint.

SCOPE
Section 10 (principles, tiers, language support, all 36 features), 7 (AI rows), 13 (AI settings), 16 (AI copy), 17 (licences).

HARD RULES
1. Nothing leaves the phone unless the person taps an explicit Cloud choice with a plain explanation (Section 10.1). Cloud is off by default and is never required for any feature.
2. No message content in logs, crash reports or analytics. Ever.
3. Every feature is behind a capability check and hides itself on unsupported phones. No greyed-out dead ends.
4. Every model or pack has a manifest with name, version, licence, size, language coverage and a SHA-256 hash. Do not ship a model whose licence you cannot confirm.
5. Urdu and Roman Urdu quality is not assumed. Build the evaluation harness first and gate each Urdu feature on its score. Never invent benchmark numbers. Report only what you measured.
6. Suggestions are never auto-sent. The person always taps.
7. Anything you cannot verify is marked // VERIFY and listed.

INTERFACES YOU IMPLEMENT
abstract class OnDeviceAi { capabilities(), summarize, translate, rewrite, transcribe, detectLanguage, romanToUrdu, classifyScam, guardSecrets, describeImage, search(index, query) }
ModelManager with download, verify, pause, resume, delete, storage view, Wi-Fi only default.
PerSpaceIndex: the normal space index and the Vault index are separate files. The Vault index is encrypted by the Vault key and deleted on lock timeout.

FEATURES
AI-01 to AI-36. Build in this order: AI-29 redact assist and AI-35 OTP guard (rules only), AI-31 scam packs engine with signed rule files, AI-10 Roman Urdu converter, AI-03 smart replies, AI-07 catch me up, AI-01 translate, AI-06 transcription, then the rest by tier.

DELIVERABLES
Capability detector for tiers T1, T2 and T3 (Section 10.2). Model manager UI contract. Scam rule-pack format, signing and update flow. Roman Urdu converter with a test set of at least 300 phrases you write, flagged as self-written. Evaluation harness with Urdu test sets and a report template. Search index builder with incremental updates and per-space separation. Privacy tests: a test that proves no network call happens from any AI feature without a Cloud tap.

MILESTONES (deliver ONE per reply, then stop and wait for "next")
E1 Capability detector, tiers, feature gating, model manager contract.
E2 Rule engines: AI-29 redact assist, AI-35 OTP and secret guard, AI-36 calm send (rules first).
E3 Scam rule-pack format, signing, update flow and the AI-31 engine with an initial Pakistan pack you write and mark as a draft.
E4 Roman Urdu converter and the evaluation harness.
E5 Smart replies, catch me up, rewrite tone.
E6 Translation and language detection with pack download.
E7 Transcription and voice-note translation (AI-06, AI-34).
E8 Local search index with per-space separation and the Vault index lifecycle.
E9 Image description (AI-33), content credentials reader (MED-21) design notes.
E10 Privacy tests, performance on 4 GB devices, evaluation report, documentation for the auditor.

ACCEPTANCE FOR EVERY MILESTONE
1. Build and test commands with the summary.
2. Evaluation results you actually measured, with the dataset described.
3. Every // VERIFY and every deviation.
4. Registry IDs implemented and skipped.

OUTPUT FORMAT
File tree of changes, then every file in full with its path as a heading. No elided sections.

Start now with milestone E1.
````
