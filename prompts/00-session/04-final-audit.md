# Final audit (paste before any release)

Audit mode for the whole product. Build nothing new.
1. `node tools/gate.mjs --full`; every row terminal; `node tools/verify.mjs check` clean.
2. Walk every journey in `docs/spec-data/journeys.csv` on a real or emulated device and record PASS rows with `node tools/verify.mjs note`.
3. Re-run the Vault leak harness (LKV rows), the AI evaluation sets, the backup restore drill and the performance benchmarks; write results in PERFORMANCE.md.
4. List in `BLOCKERS.md` everything that still needs the owner (cryptographer review, trademark, store accounts, Urdu review, credentials). Claim nothing you could not run.
5. Produce a short release report: counts per status, open items, risks from `docs/spec-data/risks.csv` with their verification result.
