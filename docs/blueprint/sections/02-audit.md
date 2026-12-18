## 2. Audit of v5: gap register

v6 starts with a hostile audit of v5: the blueprint, the 883-row ledger, the build prompts, the figures and the logo. The audit found 36 gaps. Every one has a fix in this pack. Gaps from the v4 and v3 audits were closed in v5 and are not repeated here.

**Severity.** High: would have hurt users or stopped the build. Med: a visible weakness against rivals or a quality risk. Low: polish.

| ID | Area | Gap found in v5 | Severity | Fix in v6 | Where |
|---|---|---|---|---|---|
| G-01 | Brand | Logo arcs were 15 of 512 units wide, about 0.5 dp at 16 dp, and the mark read as a Wi-Fi sign | High | New whisper-S mark with a stroke that survives at 16 dp, an optical small variant, outlined Urdu and English wordmarks, full kit | Section 6.10 |
| G-02 | Design | Only three themes had real tokens; Midnight, Dynamic colour, accents and high contrast were named but not defined | High | 11 themes and 12 accents with generated tokens, 367 contrast checks, 0 failures | 6.2, 6.14, SET-24 |
| G-03 | Design | Figure 6 clipped its filter chips and the FAB overlapped a list row | Med | All figures redrawn from tokens with a script check for overlap and clipping | 6.17 |
| G-04 | Design | Typography had no Nastaliq message option and no font-scale limits | Med | Nastaliq message style, 85 to 200% scale, five roles for Urdu | 6.3, 6.15, EXP-09 |
| G-05 | Design | No large or extra-large window classes; desktop was an afterthought | Med | Five window classes, inspector pane, multi-window | 6.6, DSK-11 |
| G-06 | Platform | Android only; no iOS, macOS or Linux plan | High | Apple and Linux clients on the shared Rust core in P21B; Apple rows honestly EXTERNAL_BLOCKED until a Mac and account exist | DSK-08 to DSK-12 |
| G-07 | AI | 36 AI features were helpers, not an assistant: no tool use, no cross-chat search with sources, no drafts, no planning | High | 29 new AI features: assistant with approval cards, Ask everything with citations, drafting, tone, tasks from chats, meeting notes, image and voice features, BYO model | AI-37 to AI-65 |
| G-08 | AI | No defence against prompt injection from messages, files or images | High | Data and instruction separation, untrusted-content rules, attack test suite in CI | AI-59, R-53 |
| G-09 | AI | No record of what AI did on the person's behalf | Med | AI activity log with undo and per-feature consent ledger | AI-60, ALR-26 |
| G-10 | AI | Cloud versus on-device was a single switch | Med | Smart routing per feature, consent per feature, cost and privacy label shown before use | AI-61, AI-62 |
| G-11 | Speed | No performance chapter: budgets were targets with no owner | High | PERFORMANCE.md budgets as acceptance, 18 PRF rows, off-main-thread rule, install size limit | PRF-01 to PRF-18 |
| G-12 | Reliability | No crash-loop protection, composer journal or error boundaries | High | Safe mode, journaled composer, error boundaries, ANR watchdog, chaos and soak suite | PRF-05 to PRF-09, PRF-13 |
| G-13 | Operations | No remote kill-switches or staged rollouts with automatic halt | Med | Signed kill-switches and 1/5/25/100% rollouts gated on crash-free rate | PRF-14, PRF-15 |
| G-14 | Messaging | v5 had no row for broadcast lists, activity indicators, Peek without a receipt, forward-as-new with a "forwarded many times" pause, cross-script search, the contact's local time or voice-first reply | Med | Seven new messaging rows | MSG-32 to MSG-38 |
| G-15 | Media | v5 had no row for a pro photo editor, voice clean-up, motion photos, Memories, an in-chat audio player or a 100-item multi-select album | Med | Six new media rows plus sticker, effect and ink rows in Expression | MED-25 to MED-30, EXP-01 to EXP-12 |
| G-16 | Calls | v5 calls had no rows for 32-person calls, consented recording, layouts, studio audio, push-to-talk, breakout rooms, live streams, per-person quality or speed dial | Med | Nine new call rows | CAL-26 to CAL-34 |
| G-17 | Groups | v5 had no row for channel comments, channel insights without identities, watch together, shared expenses, fine-grained custom roles, queued channel posts or an admin digest | Med | Eight new group and channel rows | GRP-22 to GRP-29 |
| G-18 | Privacy | v5 had no row for who can find you by username, a metadata shield with measured cost, sandboxed file viewers or hardware-key unlock for the app lock and Vault (ACC-20 covered sign-in only) | Med | Four new privacy rows | PRV-21 to PRV-24 |
| G-19 | Safety | v5 had no single trusted-circle page, no guided help for intimate-image abuse and no offline safety lessons | Med | Three new safety rows | SAF-18 to SAF-20 |
| G-20 | Organisation | No Spaces: Work, Family and Personal mix in one list, no audience lists, no bulk chat actions or clean-up rules | High | Spaces with separate folders, notifications, lock and accent; Today view; command palette; four organisation rows | SPC-01 to SPC-03, ORG-13 to ORG-16 |
| G-21 | Productivity | v5 had no tasks, calendar view, snippets, contact hub or birthdays inside the app | Med | Local-first tasks, calendar, snippets, contact hub, birthdays | SPC-04 to SPC-08 |
| G-22 | Notifications | v5 had no scheduled digests for low-priority chats and no cross-device dismiss detail | Med | Smart delivery and cross-device dismiss, five new alerts | NTF-20, NTF-21, ALR-24 to ALR-28 |
| G-23 | Settings | v5 settings did not cover the new engines and had no live theme builder, theme schedule, per-Space profiles or changed-settings review | Med | 62 new settings plus five settings rows | SET-22 to SET-26 |
| G-24 | Localisation | v5 had no Ramadan mode, Hijri events, Qibla, poetry cards, Pakistani formats (CNIC mask, rupee words), assistive-technology suite or extra interface languages | Med | Seven new localisation rows | LOC-09 to LOC-15 |
| G-25 | Desktop and platforms | v5 desktop rows were basic and there was no plan for iOS, macOS, Linux or a watch | Med | Apple and Linux clients, multi-window and drag and drop, watch companion | DSK-08 to DSK-12 |
| G-26 | Accounts | v5 had no shareable profile card | Low | Share card image with QR and username | ACC-22 |
| G-27 | Growth | v5 imported from WhatsApp and Telegram only | Low | Messenger and Viber export import | GRW-09 |
| G-28 | Operations | No public security changelog in plain Urdu and English, and no developer handover pack | Med | Changelog rows and a generated handover pack | ADM-12, ADM-13 |
| G-29 | Process | Each of the 28 phase prompts covered a whole phase (up to 122 ledger rows) and cited blueprint line ranges that break on every edit | High | 148 micro-prompts, each at most 9 KB, citing section files and headings | prompts/ |
| G-30 | Process | Prompt A told the agent to build against fake engines, contradicting the no-fakes rule | High | Prompt A removed; engine-first order only (D-01) | Section 19 |
| G-31 | Process | Only a PROGRESS.md existed: no evidence log, no code map, no generated status, so a new session had to re-read the codebase | High | STATUS, VERIFICATION, CODEMAP, DECISIONS, BLOCKERS and tools that generate them | AGENTS.md |
| G-32 | Process | Ledger covered 883 rows with no engine milestones | Med | 46 ENG rows for crypto, transport and release milestones; proc rows need evidence | ledger/ |
| G-33 | Quality | Claims could be made without a recorded command run | Med | verify.mjs writes the evidence log; claims and phase gates need PASS rows | D-19 |
| G-34 | Quality | Test plan had no AI evaluation, no chaos, no replay, no low-end device matrix | Med | Test additions in Section 20.7 | 20.7 |
| G-35 | Documents | Blueprint PDF had clipped figures and wasted space; Markdown and PDF could differ | Med | One source, 24 figures checked for clipping, PDFs rasterised and checked page by page | Appendix B |
| G-36 | Security | v5 listed security controls without a single place to review what changed and what was never promised | Low | Honest-limits page and security additions | Section 14.10, ADM-12 |

**What the audit did not do.** It did not run any code (none exists yet), did not re-check rival products (Section 5.6), and did not run a usability study. Those are in the plan (Section 20.6) and in `BLOCKERS.md`.
