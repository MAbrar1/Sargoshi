# Prompt index

148 slices, in the order they must be built. Each file owns a small set of ledger rows (see `ids:` in its header). Dependencies are linear: finish a slice before starting the next.

Session prompts: `00-session/` (kickoff, resume, phase gate audit, final audit).

## 00-setup

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 1 | P00-S01 | Toolchain check | 1 | `00-setup/01-p00-s01.md` |
| 2 | P00-S02 | Repository skeleton and handover files | 3 | `00-setup/02-p00-s02.md` |

## 01-design-system

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 3 | P01-S01 | Flutter shell, token generation, perf gate | 2 | `01-design-system/01-p01-s01.md` |
| 4 | P01-S02 | Theme engine: 11 themes x 12 accents | 1 | `01-design-system/02-p01-s02.md` |
| 5 | P01-S03 | Fonts, icons and brand assets | 1 | `01-design-system/03-p01-s03.md` |
| 6 | P01-S04 | Adaptive layout and device tiers | 3 | `01-design-system/04-p01-s04.md` |
| 7 | P01-S05 | Localisation, bidi and Urdu typography | 3 | `01-design-system/05-p01-s05.md` |
| 8 | P01-S06 | Components 1: buttons, chips, fields, toggles | 11 | `01-design-system/06-p01-s06.md` |
| 9 | P01-S07 | Components 2: avatars, tiles, bubbles, composer, bars | 11 | `01-design-system/07-p01-s07.md` |
| 10 | P01-S08 | Components 3: sheets, feedback, indicators | 12 | `01-design-system/08-p01-s08.md` |
| 11 | P01-S09 | Debug gallery and golden harness | 1 | `01-design-system/09-p01-s09.md` |

## 02-core-crypto

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 12 | P02-S01 | Rust workspace and supply-chain rules | 1 | `02-core-crypto/01-p02-s01.md` |
| 13 | P02-S02 | Primitive wrappers and streaming AEAD | 1 | `02-core-crypto/02-p02-s02.md` |
| 14 | P02-S03 | Identity keys and prekeys | 1 | `02-core-crypto/03-p02-s03.md` |
| 15 | P02-S04 | Hybrid post-quantum handshake | 1 | `02-core-crypto/04-p02-s04.md` |
| 16 | P02-S05 | Double Ratchet | 1 | `02-core-crypto/05-p02-s05.md` |
| 17 | P02-S06 | Safety numbers, padding, recovery and key derivation | 1 | `02-core-crypto/06-p02-s06.md` |
| 18 | P02-S07 | FFI facade and Android build | 1 | `02-core-crypto/07-p02-s07.md` |
| 19 | P02-S08 | Protocol documents and fuzz targets | 1 | `02-core-crypto/08-p02-s08.md` |

## 03-gateway-core

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 20 | P03-S01 | Gateway stores and compose stack | 1 | `03-gateway-core/01-p03-s01.md` |
| 21 | P03-S02 | Codes, accounts and tokens | 1 | `03-gateway-core/02-p03-s02.md` |
| 22 | P03-S03 | Usernames, key bundles, registration lock | 1 | `03-gateway-core/03-p03-s03.md` |
| 23 | P03-S04 | Message relay and durable queues | 1 | `03-gateway-core/04-p03-s04.md` |
| 24 | P03-S05 | Hardening and limits | 1 | `03-gateway-core/05-p03-s05.md` |

## 04-gateway-media-push-devices

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 25 | P04-S01 | Encrypted media storage | 1 | `04-gateway-media-push-devices/01-p04-s01.md` |
| 26 | P04-S02 | Content-free push | 1 | `04-gateway-media-push-devices/02-p04-s02.md` |
| 27 | P04-S03 | Linking, approval, links, burners, wipe | 1 | `04-gateway-media-push-devices/03-p04-s03.md` |
| 28 | P04-S04 | Reports, appeals, deletion, backup blobs | 1 | `04-gateway-media-push-devices/04-p04-s04.md` |
| 29 | P04-S05 | Scheduled envelopes, check-in, update manifest | 1 | `04-gateway-media-push-devices/05-p04-s05.md` |

## 05-client-storage-transport

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 30 | P05-S01 | Encrypted database and integrity | 5 | `05-client-storage-transport/01-p05-s01.md` |
| 31 | P05-S02 | Isolates, threads and logging | 2 | `05-client-storage-transport/02-p05-s02.md` |
| 32 | P05-S03 | Transport and outbox | 1 | `05-client-storage-transport/03-p05-s03.md` |
| 33 | P05-S04 | Settings engine from CSV | 1 | `05-client-storage-transport/04-p05-s04.md` |
| 34 | P05-S05 | Instant start | 1 | `05-client-storage-transport/05-p05-s05.md` |
| 35 | P05-S06 | Composer journal and Safe mode | 6 | `05-client-storage-transport/06-p05-s06.md` |

## 06-onboarding-accounts

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 36 | P06-S01 | Sign-up and age gate | 7 | `06-onboarding-accounts/01-p06-s01.md` |
| 37 | P06-S02 | Username, profile, status and cards | 16 | `06-onboarding-accounts/02-p06-s02.md` |
| 38 | P06-S03 | App lock and registration lock | 7 | `06-onboarding-accounts/03-p06-s03.md` |
| 39 | P06-S04 | Recovery key, passkeys and security keys | 8 | `06-onboarding-accounts/04-p06-s04.md` |
| 40 | P06-S05 | Add friends, links and invites | 7 | `06-onboarding-accounts/05-p06-s05.md` |
| 41 | P06-S06 | Linked devices and approval | 12 | `06-onboarding-accounts/06-p06-s06.md` |
| 42 | P06-S07 | Remote wipe, accounts, nicknames | 7 | `06-onboarding-accounts/07-p06-s07.md` |
| 43 | P06-S08 | Account lifecycle | 20 | `06-onboarding-accounts/08-p06-s08.md` |

## 07-messaging

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 44 | P07A-S01 | Send path, edit, delete, undo, queue | 9 | `07-messaging/01-p07a-s01.md` |
| 45 | P07A-S02 | Fast lists, folders and swipes | 12 | `07-messaging/02-p07a-s02.md` |
| 46 | P07A-S03 | Drafts, receipts, typing and previews | 9 | `07-messaging/03-p07a-s03.md` |
| 47 | P07A-S04 | Search, forward, quote, rich text | 10 | `07-messaging/04-p07a-s04.md` |
| 48 | P07A-S05 | Scheduling, reminders, info, wallpapers | 7 | `07-messaging/05-p07a-s05.md` |
| 49 | P07A-S06 | Starred, saved, pins, labels, personas | 17 | `07-messaging/06-p07a-s06.md` |
| 50 | P07B-S01 | Message rules | 8 | `07-messaging/07-p07b-s01.md` |
| 51 | P07B-S02 | Whisper Send and quick tools | 8 | `07-messaging/08-p07b-s02.md` |
| 52 | P07B-S03 | Search depth and Urdu input | 6 | `07-messaging/09-p07b-s03.md` |
| 53 | P07B-S04 | Keep, history, threads, links | 10 | `07-messaging/10-p07b-s04.md` |
| 54 | P07B-S05 | Collections, repeats, expression | 15 | `07-messaging/11-p07b-s05.md` |
| 55 | P07B-S06 | Chat management | 15 | `07-messaging/12-p07b-s06.md` |
| 56 | P07B-S07 | Spaces and audience lists | 10 | `07-messaging/13-p07b-s07.md` |
| 57 | P07B-S08 | Today, tasks and calendar | 10 | `07-messaging/14-p07b-s08.md` |
| 58 | P07B-S09 | Command palette, snippets, broadcast | 10 | `07-messaging/15-p07b-s09.md` |
| 59 | P07C-S01 | Timers, visibility and overrides | 12 | `07-messaging/16-p07c-s01.md` |
| 60 | P07C-S02 | Capture, clipboard, blur | 12 | `07-messaging/17-p07c-s02.md` |
| 61 | P07C-S03 | Links, photos, discovery, metadata, hardware key | 13 | `07-messaging/18-p07c-s03.md` |
| 62 | P07C-S04 | Requests, spam and reports | 8 | `07-messaging/19-p07c-s04.md` |
| 63 | P07C-S05 | Child safety and appeals | 8 | `07-messaging/20-p07c-s05.md` |

## 08-media

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 64 | P08-S01 | Capture and send pipeline | 16 | `08-media/01-p08-s01.md` |
| 65 | P08-S02 | Large files and downloads | 6 | `08-media/02-p08-s02.md` |
| 66 | P08-S03 | Voice notes and video notes | 7 | `08-media/03-p08-s03.md` |
| 67 | P08-S04 | View-once and sandboxed viewing | 4 | `08-media/04-p08-s04.md` |
| 68 | P08-S05 | Galleries, albums, multi-select, contact hub | 7 | `08-media/05-p08-s05.md` |
| 69 | P08-S06 | Editor, trimming and scanner | 8 | `08-media/06-p08-s06.md` |
| 70 | P08-S07 | GIFs, stickers and packs | 9 | `08-media/07-p08-s07.md` |
| 71 | P08-S08 | Effects, ink, cards | 12 | `08-media/08-p08-s08.md` |
| 72 | P08-S09 | Location, motion, memories, audio | 10 | `08-media/09-p08-s09.md` |

## 09-notifications

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 73 | P09-S01 | Notification pipeline and channels | 6 | `09-notifications/01-p09-s01.md` |
| 74 | P09-S02 | Per-chat, privacy levels, actions, dismiss sync | 8 | `09-notifications/02-p09-s02.md` |
| 75 | P09-S03 | Hush, priority, focus, digests | 15 | `09-notifications/03-p09-s03.md` |
| 76 | P09-S04 | Alerts, health, centre, progress | 9 | `09-notifications/04-p09-s04.md` |
| 77 | P09-S05 | Prayer, driving, Ramadan, Hijri, Qibla, birthdays | 21 | `09-notifications/05-p09-s05.md` |

## 10-vault

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 78 | P10-S01 | Vault format, keys, lock model | 10 | `10-vault/01-p10-s01.md` |
| 79 | P10-S02 | Viewers and gallery | 10 | `10-vault/02-p10-s02.md` |
| 80 | P10-S03 | Camera, import, export, chats, trash | 13 | `10-vault/03-p10-s03.md` |
| 81 | P10-S04 | Leak harness | 31 | `10-vault/04-p10-s04.md` |

## 11-vault-extras

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 82 | P11-S01 | Notes, contacts, ID wallet | 6 | `11-vault-extras/01-p11-s01.md` |
| 83 | P11-S02 | Decoy, duress, disguise, intruder log | 11 | `11-vault-extras/02-p11-s02.md` |
| 84 | P11-S03 | Send from Vault, storage, checkup, footprint | 12 | `11-vault-extras/03-p11-s03.md` |

## 12-backup-engine

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 85 | P12-S01 | Chunker, manifests, encryption, dedupe | 1 | `12-backup-engine/01-p12-s01.md` |
| 86 | P12-S02 | Retention, GC, destinations | 1 | `12-backup-engine/02-p12-s02.md` |
| 87 | P12-S03 | Scheduling, verification, drills | 1 | `12-backup-engine/03-p12-s03.md` |
| 88 | P12-S04 | Restore planner and journal | 1 | `12-backup-engine/04-p12-s04.md` |

## 13-backup-ui

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 89 | P13-S01 | Local backup and recovery key UI | 9 | `13-backup-ui/01-p13-s01.md` |
| 90 | P13-S02 | Cloud, schedules, scope, versions | 11 | `13-backup-ui/02-p13-s02.md` |
| 91 | P13-S03 | Health, drills, Vault backup, forecast, offload | 13 | `13-backup-ui/03-p13-s03.md` |
| 92 | P13-S04 | Restore wizard, transfer, history sync | 6 | `13-backup-ui/04-p13-s04.md` |
| 93 | P13-S05 | Export and import | 11 | `13-backup-ui/05-p13-s05.md` |

## 14-groups-channels

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 94 | P14A-S01 | Group core and roles | 10 | `14-groups-channels/01-p14a-s01.md` |
| 95 | P14A-S02 | Large groups and history | 5 | `14-groups-channels/02-p14a-s02.md` |
| 96 | P14A-S03 | Joining, moderation, admin tools | 11 | `14-groups-channels/03-p14a-s03.md` |
| 97 | P14A-S04 | Polls, events, lists, expenses | 9 | `14-groups-channels/04-p14a-s04.md` |
| 98 | P14B-S01 | Channels | 9 | `14-groups-channels/05-p14b-s01.md` |
| 99 | P14B-S02 | Communities, moderation, directory | 16 | `14-groups-channels/06-p14b-s02.md` |
| 100 | P14B-S03 | Moments | 11 | `14-groups-channels/07-p14b-s03.md` |

## 15-calls

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 101 | P15-S01 | Call engine | 1 | `15-calls/01-p15-s01.md` |
| 102 | P15-S02 | 1-on-1 calls | 12 | `15-calls/02-p15-s02.md` |
| 103 | P15-S03 | Audio and network quality | 10 | `15-calls/03-p15-s03.md` |
| 104 | P15-S04 | Group calls and layouts | 15 | `15-calls/04-p15-s04.md` |
| 105 | P15-S05 | Links, lobby, verification, scheduling, breakouts | 9 | `15-calls/05-p15-s05.md` |
| 106 | P15-S06 | Messages, screening, recording, PTT, favourites | 17 | `15-calls/06-p15-s06.md` |

## 16-presenting

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 107 | P16-S01 | Sources and privacy shield | 13 | `16-presenting/01-p16-s01.md` |
| 108 | P16-S02 | In-app presenting | 6 | `16-presenting/02-p16-s02.md` |
| 109 | P16-S03 | Whiteboard, audience, recording | 11 | `16-presenting/03-p16-s03.md` |

## 17-ai

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 110 | P17-S01 | AI runtime: tiers, model manager, routing | 3 | `17-ai/01-p17-s01.md` |
| 111 | P17-S02 | Local index and Ask everything | 6 | `17-ai/02-p17-s02.md` |
| 112 | P17-S03 | Evaluation, safety and consent layer | 5 | `17-ai/03-p17-s03.md` |
| 113 | P17-S04 | Translation and language | 6 | `17-ai/04-p17-s04.md` |
| 114 | P17-S05 | Writing help | 9 | `17-ai/05-p17-s05.md` |
| 115 | P17-S06 | Speech and voice | 10 | `17-ai/06-p17-s06.md` |
| 116 | P17-S07 | Summaries and action | 8 | `17-ai/07-p17-s07.md` |
| 117 | P17-S08 | Safety AI | 9 | `17-ai/08-p17-s08.md` |
| 118 | P17-S09 | Vision and media AI | 15 | `17-ai/09-p17-s09.md` |
| 119 | P17-S10 | Assistant and knowledge tools | 54 | `17-ai/10-p17-s10.md` |

## 18-settings

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 120 | P18-S01 | Settings home, search, presets, overrides | 15 | `18-settings/01-p18-s01.md` |
| 121 | P18-S02 | Appearance studio and theme builder | 27 | `18-settings/02-p18-s02.md` |
| 122 | P18-S03 | Gestures, navigation, language, sound, performance | 18 | `18-settings/03-p18-s03.md` |
| 123 | P18-S04 | Accessibility and Simple mode | 20 | `18-settings/04-p18-s04.md` |
| 124 | P18-S05 | Widgets, shortcuts, wellbeing, tours, experiments, rules | 14 | `18-settings/05-p18-s05.md` |
| 125 | P18-S06 | Security centre and privacy checkup | 23 | `18-settings/06-p18-s06.md` |

## 19-resilience

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 126 | P19-S01 | Resilient transport | 13 | `19-resilience/01-p19-s01.md` |
| 127 | P19-S02 | Data, battery and storage | 15 | `19-resilience/02-p19-s02.md` |
| 128 | P19-S03 | Flags, kill-switches, rollouts, updates | 13 | `19-resilience/03-p19-s03.md` |
| 129 | P19-S04 | Operations and transparency | 13 | `19-resilience/04-p19-s04.md` |
| 130 | P19-S05 | Growth tools | 9 | `19-resilience/05-p19-s05.md` |

## 20-safety

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 131 | P20-S01 | Sealed sender, franking, restrict | 4 | `20-safety/01-p20-s01.md` |
| 132 | P20-S02 | Warnings and scanning | 5 | `20-safety/02-p20-s02.md` |
| 133 | P20-S03 | Check-in, SOS, trusted circle | 6 | `20-safety/03-p20-s03.md` |
| 134 | P20-S04 | Help, image abuse and Safety Academy | 8 | `20-safety/04-p20-s04.md` |

## 21-expansion

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 135 | P21-S01 | Legacy, family, link viewer, nearby, documents | 6 | `21-expansion/01-p21-s01.md` |
| 136 | P21-S02 | Vault sync, secrets, backup cross-platform, push fallback, nearby net | 8 | `21-expansion/02-p21-s02.md` |
| 137 | P21-S03 | Calls and presenting v2 | 6 | `21-expansion/03-p21-s03.md` |
| 138 | P21-S04 | Desktop and companions | 5 | `21-expansion/04-p21-s04.md` |
| 139 | P21-S05 | Bots, payments, business | 10 | `21-expansion/05-p21-s05.md` |
| 140 | P21-S06 | More languages | 3 | `21-expansion/06-p21-s06.md` |
| 141 | P21B-S01 | Apple clients | 3 | `21-expansion/07-p21b-s01.md` |
| 142 | P21B-S02 | Linux desktop | 3 | `21-expansion/08-p21b-s02.md` |

## 22-hardening

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 143 | P22-S01 | Watchdogs, size, replay tests, perf certification | 5 | `22-hardening/01-p22-s01.md` |
| 144 | P22-S02 | Chaos and soak | 2 | `22-hardening/02-p22-s02.md` |
| 145 | P22-S03 | Adaptive, desktop input, accessibility | 7 | `22-hardening/03-p22-s03.md` |
| 146 | P22-S04 | Compliance and supply chain | 3 | `22-hardening/04-p22-s04.md` |

## 23-release

| # | Slice | Title | Rows | File |
|---|---|---|---|---|
| 147 | P23-S01 | Final audit | 1 | `23-release/01-p23-s01.md` |
| 148 | P23-S02 | Release candidate and handover | 1 | `23-release/02-p23-s02.md` |
