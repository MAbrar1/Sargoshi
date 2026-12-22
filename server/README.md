<!-- @summary Rust gateway workspace root; server crates and SQL migrations start in P03. -->
# server
Rust gateway workspace for the Sargoshi backend.
Gateway crates live under `server/crates/` (`sg-store`, `sg-gateway`); forward-only SQL migrations live under `server/migrations/`.
Shared protocol types come from `core/`; do not copy crypto code here. Deployment configuration belongs in `infra/`.

`sg-gateway` reads all configuration from environment variables only. Hardening limits (route body caps, IP/account/device token buckets), redacted logging, `SecretString` secret types and the non-root read-only container (`infra/docker/Dockerfile`) are in P03-S05 (D-61); the p95 budget load test is `server/crates/sg-gateway/tests/gateway_load_test.rs`. P04-S01 adds resumable encrypted media storage in `server/crates/sg-gateway/src/media.rs` and migration `0003_media_chunks.sql` (D-62); the integration test is `server/crates/sg-gateway/tests/media_test.rs`.
