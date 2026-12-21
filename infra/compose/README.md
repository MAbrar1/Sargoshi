<!-- @summary Local compose stack notes for PostgreSQL, Redis, MinIO-compatible object storage and Mailpit (SG:ENG-17). -->
# compose

Local development services for the gateway. Copy `.env.example` to `.env`, set local passwords, then run from the repository root:

```bash
docker compose --env-file infra/compose/.env -f infra/compose/docker-compose.yml up -d --wait postgres redis minio mailpit
docker compose --env-file infra/compose/.env -f infra/compose/docker-compose.yml run --rm minio-init
```

Export `SG_TEST_DATABASE_URL`, `SG_TEST_REDIS_URL` and `SG_TEST_S3_*` as shown in `docs/runbooks/LOCAL-DEV.md` and run `cargo test --workspace`.
The object store service uses the maintained `pgsty/silo` MinIO-compatible fork because official MinIO community images were removed in 2026 (D-51).

Healthchecks check real readiness: PostgreSQL over TCP, Redis with `REDISCLI_AUTH`, object storage `/minio/health/ready` (with a `/minio/health/live` fallback), and Mailpit `readyz`. Migrations are forward-only with no down scripts; a failed migration rolls back, and local recovery is a forward fix or `docker compose ... down -v` (D-54).
