## 1. Vision, positioning and distinctiveness audit

### 1.1 Positioning

**Private by default. Yours completely.** Sargoshi is the messenger where your chats, your photos and your files are protected in a real private vault, where you decide the rules for every message, where AI works on your phone, and where a lost phone is a bad day, not a lost life.

Why someone leaves WhatsApp for Sargoshi, in order of strength:

1. **The Vault.** One place for private chats, photos, videos, audio, files, notes and ID scans that never appears in the phone gallery, Google Photos, file managers or search. WhatsApp's Chat Lock hides chats only.
2. **Rules on every message.** Choose who can forward, export, search or keep a message, and for how long, with honest labels about what a phone can and cannot enforce.
3. **Backup you can trust.** Versioned, verified by restore drills, restored chats-first, to destinations you choose.
4. **Urdu-first and weak-network-first.** Roman Urdu conversion, offline queue, lite mode, 4 GB phones as the design target.
5. **Presenting, not just sharing.** Share a whole screen, one app, a file, the camera or a whiteboard.
6. **On-device AI** with a model manager and a hard promise: nothing leaves the phone without a labelled tap.

### 1.2 What rivals ship (verified 20 Nov 2026 unless noted)

| Rival | Relevant features found | What it means for Sargoshi |
| --- | --- | --- |
| WhatsApp | Usernames (2026), passkeys, Chat Lock with a secret code and per-chat biometric re-authentication, Advanced Chat Privacy (blocks export, auto-download and AI use in a chat), voice message transcripts, view-once voice, group message history for new members, AI summaries and Incognito Chat built on Private Processing (secure hardware enclaves), Side Chat for private AI help inside a chat | Usernames, chat lock, passkeys and AI summaries are now **table stakes**. Sargoshi must beat them on vault depth, rule control, backup quality and local AI |
| Signal | Usernames, post-quantum ratchet (SPQR), Secure Backups (daily, 64-character recovery key, all text plus recent media free, paid plan for more, offload of old media), local encrypted backups, cross-platform restore, Automatic Key Verification (Aug 2026), local encrypted phone-to-phone transfer | Backup and key verification are the new bar. Sargoshi matches them and adds versions, restore drills and destination choice |
| Telegram | A setting to disable sharing in private chats (shipped, per Telegram’s blog of 1 Mar 2026) and automatic reminders from dates in chats (iOS beta, found 20 Nov) | Message rules and smart date reminders are moving into mainstream. Sargoshi ships a complete rule set |
| ChatFort, Arattai, others | Urdu plus E2EE on iOS (ChatFort), Indian super-app (Arattai) | Urdu polish and the vault are the open ground (carried) |

### 1.3 Distinctiveness audit (what I could and could not find)

| Sargoshi feature | Nearest rival feature found | Difference | Confidence |
| --- | --- | --- | --- |
| Full Private Vault with zero system footprint, decoy and duress PINs, footprint scan (VLT module) | WhatsApp Chat Lock (chats only); OS-level vaults such as Android Private Space, Samsung Secure Folder, Google Photos Locked Folder | One vault inside the messenger covering all media types, with a scanner that finds leftover copies and a published leak test | Not found in major messengers' public docs. Not exhaustively searched |
| Message Rules per message with visible rule badges (RSL module) | WhatsApp Advanced Chat Privacy (per chat), Telegram’s disable-sharing setting for private chats | Per-message and per-chat, richer set, honest enforcement labels | Partly overlaps. Treat as a strong feature, not a first |
| Presenting system (SHR module) | Screen sharing in WhatsApp, Telegram and Signal calls | Source choices, in-app presenting that works on every Android version, whiteboard, recording to vault | Not exhaustively searched |
| Restore drills and chats-first restore (BKP module) | Signal Secure Backups | Verification and versions on top | Not found in rivals' docs |
| Personas and burner usernames (PER module) | Usernames in WhatsApp and Signal | Different identity per group, temporary usernames for strangers | Not found in rivals' docs |
| Safety check-in timer (SAF-11) | Location sharing | Timer that alerts trusted contacts if you do not confirm | Not found in rivals' docs |
| Urdu-first AI with a model manager (AI module) | WhatsApp AI via Private Processing in the cloud enclave | Runs on the phone, with Urdu and Roman Urdu | Differs in where it runs |

**Rule for marketing.** Say "the only messenger with X" only after a documented prior-art check on the day you publish the claim.


### 1.4 Rival check refresh (22 Nov 2026)

New facts found on 22 Nov 2026. Where a source is a trade or news report rather than the company's own page, the table says so in Section 5.

| Rival | New since v4 | What it means for Sargoshi |
| --- | --- | --- |
| WhatsApp | Member labels and text stickers in groups. A "Notify for: Highlights" mode for groups. A mentions and replies filter (Android beta). Event upgrades (maybe, plus one, end time, pinned events). Parent-managed accounts for pre-teens. A lockdown-style protection for high-risk people (rolled out from Jan 2026). Warnings for suspicious device-linking requests. Multiple passkeys. Missed-call messages (Dec 2025). Chat transfer between iPhone and Android. Separate chats with its AI | Member labels, Highlights notifications, lockdown, link-scam warnings, missed-call messages and parent-managed accounts are now **table stakes**. v5 adds all of them (GRP-14, NTF-18, PRV-17, ACC-17, CAL-17, SAF-12) |
| Signal | Group member labels (Mar 2026). Pinned messages (Jan 2026). Anti-phishing warnings (May 2026). Sticker replies (iOS 8.36, Nov 2026). Face blurring in the photo editor and account transfer to a new device | Matches v4 backup and key-verification findings. Member labels (GRP-14) added. Automatic face blur added as a per-chat option (MED-23) |
| Telegram | Communities linking groups and channels (Jul 2026). Member tags (Mar 2026). A setting to disable sharing in private chats (Mar 2026). AI guardians that screen new group members (Jun 2026). Welcome messages (Aug 2026). Repeating scheduled messages (Nov 2025). Watch apps for Apple Watch and Android (Jun 2026). Group ownership transfer (Feb 2026). AI Editor for translate and fix (Mar 2026). Chat automation through bots | Communities (GRP-15), welcome messages and captcha (GRP-16), ownership succession (GRP-18), repeating scheduled messages (MSG-27), watch support (DSK-05) added |
| Threema | Spam group reporting with creator blocking (Nov 2026) | Group spam is an industry-wide problem. GRP-17 and SAF-16 added |
| Android 16 | Progress-centric notifications (`Notification.ProgressStyle`) with promoted visibility for start-to-end journeys | Used for backup, restore, large uploads, check-in timers and presenting (NTF-16) |

### 1.5 Competitive scorecard and the moat

"Not found" means not found in public documentation and news on 22 Nov 2026. It is not proof of absence. Sargoshi cells show the planned phase.

| Capability | Sargoshi | WhatsApp | Signal | Telegram |
| --- | --- | --- | --- | --- |
| Usernames without a phone number | MVP | Yes (rolling out) | Yes | Yes |
| Multiple passkeys | v1 | Yes | Not found | Not found |
| Member labels in groups | v1 | Yes | Yes | Yes |
| Communities of groups | v1 | Yes | Not found | Yes |
| Lockdown mode for high-risk people | v1 | Yes | Not found | Not found |
| Device-link scam warnings | v1 | Yes | Partial (phishing warnings) | Not found |
| Parent-managed child accounts | v2 | Yes (pre-teens) | Not found | Not found |
| Per-message rules with honest labels | v1 | Per chat only | Not found | Setting for private chats |
| Full media Vault with zero system footprint, decoy and duress | MVP and v1 | Chats only (Chat Lock) | Not found | Not found |
| Versioned backup with restore drills and chats-first restore | MVP and v1 | Not found | Secure Backups, local backups, no drills found | Not found |
| On-device AI with Urdu and Roman Urdu | MVP and v1 | Cloud enclave | Not found | Cloud network (Cocoon) |
| Outage and nearby messaging with no internet | v2 | Not found | Not found | Not found |
| Source-choice presenting with whiteboard and recording to the Vault | v1 | Screen share | Screen share | Screen share |
| Watch and car companions | v2 | Not found | Not found | Watch apps (Jun 2026) |

**The moat, in order of defensibility.**

1. **Proof.** Published leak tests, restore drills, an audit report and a transparency report. Rivals can copy a feature in a month. They cannot copy a track record.
2. **Depth in one place.** The Vault (all media types, zero footprint, decoy, footprint scan) is a large engineering surface. Chat Lock-style features are shallow by comparison.
3. **Local first.** AI, search and Urdu conversion run on the phone, so privacy cost is zero and it works offline.
4. **The market.** Urdu-first, 4 GB phones, data-cost awareness, outage resilience, Pakistan-specific scam packs and prayer-aware focus profiles. Global rivals prioritise elsewhere.
5. **Design quality.** A consistent system (Section 6) lets the team ship more without the app feeling stitched together.

**How to keep the lead.** Run the rival check (Section 1.4) every month. Keep one owner for the "table stakes" list. Never spend Beta Core capacity on copies of rival features before the Vault, backup and transport are proven.

### 1.6 What v6 adds to the moat

The v5 moat was the Vault, Message Rules, proven backups, local Urdu AI and a resilient transport. v6 deepens each and adds four things rivals do not combine in one app: **Spaces** (Personal, Work, Family and School in one app with separate locks and notification profiles), a **private assistant** that can search every chat you allow, draft, plan and act but only after an approval card, a **speed budget that is tested** on a low-end phone, and a **complete Urdu stack** (Naskh and Nastaliq, Roman Urdu search, Pakistani formats, Ramadan mode). None of these makes the product unbeatable; each is a reason to switch that the ledger tracks and the tests can prove.
