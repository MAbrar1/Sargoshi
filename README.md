# Sargoshi (سرگوشی)

A private, Urdu-first, AI-powered messenger built to replace WhatsApp, Telegram, Signal and Messenger: end-to-end encrypted chats, a real Vault, backups, calls, presenting, 65 on-device-first AI features, 11 themes by 12 accents, English and Urdu (RTL).

This repository is a **build pack**: it holds the full specification and 148 small prompts that an AI coding agent (Freebuff, Codebuff or similar) executes one at a time. Nothing in it is source code yet; the agent writes the app.

## Start (for you)
1. Open this folder in your agent. Paste `prompts/00-session/01-kickoff.md`.
2. After any break paste `prompts/00-session/02-resume.md`.
3. Between phases paste `prompts/00-session/03-phase-gate-audit.md`; before release `04-final-audit.md`.
4. Anything the agent cannot do alone is listed in `BLOCKERS.md`.

## Map
| Where | What |
|---|---|
| `AGENTS.md` | rules every session follows |
| `STATUS.md` | where the build is and what is next |
| `prompts/` | 148 slice prompts + `SEQUENCE.csv` + `INDEX.md` |
| `ledger/status.csv` | 1,217 rows, one per feature, setting, screen, alert, AI feature, engine milestone |
| `docs/blueprint/` | full blueprint (sections/), PDFs, design tokens, logo kit, screen images |
| `docs/spec-data/` | machine-readable spec |
| `tools/` | gate, ledger, status, verify, codemap, section, checkers (Node, no dependencies) |
| `VERIFICATION.md CODEMAP.md DECISIONS.md REALITY.md BLOCKERS.md DEPENDENCIES.md PERFORMANCE.md ROADMAP.md ARCHITECTURE.md` | project memory |

Check the pack any time: `node tools/gate.mjs`.
