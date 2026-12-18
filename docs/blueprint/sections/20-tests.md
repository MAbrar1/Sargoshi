## 20. Test plan, launch checklist, open questions and sources

### 20.1 Test matrix

| Axis | Cover |
| --- | --- |
| Device tiers | T1: a 3 GB phone on Android 11. T2: a 4 GB phone with 64 GB storage on Android 13 (the typical entry phone). T3: a recent Pixel or Galaxy S on Android 15 or 16. Plus one foldable and one tablet |
| Phone makers | Xiaomi or Redmi, Oppo or Realme, Vivo, Samsung, Infinix or Tecno, Pixel |
| Android versions | 11, 12, 13, 14, 15, 16 (these cover the share seen in Pakistan). Spot-check 9 and 10 for the import and delete rules |
| Networks | 2G-class, flaky 3G, 4G, Wi-Fi with captive portal, airplane-mode toggling, Wi-Fi to mobile handover mid-call |
| Languages | English, Urdu (RTL), mixed Urdu and English messages, Roman Urdu |
| Suites | Crypto (known-answer, property, fuzz), Vault leak harness, backup and restore drills, push delivery per brand, presenting per Android version, accessibility (TalkBack, 200% text, contrast), performance budgets (Section 15.3), battery, golden screenshots at five widths in LTR and RTL |
| Outage and censorship | Block WebSocket, then block 443 to the gateway, then drop the network: confirm fallbacks, Outage mode messages and recovery. Test proxy-link signing and the fingerprint prompt |
| Lockdown and wipe | Apply and undo Lockdown. Remote-wipe a second device online, offline and after a reconnect. Confirm nothing remains and ALR-20 shows |
| Design | Goldens at five widths in LTR and RTL, component gallery diff, 200% text, reduce-motion, contrast and target audit, logo legibility at 16, 24 and 48 dp and in themed icons |
| Scam and OTP | Pakistan scam pack hit rate on a self-written test set, false-positive review on normal chats, OTP guard on real code formats |
| Groups at scale | Community with 4 groups and 500 members: captcha, auto-moderation on offline admins, ownership succession, ban list |
| Companion surfaces | Watch and car emulator: no Vault text, notification privacy level respected |
| Battery | Budgets in Section 15.3 on a T2 phone, including idle with push, calls and presenting |

### 20.2 Closed-beta checklist (all ★ rows)

| Area | Check |
| --- | --- |
| Crypto | Handshake and ratchet known-answer and property tests pass. Protocol document written. Cryptographer has reviewed Section 14 and PROTOCOL.md |
| Messaging | Two phones exchange messages with airplane mode toggled mid-conversation. No loss, no duplicates |
| Push | Notification health check passes on all six brands. Generic fallback verified |
| Alerts | ALR-01, 02, 04 and 06 triggered on a real device and tested in Urdu RTL |
| Vault | **All eight leak tests green with zero failures.** Decoy and duress work. Import with remove-original tested on Android 11 to 16 |
| Backup | Backup then restore on a clean phone equals the original. Interrupted restore resumes. A restore drill catches a corrupted chunk. Recovery kit quiz works |
| Safety | Report, block, requests inbox, CSAE page live, named contact, appeal route tested |
| Privacy | Photo location data stripped. Secure windows work. Vault chats never in notification text |
| Presenting | Source sheet shows the right reasons on Android 13, 14 and 15. Notification text hidden while sharing. Stop and restart work |
| Accessibility | TalkBack walk-through of sign-up, first chat and Vault. 200% text with no clipping |
| Store | Play closed test with 12 testers for 14 days. Data Safety form, privacy policy, child-safety self-certification, foreground-service declaration |
| Cost | Cost per active user measured for push, storage and relay |
| Brand | Logo clearance search done, icon checked in the launcher, themed icon, notification icon and Play listing |
| Design gates | Gates G1 to G6 (Section 18.6) recorded with evidence |
| Resilience | Counsel opinion on NET-08 and NET-09, outage test results, signed-manifest test for ADM-08 |
| Safety | SAF-15 numbers verified on the release day. Scam pack reviewed by a native reviewer |

### 20.3 Open questions for you

- Is Pakistan the launch market or global from day one? It changes compliance work and language priorities.
- How much of the current Flutter build is backed by a real server and real encryption, and how much is interface only?
- What are your team and budget? A solo build and a funded team need very different scopes (Section 18.2).
- Who is the cryptographer, and will you accept Path C in Section 14.3?
- Is Rust acceptable for the backend?
- What free backup allowance can you afford after measuring storage cost?
- Do you want disguised app icons (VLT-17) given the store-policy risk?

- Do you approve the logo direction (a speech bubble that whispers) or do you want two more directions explored before the trademark search?
- Which phones are your first-round usability testers: Urdu-first users, parents and elders, and students on low-end phones?
- Do you want Communities and Simple mode in the first public release, or after the Vault and backup are proven?
- Will you ship direct APK downloads next to Google Play, and who owns the offline signing key?
- Who is the native Urdu reviewer for all copy, the Roman Urdu converter and the scam packs?
- Do you want the Lockdown preset visible to everyone or only after a prompt in Security centre?

### 20.4 Not verified here

App-store availability and trademark status of the name; Apple's third-party access to on-device models; the status of the 2024 PTA draft after 14 Nov 2026; OpenMLS's licence; exact crate versions and audit status named in the prompts; per-Android-version screen-share behaviour on each phone maker; whether the in-development "switch app while sharing" feature has shipped; Urdu quality of system speech recognition and of any bundled open speech model; Urdu text recognition engine quality; LiveKit end-to-end encryption support in Flutter; iOS notification extension memory limits; Google Drive OAuth verification needs for the app-data scope; Play policy on broad media permission, disguised icons and the 2027 target level; whether Android's Private Space stops Sargoshi notifications when locked; whether Photo Picker URIs can be deleted through the delete request; muxer behaviour for streaming video into the encryptor; legal rules for intruder photos and call recording in each market. Whether Google Play supports paid apps, billing and carrier billing for developers and users in Pakistan; exact Android screenshot-detection behaviour on each phone maker; Android Auto messaging policy for third-party apps; Wear OS approval rules; Urdu quality of voice-note translation; the current PTA position on VPNs, OTT apps and minors after 18 Nov 2026; trademark status of the Sargoshi name and mark; hard numbers for rival features not documented in public pages.

### 20.5 Sources

Research for v5 (22 Nov 2026):

- Telegram blog index and posts: https://telegram.org/blog, https://telegram.org/blog/new-design-ai-summaries/fa?setln=en, https://www.telegram.org/blog/crafting-android-design-and-more?ln=r, https://telegram.org/blog/ai-bot-revolution-11-new-features/ko?setln=en
- Android 16 progress-centric notifications: https://developer.android.com/about/versions/16/features/progress-centric-notifications
- WhatsApp member labels and text stickers (heise): https://heise.de/-11134315
- WhatsApp group chat update (AOL): https://www.aol.com/articles/whatsapp-finally-releases-group-chats-150622109.html
- WhatsApp AI features and iOS multi-account (BleepingComputer): https://www.bleepingcomputer.com/news/software/whatsapp-rolls-out-more-ai-features-ios-multi-account-support/amp/
- WhatsApp feature roundup, missed-call messages: https://blog.whatsapp.com/new-feature-roundup-missed-call-messages-new-status-stickers-and-more?lang=en
- WhatsApp separate AI chats (Nov 2026): https://www.sammyfans.com/2026/11/04/whatsapp-users-can-now-create-separate-chats-with-meta-ai/
- WhatsApp multi-account on iPhone (Geo): https://www.geo.tv/latest/668430-how-to-setup-whatsapp-multi-account-feature-on-iphone-in-new-update
- Signal group features (The Star, Apr 2026): https://www.thestar.com.my/tech/tech-news/2026/04/18/signal-has-two-nifty-new-group-chat-features-one-not-yet-on-whatsapp
- Signal blog feed: https://signal.org/feed.xml
- Consumer messaging release notes: https://releasebot.io/updates/categories/consumer-messaging
- PTA on internet disruption (ARY, 18 Nov 2026): https://arynews.tv/internet-services-may-face-disruption-across-pakistan-pta
- Earlier Pakistan platform disruption reports: https://www.dawn.com/news/1876081, https://www.techradar.com/pro/vpn/whatsapp-becomes-the-latest-social-media-app-blocked-in-pakistan
- Pakistan social media and minors (Pakistan Observer, date unchecked): https://pakobserver.net/?p=769416

Carried from v4 (20 Nov 2026) and v2 and v3 (14 Nov 2026): the lists below are unchanged.

Research for v4 (20 Nov 2026):

- Android media projection guide: https://developer.android.com/media/grow/media-projection
- Android large-screen media projection: https://developer.android.com/guide/topics/large-screens/media-projection
- Screen sharing across Android 14 to 17 (secondary): https://forasoft.com/blog/article/screen-sharing-android-1644
- Single-app sharing rollout (secondary): https://androidauthority.com/android-partial-screenshare-task-switcher-3488494
- ML Kit GenAI APIs overview and device support: https://developers.google.com/ml-kit/genai
- ML Kit translation languages: https://developers.google.com/ml-kit/language/translation/translation-language-support
- Jetpack Security crypto deprecation note (Android Developers Blog content): https://medium.com/p/e4cb0b2d2a9 and https://android-developers.googleblog.com/2020/02/data-encryption-on-android-with-jetpack.html
- Android Auto Backup: https://developer.android.com/identity/data/autobackup
- Android backup best practices: https://developer.android.com/privacy-and-security/risks/backup-best-practices
- OWASP MASTG backup exclusion test: https://mas.owasp.org/MASTG/tests-beta/android/MASVS-STORAGE/MASTG-TEST-0216
- WhatsApp 2026 features: https://www.analyticsinsight.net/apps/whatsapp-features-to-know-in-2026-privacy-ai-messaging-tools, https://ppc.land/whatsapp-drops-phone-number-requirement-for-new-contacts-with-username-feature/, https://blog.omnichat.ai/whatsapp-features/
- Signal Secure Backups and updates: https://techcrunch.com/2025/09/08/signal-introduces-free-and-paid-backup-plans-for-your-chats, https://mjtsai.com/blog/2025/11/28/secure-signal-backups/, https://cyberinsider.com/signal-brings-encrypted-local-backups-to-iphone-and-desktop/
- Signal blog index listing Automatic Key Verification (mirror): https://drss.io/reader/npub16k0uj4qapfzqjjx2mq0sce8wpl7smhnmhelv859pawf57quyu5qq23xda3
- Telegram beta features (trade listing): https://abit.ee/en/soft/messengers?start=80
- Pakistan Android versions and OS share: https://gs.statcounter.com/android-version-market-share/mobile/pakistan/2025 and https://gs.statcounter.com/os-market-share/mobile-/pakistan
- Pakistan handset market and 2G share: https://meatechwatch.com/2026/07/17/pakistans-mobile-phone-imports-surge-26-5-to-1-89-billion-in-fy2025-26-as-telecom-demand-rebounds/
- Entry phone example (4 GB, 64 GB): https://propakistani.pk/price/tecno-spark-go-3/

Carried from v2 and v3 (checked 14 Nov 2026):

- Google Play target API requirements: https://support.google.com/googleplay/android-developer/answer/11926878
- Google Play Child Safety Standards: https://support.google.com/googleplay/android-developer/answer/14747720
- Apple, complying with encryption export regulations: https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations
- Apple, iMessage PQ3: https://security.apple.com/blog/imessage-pq3/
- Signal, post-quantum ratchets (SPQR): https://signal.org/blog/spqr/
- RFC 10024, hybrid ML-KEM key agreement for TLS 1.3: https://www.rfc-editor.org/rfc/rfc10024
- Android AICore help: https://support.google.com/android/answer/17065362
- libsignal on GitHub: https://github.com/signalapp/libsignal
- mls-rs on GitHub: https://github.com/awslabs/mls-rs
- openmls Dart package: https://pub.dev/packages/openmls/versions/3.0.0
- Digital Rights Monitor, PTA OTT proposal: https://digitalrightsmonitor.pk/pakistan-telecom-regulator-proposes-mandatory-registration-for-ott-platforms/
- Geo, PTA registration proposal: https://geo.tv/latest/552396
- Pakistan data-law status review (Sept 2026): https://www.offlist.me/what-is-pakistan-data-protection
- Tribune, Pakistan data protection law (Aug 2026): https://tribune.com.pk/story/2625470/pakistan-can-no-longer-wait-for-personal-data-protection-law
- Store fees guide: https://magora-systems.com/apple-developer-fee/

### 20.6 UX research plan and design QA

Targets below are proposals to set before the first round. Replace them with final values after round one. Nothing here is a result.

| Study | Who | Tasks | Proposed pass rule |
| --- | --- | --- | --- |
| First chat | 8 new users per round: 3 Urdu-first, 2 parents or elders, 3 students on T1 or T2 phones | Install, sign up, add a friend by QR, send a message and a voice note | 90% finish unaided in under 3 minutes |
| Secure setup | Same | Set app lock, save the recovery key, pass the quiz | 85% pass the quiz on the first try |
| Vault | 8 users | Create a Vault, import a photo with remove-original, lock, find it again, use the decoy | 80% complete without help, 0 leaks in the harness |
| Backup drill | 6 users | Read the readiness score, run a test restore, explain the result | 80% can say whether they could recover |
| Rules | 8 users | Send a message with Whisper and no-forward, explain what the badge means | 85% explain it correctly |
| Presenting | 6 users | Share a file, then a screen, then stop, and explain what viewers could see | 90% stop safely, 80% explain visibility |
| Lockdown | 6 users | Turn Lockdown on, read the list, turn it off | 90% can say what changed |
| Simple mode | 6 older users | Send a message and make a call | 80% finish unaided |
| Urdu and RTL | 6 Urdu-first users | Read, write and search mixed Urdu and English | No reported layout errors, search finds both letter forms |
| Accessibility | 4 users with TalkBack, large text or switch access | Sign-up, first chat, Vault | All tasks completable |

**Measures.** Task success, time on task, errors, a satisfaction score at the end (SUS as a target of 80 or more, to be confirmed), and short free comments. **Content-free product metrics** (only for people who opt in, ADM-03): task funnel step counts, crash-free sessions, cold start time, call setup time, backup success. Never message text, names, contacts or Vault data.

**Design QA checklist (every release).** Contrast AA on all text and icons. Targets at least 48 dp. Goldens clean at five widths in LTR and RTL. 200% text with no clipping. Reduce-motion respected. TalkBack labels and focus order reviewed. Dark, AMOLED, light and high-contrast checked. Logo and icon checked in the launcher, notification shade and themed mode. No hex literal outside the tokens file. Copy reviewed by a native Urdu reader.

### 20.7 Test additions in v6

| Suite | What it proves | When it runs |
| --- | --- | --- |
| AI evaluation sets | Each AI feature meets its threshold on fixed English, Urdu and Roman Urdu sets; injection attack cases never trigger a tool | CI on every change to AI code; on T1, T2 and T3 devices before release |
| Performance benchmarks | Every budget in PERFORMANCE.md on the T1 reference phone | Nightly and before release |
| Chaos and soak | Kill during write, flapping network, full storage, clock skew, low battery, 24-hour run (PRF-13) | Weekly and before release |
| Replay and property tests | Ordering, idempotency and sync under thousands of random interleavings (PRF-18) | CI |
| Theme and contrast | All 11 themes by 12 accents pass the contrast script; goldens at five widths in LTR and RTL | CI |
| Desktop input | Keyboard-only walkthrough, shortcuts table equals menu table (DSK-04) | Before each desktop release |
| Low-end device matrix | Cold start, scroll and memory on T1 with throttled CPU | Nightly |
| Safe mode and recovery | Crash-loop breaker, integrity repair, composer restore (PRF-05 to PRF-07) | CI and release |
| Handover | A fresh clone passes `node tools/gate.mjs` and the agent can name the next slice from STATUS.md alone | Every release |
