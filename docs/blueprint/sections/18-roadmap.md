## 18. Roadmap, business and growth

### 18.1 Counts

The registry holds 452 entries (350 carried from v5 and 102 new in v6). 65 are marked ★ (Beta Core). 128 are in the MVP phase, 279 in v1, 45 in v2. There are also 65 AI features (Section 10), 28 alerts (Section 11), 276 settings (Section 13), 253 screens (Section 16), 45 components (Section 6.13), 23 journeys, 29 Vault leak vectors (Section 8.10), 46 engine milestones, 24 figures, 54 risks (Section 4) and 36 audited gaps (Section 2). The ledger, `ledger/status.csv`, has 1217 rows, one for each.

### 18.2 Scope tiers (the answer to "too much for one developer")

| Tier | What it is | Content | Who builds it |
| --- | --- | --- | --- |
| **Beta Core** | The smallest thing that proves the idea | The 56 ★ rows: sign-up, 1-on-1 and small group chat, offline queue, push, app lock, Vault (gallery, files, audio, camera, import, zero footprint, lock model), local backup and restore, recovery key, new-device approval, invites | You plus a part-time cryptographer and a backend engineer |
| **MVP (closed beta)** | Beta Core plus all MVP rows | Hush mode, alerts, groups to 100, calls 1-on-1, settings search, appearance studio | Small team |
| **Launch (v1)** | Public release after the audit | Everything marked v1: presenting, AI catalogue, Message Rules, Personas, cloud backup, desktop-ready protocol | Team |
| **Full (v2)** | Needs licences and a team | Bots, payments, business, desktop and web, key transparency, cross-platform restore | Team and partners |

### 18.3 Milestones

| Phase | Goal | Gate to leave |
| --- | --- | --- |
| M0 Validate | Clickable prototype of the Section 16 screens. Ten target-user interviews on the vault, rules and backup | At least 7 of 10 pick Sargoshi for one real use |
| M1 Core | Crypto core, gateway, 1-on-1 text, push (Engine specs B and C, first four milestones) | Two phones exchange encrypted messages with offline queueing. Test vectors pass |
| M2 Beta Core | All ★ rows. Vault leak harness green. Backup and restore drill green | 12 testers for 14 days. Push health measured on five brands. Zero leak-test failures |
| M3 Audit | Independent audit of the crypto core, vault format and backup format. Bug bounty. Publish protocol | Audit report public. Cannot be skipped or compressed |
| M4 Launch | v1 rows | Store reviews pass. Cost per active user known |
| M5 Version 2 | Desktop and web, bots, payments, business, key transparency | Team and licences in place |

### 18.4 Revenue and cost

**Revenue that keeps the privacy promise.** Free core with no ads in chats. Premium plan: larger files, more linked devices, more Secure Backup storage, themes, extra cloud-AI use. A proposed free backup tier mirrors what Signal does (all text plus recent media free, paid plan for more); the exact limits are a business decision to make after measuring storage cost. Business accounts and an API. Creator channels. Fees on mini-apps and payments once version 2 exists. On Google Play, subscriptions through Play billing carry a 15% fee from day one (secondary 2026 guides; confirm on Google's fee page).

**Cost model (measure, do not guess).** Monthly cost per active user = push + relay and SFU bandwidth + media storage + backup storage + support + amortised audit and bounty. Instrument each term in the beta, then set free-tier limits so that the free tier costs less than the expected conversion revenue.

### 18.5 Growth: how Sargoshi earns the switch

| Lever | Feature | Why it works |
| --- | --- | --- |
| Zero-friction move | WhatsApp and Telegram import (GRW-01, GRW-02), invite cards and deep links (GRW-03), switch kit (GRW-04) | People keep their history and bring their circle |
| A reason to open it daily | Vault, Message Rules, Urdu-first AI | Daily value beyond messaging |
| Works on any phone | Tiers, lite mode, 4 GB design target | Reaches the real market |
| Trust you can show | Audit, leak tests, restore drills, transparency report | Proof beats slogans |
| Beyond the phone | Tablet now, desktop and web next (DSK module) | Work and study use |
| Word of mouth | Share to Sargoshi from any app (GRW-05), invite links | Each user brings others |
| Parents and elders | Simple mode (SET-17) set up by a family member | Brings the people the family app hurts most |
| Scam shield | Pakistan scam packs (SAF-13), OTP guard (AI-35) | A concrete reason to install that rivals do not target |
| Outage story | Connection resilience (NET-09), Outage mode (NET-10), Nearby (NET-08) | Trust earned when other apps stall |
| Public pages | Username page (GRW-07), group move tracker (GRW-08) | Easy sharing without a contact upload |

**Leading indicators to track** (set targets after the beta): share of new users who import a chat, share who set up the Vault, share who complete a restore drill, 7-day and 28-day retention, invites sent per user, crash-free sessions, push delivery success per phone brand.

### 18.6 Design gates

Design is part of the milestone gates, not a final polish step.

| Gate | Check | Pass rule |
| --- | --- | --- |
| G1 (M0) | Clickable prototype of Figures 6 to 13 in English and Urdu | 7 of 10 target users complete the first-chat task unaided |
| G2 (M2) | Golden tests at 360, 412, 600, 840 and 1280 dp in LTR and RTL | Zero unexplained diffs |
| G3 (M2) | Contrast, target size and 200% text audit | All AA checks pass, zero targets under 48 dp |
| G4 (M2) | TalkBack walkthrough of sign-up, first chat, Vault | Task completable by a screen-reader user |
| G5 (M3) | Brand check: logo clearance search, icon in Play listing and launcher, themed icon | Search clear, icon legible at 48 px |
| G6 (M4) | Usability round on T1 and T2 phones | SUS score at or above 80 as a target, set final value after the first round |

### 18.7 Premium and pricing guardrails

Free is the full privacy and safety feature set, including the Vault and local backup. Premium is for things that cost real money to serve or are conveniences: more linked devices, more Secure Backup storage, larger files, classroom mode (CAL-22), theme packs, extra cloud-AI use. Safety features are never paywalled. Card use is low in the target market, so test local payment options (carrier billing, wallets, vouchers) and show prices in rupees; availability on Google Play in Pakistan was not checked (unverified). Set limits after measuring cost per active user (Section 18.4).



### 18.8 The build: phases and the prompt pack

The build is 28 phases (P00 to P23, with P07A to C, P14A, P14B and P21B) cut into 148 slices in `prompts/`. A slice owns a handful of ledger rows, fits in 9 KB and is finished in one sitting. Phases are in dependency order and engine first: a screen is built in the phase that builds its engine, so nothing is wired to a fake.

| Phases | Area | Slices |
| --- | --- | --- |
| P00 to P05 | Setup, design system, Rust crypto, gateway, client data and transport | 35 |
| P06 to P09 | Accounts, messaging, media, notifications | 42 |
| P10 to P13 | Vault, backup engine and UI | 16 |
| P14A to P16 | Groups, channels, calls, presenting | 16 |
| P17 to P21B | AI, settings, resilience, safety, v2 rows, Apple and Linux | 33 |
| P22 to P23 | Hardening, compliance, release candidate | 6 |

**Handover.** Any agent, on any machine, starts with `AGENTS.md`, then `STATUS.md`, then one slice file. `VERIFICATION.md` proves what ran, `CODEMAP.md` says where code lives, `DECISIONS.md` records choices, `BLOCKERS.md` lists what needs the owner. `node tools/gate.mjs` checks the whole pack in seconds.
