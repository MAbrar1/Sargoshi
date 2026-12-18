## 0. Document guide and what changed

This is the single source of truth for Sargoshi. v6 is a full audit and rebuild of v5: it keeps everything that was right, fixes what the audit found (Section 2), adds 102 registry rows, 29 AI features and a complete new design language, and cuts the build into 148 small prompts so an AI coding agent can work on it without ever losing its place. Every feature has one stable ID and appears once.

**One source, two formats.** The Markdown sections in `docs/blueprint/sections/` and the PDFs are built from the same text by a script. Figures are SVG (and PNG) files; every screen is also described as text, so nothing exists only as a picture.

| # | What changed from v5 | Where |
|---|---|---|
| 1 | **Dawn design language**: new logo, 11 themes by 12 accents (all contrast-checked), Nastaliq and Naskh Urdu stack, 96 icons, five window classes | 6, Figures 1, 2, 14, 15, 24 |
| 2 | **102 new registry rows** in 17 modules, and a v6 upgrade written for all 350 existing rows: nothing was only renamed | 7 |
| 3 | **AI grows from 36 to 65 features**: assistant with approval cards, cross-chat answers with sources, drafting, tasks, meeting notes, image and voice tools, smart routing, bring-your-own model, prompt-injection guard, AI activity log | 10, Figure 16 |
| 4 | **Spaces, Today and the command palette**: one app for personal, work, family and school | 6.12, 7.23, Figure 17 |
| 5 | **Expression**: message effects, sticker packs, ink messages, status, profile cards, occasion themes | 7.24, Figure 18 |
| 6 | **Speed and reliability chapter**: budgets as acceptance, safe mode, crash-safe storage, kill-switches, staged rollouts, chaos and soak tests | 15.9, 15.10, PERFORMANCE.md, Figure 22 |
| 7 | **Platforms**: Linux, macOS and iOS on the shared Rust core (Apple rows need a Mac and an account) | 15.11, DSK rows |
| 8 | 5 new alerts, 62 new settings, 70 new screens, 13 new components, 7 new journeys, 12 new risks | 11, 13, 16, 4 |
| 9 | **Gap register G-01 to G-36** from a full audit of v5 | 2 |
| 10 | **Prompt pack**: 148 micro-prompts in `prompts/`, root handover files (STATUS, VERIFICATION, CODEMAP and more), and tools so an agent never re-reads the codebase | 18.8, Appendix C |
| 11 | Ledger grows from 883 to 1217 rows, with 46 engine milestones | Appendix C |

**Beta Core grows from 56 to 65 rows.** v5 added none. v6 marks 9 more rows as Beta Core because the audit found that a closed beta without them would feel slow or unsafe: the performance and reliability foundation (PRF-01 to PRF-08: budgets, off-main-thread work, instant start, windowed lists, crash-safe storage, the composer journal, crash-loop protection and error containment) and the developer handover pack (ADM-13). If time is short, these are the rows to protect; the ledger still lists every row.

**On "unbeatable".** No honest document can promise that no product will ever beat another, and WhatsApp, Signal and Telegram ship new features every few weeks. What v6 promises is a structure that stays ahead: a deep Vault, per-message rules, proven backups, an AI layer that is private by design, Urdu-first typography and input, a speed budget that is tested, and a design system that adds themes and features without breaking. Where a rival's feature is named in this document it was checked on the date shown; anything not re-checked in v6 is marked *carried*.

**Verification status.** Items marked *verified 22 Nov 2026* come from the v5 research (Section 5). v6 did not repeat that rival check and says so in Section 5.6. Anything marked *unverified* must be checked before you rely on it. Things only the owner can supply (cryptographer review, trademark search, native Urdu review, store accounts, credentials, a Mac for Apple builds) are listed in `BLOCKERS.md`.

**Markers.** ★ Beta Core. ✦ new in v4. ◆ new in v5. ❖ new in v6. **Phases** P00 to P23 (with P07A to C, P14A, P14B and P21B) are build order, not dates.
