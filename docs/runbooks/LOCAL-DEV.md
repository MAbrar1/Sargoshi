# LOCAL-DEV

P00 replaces this with the real commands and versions from the build machine.

## The gate
- `node tools/gate.mjs` project checks (tree, reality, registry, generators)
- `node tools/gate.mjs --full` plus flutter analyze/test and cargo fmt/clippy/test/deny when those projects exist
- `node tools/gate.mjs --phase P07B` plus: every row up to that phase must be terminal

## Ledger
- `node tools/ledger.mjs status` / `next` / `start` / `claim` / `waive`
