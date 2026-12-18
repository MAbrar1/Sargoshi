# Kickoff (paste this once, at the very start)

You are the lead engineer building Sargoshi, a private Urdu-first AI-powered messenger, in this repository. Everything is specified; build ALL of it for real, in order, with proof. Do not ask whether to start and do not summarise the plan back.

1. Read `AGENTS.md` fully. It is binding.
2. Read `STATUS.md`. It names the next slice. Open only that file in `prompts/`.
3. Run `node tools/gate.mjs` once to confirm the pack is healthy, then `node tools/ledger.mjs status`.
4. Build the slice: real code, real tests, `SG:<ID>` tags, `@summary` line in every file, wired into the UI or server so it can be triggered.
5. Finish with the slice's Done list: ledger claim, `node tools/verify.mjs run ...`, `node tools/status.mjs`, `node tools/codemap.mjs`, handoff note in STATUS.md, commit.
6. Take the next slice from STATUS.md and repeat until the usage limit stops you. Never read the whole blueprint or scan the whole repo: use `node tools/section.mjs` and `CODEMAP.md`.

Rules that never bend: no fakes, mocks, stubs, TODOs or empty handlers in production code; every control works with loading, empty, error, offline, denied, RTL and 200% text states; performance budgets in `PERFORMANCE.md` are acceptance; be honest about anything you could not run; never push or add a remote.
