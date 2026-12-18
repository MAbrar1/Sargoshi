# VERIFICATION

Evidence log. Rows are appended by `node tools/verify.mjs` only (run a real command, record its exit code and output tail). A ledger claim for a `proc` row or a phase gate needs a matching PASS row here. Newest at the bottom.

Commands:
- `node tools/verify.mjs run --slice P00-S01 --ids "ENG-01" -- <command>`
- `node tools/verify.mjs note --slice P00-S01 --text "what you checked by hand"`
- `node tools/verify.mjs check`

| Date | Slice | Ids | Command | Result | Output tail |
|---|---|---|---|---|---|
<!-- LOG -->
