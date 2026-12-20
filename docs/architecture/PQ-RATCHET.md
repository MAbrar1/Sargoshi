# Sparse ML-KEM-768 ratchet design note (not implemented)

Status: design note for the cryptographer, required by blueprint 19.1. The code
ships only the `PqRatchetHook` trait and `DefaultPqRatchetHook` in
`core/crates/sg-crypto/src/ratchet.rs`; no post-quantum ratchet message exists
on the wire in v1.

## 1. Problem

PQXDH gives a post-quantum initial handshake, but after that the Double Ratchet
uses X25519 DH and symmetric chains. A future adversary with a large
cryptographically relevant quantum computer could recover the X25519 root key
from a recorded session. Classic Double Ratchet still gives forward secrecy
against later compromise unless the peer's current X25519 state is compromised
at that time; the gap is post-quantum forward secrecy and post-compromise
security for long-lived sessions.

A sparse ML-KEM ratchet (SPQR-style) adds infrequent ML-KEM-768 exchanges into
the root key, so an adversary must break both the classical ratchet and the
interleaved KEM to recover message keys.

## 2. Sizes and bandwidth cost

| Object | Bytes |
|---|---|
| ML-KEM-768 encapsulation key | 1,184 |
| ML-KEM-768 ciphertext | 1,088 |
| ML-KEM-768 decapsulation key (device storage only) | 2,400 |
| Current plain ratchet header | 41 |
| Encrypted ratchet header envelope overhead | 70 (version + nonce + 57) plus body tag |

A sparse PQ ratchet step adds a new ML-KEM-768 encapsulation key or ciphertext
to a message, or a separate control record. Each step costs at least 1,088
bytes in one direction and 1,184 bytes if the public key is sent. That is
roughly 6 to 8 small messages of overhead per step, or about 1.1 KB per
rekey direction.

## 3. Cadence options

| Option | Cadence | Cost | Trade-off |
|---|---|---|---|
| A. Time based | one PQ step every 7 days per active session | about 2.3 KB per week per direction | predictable, poor for short sessions |
| B. Message based | every 50 to 100 messages sent or received | about 1 to 2 KB per 50 to 100 messages | linear overhead, good for long chats |
| C. Chain based | after each classical DH ratchet turn, with a minimum interval | one KEM ciphertext per turn | simple trigger, higher overhead in bursty chats |
| D. Sparse state tree | append ML-KEM exchanges into a tree and keep a bounded skipped-key cache | 1 to 2 KB per added epoch | strongest recovery properties, most complex and hardest to audit |

All options must bound skipped epochs and state size, or a peer can force
unbounded storage. A reasonable starting proposal for review is option B with
a hard cap on cached epochs, combined with option A for idle sessions.

## 4. Proposed message flow (for review only)

1. Each side holds a current ML-KEM-768 key pair and publishes or sends the
   encapsulation key in a ratchet control field or a dedicated record.
2. When the cadence fires, the sender encapsulates to the peer's latest
   ML-KEM-768 key and mixes the resulting shared secret into the root key:
   `KDF_RK(new_root, kv_output)` or an additional HKDF label such as
   `Sargoshi/DR/v1/pq`.
3. The ciphertext (and, when rotating keys, the new encapsulation key) is
   authenticated under the existing root/session key before it changes the
   root state. A failed authentication must leave the state unchanged, as the
   classical ratchet does today.
4. The `PqRatchetHook` boundary is `before_send` / `before_receive`. A future
   implementation can emit or consume a PQ control record there without
   changing the classical Double Ratchet API.

Open questions for the cryptographer:

- Exact KDF label and ordering of the PQ secret relative to the classical root
  step; whether to use a separate ML-KEM-only root contribution.
- How to bind the PQ key to the classical ratchet header so a replay or
  cross-session splice fails without a new signature every message.
- Maximum skipped epochs, cache eviction and whether old epoch keys must be
  deleted immediately after use.
- Interaction with header encryption and state serialization version 2.
- Whether to require ML-KEM key exchange only on DH ratchet boundaries to keep
  the header format fixed.

## 5. Label and implementation status

The product label stays **"Post-quantum protected (beta)"**
(`sg_proto::POST_QUANTUM_LABEL`). It is honest only while that label is shown
and the handshake uses ML-KEM-768. The beta label must not be read as
post-quantum forward secrecy until this design is implemented and audited.
