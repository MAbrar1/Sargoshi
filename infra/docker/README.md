<!-- @summary Gateway container build and read-only run notes (SG:ENG-21). -->
# Gateway container

`Dockerfile` builds a runtime image from the pinned `ubuntu:noble-20261120.1` base (digest checked on 2026-12-22 and 19 days old; the current `24.04` tag was only 2 days old and failed the 14-day rule). The image has no write steps, sets `USER 10001:10001` and expects the gateway binary in the build context as `sg-gateway`. It needs no writable filesystem paths; run it with `--read-only` and drop capabilities.

Build locally from the repository root:

```bash
cargo build --release --locked -p sg-gateway
cp target/release/sg-gateway infra/docker/sg-gateway
docker build -f infra/docker/Dockerfile -t sargoshi-gateway:local infra/docker
rm -f infra/docker/sg-gateway
```

Run with a read-only root filesystem and no new privileges:

```bash
docker run --rm --read-only --cap-drop ALL --security-opt no-new-privileges:true \
  --network host -p 8080:8080 \
  -e DATABASE_URL=... -e REDIS_URL=... -e S3_ENDPOINT=... -e S3_REGION=... \
  -e S3_ACCESS_KEY=... -e S3_SECRET_KEY=... -e S3_BUCKET=... -e S3_ALLOW_HTTP=true \
  -e SG_AUTH_HMAC_SECRET=... -e SG_OTP_PEPPER=... \
  -e SG_SMTP_URL=smtp://127.0.0.1:1025 -e SG_SMTP_FROM=noreply@sargoshi.test \
  sargoshi-gateway:local
```

All settings come from environment variables only. `infra/compose/docker-compose.yml` has an optional `gateway` service with `read_only: true`, `user: "10001:10001"`, `cap_drop: [ALL]` and `no-new-privileges:true` for the same binary.

GitHub Actions builds the image and checks the default user, `/health` over a read-only root filesystem and that writes to `/tmp` fail. This VM has no Docker daemon, so the local binary check is limited to compiling the gateway; CI runs the container check.
