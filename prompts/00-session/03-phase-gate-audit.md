# Phase gate audit (paste when a phase looks finished)

Audit mode. Build nothing new. Act as a hostile reviewer of the current phase.
1. Run `node tools/gate.mjs --phase <CURRENT_PHASE> --full` and paste the output.
2. Pick 10 DONE rows of this phase at random from `ledger/status.csv`. For each, open the tagged implementation and test and answer: does it really work end to end, can the test fail, is any data hard-coded, any error swallowed, any state missing (loading, empty, error, offline, RTL, 200% text)?
3. Look for what scanners miss: fake timing, success returned before work finishes, errors turned into success, secrets or plaintext in logs, strings or colours bypassing tokens, UI reachable while its engine is incomplete, a PERFORMANCE.md budget broken.
4. Fix every real problem (failing test first) and list the fixes. If nothing is wrong, state exactly what you checked. Only then set the next `CURRENT_PHASE`.
