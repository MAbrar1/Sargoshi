# prompts

Small, ordered build prompts for the AI agent. One file = one slice = a small feature set (about 4 to 25 ledger rows, never more than 9,000 bytes).

- `SEQUENCE.csv` is the order (columns seq, slice, phase, folder, file, title, depends, ids). `STATUS.md` always names the next slice.
- `INDEX.md` lists every slice by folder.
- `00-session/` holds the four prompts you paste into the agent: kickoff, resume, phase gate audit, final audit.
- Every slice file has: goal, what to read, the exact rows with their v6 upgrade text, steps, tests, acceptance (speed, states, safety) and a Done list.
- The agent never edits these files. `node tools/check-prompts.mjs` proves every ledger row is owned by exactly one slice, ids match the sequence and no file exceeds 9,000 bytes.
