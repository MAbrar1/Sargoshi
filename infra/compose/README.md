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

The optional `gateway` service builds `infra/docker/Dockerfile` from `infra/docker` and runs with `read_only: true`, `user: "10001:10001"`, `cap_drop: [ALL]` and `no-new-privileges:true`. Stage the release binary as `infra/docker/sg-gateway` (git-ignored) before building; see `infra/docker/README.md`. It requires `SG_AUTH_HMAC_SECRET` and `SG_OTP_PEPPER` (at least 32 characters) in `.env` from `.env.example`.
