<!-- @summary Rust gateway workspace root; server crates and SQL migrations start in P03. -->
# server
Rust gateway workspace for the Sargoshi backend.
Gateway crates live under `server/crates/` (`sg-store`, `sg-gateway`); forward-only SQL migrations live under `server/migrations/`.
Shared protocol types come from `core/`; do not copy crypto code here. Deployment configuration belongs in `infra/`.
