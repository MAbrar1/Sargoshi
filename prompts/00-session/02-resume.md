# Resume (paste after any break, new session or new machine)

Resume the Sargoshi build. You know nothing about earlier sessions; the repository does.
1. Read `AGENTS.md`, then `STATUS.md` (current phase, next slice, handoff note).
2. Run `git status` and `git log --oneline -10`. If there are uncommitted changes, finish that slice or revert it, then run `node tools/gate.mjs`.
3. Open only the next slice file named in STATUS.md. Run `node tools/ledger.mjs next --n 8` if you need the open rows.
4. Continue exactly where the handoff note says. Same rules: real code only, tags, evidence in VERIFICATION.md, gate green before a phase changes, update STATUS.md before stopping. Do not ask whether to continue.
