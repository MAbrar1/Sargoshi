<!-- @summary Operator scripts under infra/scripts, including the developer handover pack viewer. -->
# infra/scripts
Small Node scripts that operate on the repository; they use Node built-ins only.
`handover-viewer.mjs` prints the living handover pack (STATUS, ledger counts, CODEMAP and last verification entries).
Run `node infra/scripts/handover-viewer.mjs`; test it with `node --test infra/scripts/test/handover-viewer.test.mjs`.
