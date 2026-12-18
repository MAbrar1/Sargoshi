<!-- @summary Rust gateway workspace root; server crates and SQL migrations start in P03. -->
# server
Rust gateway workspace for the Sargoshi backend.
Gateway crates go under `server/crates/` from P03; forward-only SQL migrations go under `server/migrations/` from P03.
Shared protocol types come from `core/`; do not copy crypto code here. Deployment configuration belongs in `infra/`.
