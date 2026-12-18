# DECISIONS

Locked by the owner brief or resolved from Blueprint section 20.3 (the owner asked the builder to pick the best option). Add new decisions at the bottom as `D-nn`. Never silently reverse one: supersede it with a new entry that says why.

| ID | Decision | Reason |
|---|---|---|
| D-01 | No fake, mock, stub or sample implementations in production code; engine-first phase order. The v5 Prompt A that allowed fake engines is removed in v6. | Owner requirement: everything must really work. |
| D-02 | Stack: Flutter/Dart (Riverpod, go_router, Drift + SQLCipher), Kotlin native modules, Rust core (Path C of 14.3) and Rust gateway (axum, Postgres, Redis Streams, S3-compatible store, LiveKit). | Blueprint 14 and 15. Rust is acceptable for the backend. |
| D-03 | Crypto is Path C: vetted primitive crates plus OpenMLS. No custom primitives. A qualified cryptographer must review docs/architecture/PROTOCOL.md before any public launch (risk R-01). | Blueprint 14.3. |
| D-04 | Launch scope: global from day one with Pakistan and Urdu as first-priority market; English and Urdu (RTL) at launch. | Blueprint 20.3 question 1; lowest rework. |
| D-05 | Distribution: Google Play first; direct signed APK as a second channel with an offline release key owned by the owner. | Blueprint 20.3. |
| D-06 | Communities and Simple mode are built in their blueprint phases; release gating is a release-flag decision at P23, not a reason to skip building. | Never skip any feature. |
| D-07 | Disguised app icon (VLT-17) is built, behind an explicit in-app warning about store-policy and recovery risk. | Blueprint 12 / 20.3; honest disclosure. |
| D-08 | Lockdown preset is visible in Security centre for everyone, with a confirmation prompt before activation. | Blueprint 14.9; discoverability for at-risk users. |
| D-09 | Logo direction in Blueprint is approved for the build; trademark search is an owner task (BLOCKERS.md). | Build is not blocked by it. |
| D-10 | Urdu copy is machine-drafted and tagged for native review; a native reviewer is an owner task (BLOCKERS.md). | Blueprint requires native review. |
| D-11 | Blueprint v2-labelled rows: attempt real implementation first (TRY_BUILD). Only if infeasible: DESIGN_ONLY or DEFERRED with `docs/architecture/V2-<ID>.md`. MVP and v1 rows can never be waived. | Never skip, but stay honest. |
| D-12 | Settings count is 276 in spec-data (v5 had 214 plus 62 added in v6). Build all of them; the ledger is the authority. | Extraction is authoritative; fewer would be a skip. |
| D-13 | Gradle application id: `app.sargoshi`; minSdk 26; compileSdk/targetSdk 36. | Blueprint client baseline. |
| D-14 | Never push, add remotes or publish anything unless the owner says so. Repository: MAbrar1/Sargoshi. | Safety. |
| D-15 | Blueprint v6 is split into section files under `docs/blueprint/sections/`; prompts cite files and headings (`node tools/section.mjs <file> <heading>`), never line numbers. | Line ranges broke on every edit and made agents read too much. |
| D-16 | The work is cut into 148 micro-prompts (`prompts/SEQUENCE.csv`), each owning a small set of ledger rows and at most 9,000 bytes. One slice per session is normal. | Small slices fail small, fit any context window and resume cleanly. |
| D-17 | Handover files live at the repository root: STATUS, VERIFICATION, CODEMAP, DECISIONS, REALITY, BLOCKERS, DEPENDENCIES, PERFORMANCE, ROADMAP, ARCHITECTURE. Agents read AGENTS, STATUS and the next prompt only, never the whole codebase. | New session or new machine must not need a re-analysis. |
| D-18 | Every code file starts with an `@summary` comment (one line). `node tools/codemap.mjs` builds CODEMAP.md from them; a stale CODEMAP fails the gate. | Cheap navigation for agents. |
| D-19 | A ledger claim needs a PASS row in VERIFICATION.md written by `node tools/verify.mjs run` from a real command; hand-written PASS rows are rejected by review. | Evidence, not assertion. |
| D-20 | The 65 AI features follow tiers: on-device first, optional cloud only with per-feature consent, never auto-send, every action in the AI activity log, all message content treated as untrusted input (AI-59). Bring-your-own model (AI-62) is allowed. | Real AI without breaking the privacy promise. |
| D-21 | Performance budgets in PERFORMANCE.md are acceptance criteria, not goals. A slice that breaks a budget is not done. | The app must be blessing fast. |
| D-22 | Platform plan: Android first (P00 to P21), Linux desktop and Apple clients in P21B on the shared Rust core. iOS and macOS rows are EXTERNAL_BLOCKED until a Mac, Apple developer account and signing are supplied. | Honest about what needs the owner. |
| D-23 | Design language v6: Dawn gradient, 11 surface themes by 12 accents (all contrast-validated), Plus Jakarta Sans, Inter, JetBrains Mono, Noto Naskh Arabic, Noto Nastaliq Urdu, Phosphor icons, 4/8 dp grid. Tokens are generated from `docs/blueprint/design-tokens.json`. | Blueprint section 6. |
| D-24 | Performance budgets live in a top-level `perf/` directory (`perf/budgets.json`), as required by P01-S01 step 3; `tools/tree-spec.json` and `ARCHITECTURE.md` were updated in the same commit. | The prompt names `perf/budgets.json`; the tree spec must allow every new top-level directory. |
| D-25 | `apps/mobile/android/.kotlin` is an allowed build-output child and is git-ignored; the tree checker skips `.kotlin`. | Kotlin Gradle plugin creates it during Android builds; build output never belongs in git. |
| D-26 | The theme engine exposes tokens through `ThemeExtension<SgTokenTheme>` under `AnimatedTheme` (200 ms from `motion.standard`) and `SgThemeScope`; high-contrast themes are the `hc-*` token ids. Contrast guard messages are plain English in `core/theme` until the localisation slice (P01-S05) moves user-visible strings to ARB files. | P01-S02 requires inherited tokens, a 200 ms switch animation and a plain-message contrast guard; localisation is a later P01 slice. |
| D-27 | `perf/baselines/` holds real per-phone baselines written only by `tools/perf-collect.mjs`; `perf/traces/` is git-ignored scratch output. No baseline file is committed until a real T1/T2/T3 run exists. | PRF-01 needs stored baselines and CI checks without inventing measurements; this VM has no phones. |
