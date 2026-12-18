<!-- @summary Infrastructure configuration root; the compose stack arrives in P03 and operator scripts live under scripts/. -->
# infra
Infrastructure configuration for local development and deployment.
`infra/compose/` holds the Docker Compose stack from P03; `infra/scripts/` holds operator scripts such as the handover viewer.
Secrets never go here or in the repository; keep environment files out of git.
