## Appendix A. Glossary

| Term | Meaning |
| --- | --- |
| Adaptive icon | Android launcher icon made of a background and a foreground layer that the phone maker masks into a shape |
| AMOLED theme | A pure black theme that saves battery on OLED screens |
| Beta Core (★) | The smallest set of rows that must work for the closed beta |
| Decoy Vault | A second, believable Vault opened by a different PIN |
| Duress PIN | A PIN that opens the decoy and can quietly lock or wipe the real Vault |
| E2EE | End-to-end encryption: only the people in a chat can read it |
| Focus profile | A named bundle of quiet hours, allowed contacts and visible chats |
| Hush mode | Quiet time with a fixed list of exceptions (security alerts always come through) |
| Lockdown mode | A strict privacy preset for high-risk moments (PRV-17) |
| MLS | Messaging Layer Security: the group encryption standard |
| Nearby messaging | Phone-to-phone messaging over Bluetooth and Wi-Fi Direct when the network is down |
| Progress-centric notification | An Android 16 notification style for a task with a start and an end |
| Readiness score | A 0 to 100 number that says whether a backup could really be restored |
| Restrict | A quiet block: someone's messages go to Requests and they are not told |
| SFU | A relay that forwards call streams to many people without decoding them |
| T1, T2, T3 | Device tiers: low, typical and recent phones |
| Token | A named design value (colour, size, duration) used by both design and code |
| Vault | The separate locked space for private media, files, notes, chats and IDs |
| Whisper | A message that disappears after reading |
| Window size class | Compact, medium or expanded, from the width of the window in dp |
| Space | A named context (Personal, Work, Family, School, custom) with its own folders, notification profile, lock and accent |
| Slice | One prompt in `prompts/`: a small set of ledger rows built, tested and claimed in one sitting |
| Ledger | `ledger/status.csv`: one row per feature, setting, screen, alert, AI feature, component, leak vector, journey and engine milestone |
| Approval card | The card an AI action must pass before anything is sent, changed or deleted |
| Dawn | The Sargoshi gradient from Ember through Rose to Orchid, and the v6 design language built on it |
| Tier (T1, T2, T3) | Device classes that decide which features and effects run and how heavy they are |

## Appendix B. Figure list

| # | Figure | File |
|---|---|---|
| 1 | Logo system | `screens/fig-01-logo-system.png` |
| 2 | Design system at a glance | `screens/fig-02-design-system.png` |
| 3 | Layout by window size class | `screens/fig-03-layout-classes.png` |
| 4 | Chat screen anatomy | `screens/fig-04-chat-anatomy.png` |
| 5 | Navigation map | `screens/fig-05-navigation-map.png` |
| 6 | Chat list and chat | `screens/fig-06-chat-list-and-chat.png` |
| 7 | The Vault | `screens/fig-07-vault.png` |
| 8 | Presenting, calls and backup | `screens/fig-08-present-backup.png` |
| 9 | Settings, alerts and AI | `screens/fig-09-settings-alerts-ai.png` |
| 10 | First run | `screens/fig-10-onboarding.png` |
| 11 | Tablet and desktop | `screens/fig-11-tablet.png` |
| 12 | Lockdown, Focus, Data usage and Simple mode | `screens/fig-12-new-screens.png` |
| 13 | Right to left (Urdu) | `screens/fig-13-rtl.png` |
| 14 | Eleven themes | `screens/fig-14-themes.png` |
| 15 | Accents and typography | `screens/fig-15-accents-typography.png` |
| 16 | AI assistant with approval cards | `screens/fig-16-ai-assistant.png` |
| 17 | Spaces, Today, command palette and Communities | `screens/fig-17-spaces-today-palette.png` |
| 18 | Expression: effects, stickers, ink, status and profile cards | `screens/fig-18-expression.png` |
| 19 | Calls and presenting in v6 | `screens/fig-19-calls-v6.png` |
| 20 | Desktop three-pane layout | `screens/fig-20-desktop.png` |
| 21 | Architecture and data flow | `screens/fig-21-architecture.png` |
| 22 | Performance budgets | `screens/fig-22-performance.png` |
| 23 | Build phases and prompt pack | `screens/fig-23-roadmap.png` |
| 24 | Icon sheet | `screens/fig-24-icons.png` |

SVG sources are in `docs/blueprint/figures/` and PNG exports in `docs/blueprint/screens/`. 24 figures, none repeated.

## Appendix C. Data files and the ledger

The tables in this document are generated from these files in `docs/spec-data/`, so text and ledger cannot disagree. `node tools/ledger.mjs init` builds `ledger/status.csv` from them: 1217 rows.

| File | Rows | Holds |
|---|---|---|
| registry.csv | 452 | features with v6 upgrade text and ledger phase |
| ai-features.csv | 65 | AI features |
| alerts.csv | 28 | alerts |
| settings.csv | 276 | settings |
| screens.csv | 253 | screens with routes and phases |
| components.csv | 45 | components |
| journeys.csv | 50 | journey steps in 23 journeys |
| leak-matrix.csv | 29 | Vault leak vectors |
| engine.csv | 46 | engine milestones |
| risks.csv | 54 | risks |
| themes.csv, accents.csv, colors.csv, contrast-report.csv | 11, 12, 15, 367 | design tokens and the contrast report |
| icons.csv | 96 | icons verified against Phosphor |
| routes.csv, copy-en.csv, test-matrix.csv, design-gates.csv, ux-studies.csv, beta-checklist.csv |  | navigation, copy, tests, gates, studies, closed-beta checklist |
