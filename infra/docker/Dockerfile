# @summary Gateway runtime container: pinned Ubuntu 24.04 base, binary copied from build context, non-root user 10001, read-only friendly (SG:ENG-21).
FROM ubuntu:noble-20261120.1@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391
COPY sg-gateway /usr/local/bin/sg-gateway
USER 10001:10001
EXPOSE 8080
STOPSIGNAL SIGTERM
ENTRYPOINT ["/usr/local/bin/sg-gateway"]
