## 5. Research log and corrections to v4 and v3

| Topic | Finding | Source type | Date |
| --- | --- | --- | --- |
| WhatsApp 2026 | Usernames, passkeys, Advanced Chat Privacy, Chat Lock secret code and per-chat biometric re-auth, transcripts, view-once voice, group history for new members, Incognito Chat and Side Chat built on Private Processing | News and trade reports, May to Jul 2026 | 20 Nov 2026 |
| Signal 2025 to 2026 | Secure Backups (Sept 2025, 64-character recovery key, daily archive, text plus 45 days of media free, paid plan for more), local encrypted backups on iOS and desktop, cross-platform restore, Automatic Key Verification (Aug 2026) | Signal blog and trade reports | 20 Nov 2026 |
| Telegram 2026 | Automatic reminders from dates (iOS beta). The forwarding and copy-protection beta reported on 20 Nov is superseded by the shipped disable-sharing setting (see the 22 Nov row below) | Trade report | 20 Nov 2026 |
| Android screen sharing | Android 14 introduced app screen sharing. Consent is needed before each session. The projection token is single-use. A foreground service of type media projection is required. App sharing excludes status bar, navigation bar and notifications. Callbacks report resize and visibility. Android 15 lets an app detect being captured | Android developer documentation | 20 Nov 2026 |
| Android 15 QPR1 | Status-bar stop chip. A share ends when the screen locks (secondary source) | Developer blog | 20 Nov 2026 |
| Single-app picker rollout | Appeared in Android 14 QPR2 on Pixel, available to all Android devices in Android 15 | Android Authority | 20 Nov 2026 |
| On-device system AI | ML Kit GenAI (summarisation, proofreading, rewriting, image description, speech recognition, prompt) runs on AICore and Gemini Nano on listed phones only. Foreground only. Per-app quota. Basic speech recognition on API 31+ | Google developer docs | 20 Nov 2026 |
| On-device translation | ML Kit lists Urdu, Hindi, Arabic, Persian, Bengali, Gujarati, Marathi, Tamil, Telugu and others. **Not** Pashto, Sindhi or Punjabi. Non-English pairs go through English | Google developer docs (page dated 19 Sep 2025) | 20 Nov 2026 |
| File encryption on Android | Jetpack Security crypto library deprecated (June 2024). Keystore keys can require biometric authentication per use. Tink is the suggested alternative | Android developer blog | 20 Nov 2026 |
| Android backup | Auto Backup is on by default, limited to 25 MB per app in Drive, and also feeds device-to-device transfer. Exclusions need `dataExtractionRules` (Android 12+) or `fullBackupContent` (11 and below). Cache and no-backup directories are excluded | Android developer docs and OWASP MASTG | 20 Nov 2026 |
| Pakistan devices | Android about 92% of mobile traffic (June 2026). Android 13 18%, 11 15%, 15 14%, 12 11%, 14 10%, 16 10%. A typical new entry phone has 4 GB RAM and 64 GB storage. About 28% of active mobile devices are still 2G | StatCounter, PTA via trade reports, retailer listing | 20 Nov 2026 |
| WhatsApp, Nov 2026 and earlier 2026 | Member labels, text stickers, Highlights notifications, mentions and replies filter (Android beta), event upgrades, parent-managed pre-teen accounts, lockdown-style protection (from Jan 2026), device-link scam warnings, multiple passkeys, missed-call messages, iOS multi-account, chat transfer iOS to Android | WhatsApp blog and trade reports (heise, BleepingComputer, TechCrunch, sammyfans, Geo) | 22 Nov 2026 |
| Signal 2026 | Group member labels (Mar 2026), pinned messages (Jan 2026), phishing warnings (May 2026), sticker replies (iOS 8.36, Nov 2026), face blur and account transfer | Signal blog feed, trade reports, release notes | 22 Nov 2026 |
| Telegram 2026 | Communities (14 Jul 2026), AI guardians for groups (11 Jun 2026), watch apps (11 Jun 2026), member tags and disable sharing (1 Mar 2026), welcome messages (25 Aug 2026), group ownership transfer (9 Feb 2026), AI Editor (31 Mar 2026), chat automation (7 May 2026). AI summaries run on an open-source network called Cocoon, not on the phone | Telegram blog | 22 Nov 2026 |
| Threema Nov 2026 | Report spam group chats and block the creator | Release notes aggregator | 22 Nov 2026 |
| Android 16 notifications | `Notification.ProgressStyle` creates progress-centric notifications for user-initiated journeys, with segments, points and promoted visibility, ranked high in the shade and shown on the lock screen | Android developer documentation | 22 Nov 2026 |
| Pakistan connectivity | PTA confirmed internet disruption from an international submarine cable fault on 18 Nov 2026. Earlier years saw WhatsApp disruption, social platform blocks and VPN registration rules (2024 reports; current status unverified). Some reports mention court cases on minors and social media (unverified detail) | ARY News (18 Nov 2026), Tom’s Guide, Dawn, TechRadar, Pakistan Observer | 22 Nov 2026 |

**Corrections to v3**

1. AI-01 listed Pashto, Sindhi and Punjabi for on-device translation. Google's on-device list does not include them. v4 offers Urdu, Hindi, Arabic, Persian, Bengali and Gujarati on device, and marks Pashto, Sindhi and Punjabi as "later or cloud on request".
2. v3 assumed system on-device AI would serve most users. It serves only listed flagship phones. v4 adds device tiers.
3. v3 specified Keystore plus SQLCipher but not vault file encryption, and the old Jetpack helper is deprecated. v4 specifies Rust streaming encryption.
4. v3 said Android 14 and above give app-level sharing everywhere. On Android 14 availability depends on the maker, and on Android 13 and below it does not exist. v4 adds in-app presenting so every phone gets app-scoped sharing.


**Corrections to v4**

1. v4 said Telegram was only testing forwarding and copy protection in private chats. Telegram's own blog lists a setting to disable sharing in private chats (1 Mar 2026). v5 treats it as shipped.
2. v4 said mockups were in the PDF and the Markdown "carries the same specs as text". The Markdown had no figures, so the two files differed. v5 builds both from one source with shared figures.
3. v4 left CAL-08 unassigned. v5 assigns it.
4. v4 said the PresentingEngine and AI layer came from "other prompts" but no such prompts existed. v5 adds Prompts D and E.

### 5.6 v6 research status (read this before relying on any rival claim)

v6 was a design, structure and feature pass. It did **not** repeat the rival-product check made on 20 and 22 November 2026. Rival features named in Section 1 are therefore *carried* from v5 and may have changed. Before launch copy or a comparison page is written, re-check WhatsApp, Signal, Telegram, Threema, Messenger and Android release notes, and the Pakistani regulatory position, and record the date in this section. New v6 claims that depend on outside facts are marked in their rows: Urdu quality of on-device speech and translation (AI-06, AI-34), availability of system AI on a given phone, FIDO2 over NFC on a given phone (PRV-24), and Apple platform rules for iOS and macOS (DSK-08, DSK-10, DSK-12). All of these are *unverified* until tested on real devices.
