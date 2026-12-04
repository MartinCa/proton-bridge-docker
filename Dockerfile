# check=skip=SecretsUsedInArgOrEnv
# (PASSWORD_STORE_DIR is the path to pass's store, not a secret.)

# Headless Proton Mail Bridge, built from the upstream source tag.
# Bump BRIDGE_VERSION (Renovate does this) and CI rebuilds and re-tests.

# Declared once, before the first FROM, so Renovate has a single line to bump.
# renovate: datasource=github-releases depName=ProtonMail/proton-bridge
ARG BRIDGE_VERSION=v3.27.2

FROM docker.io/library/golang:1.26-trixie@sha256:9d04cecbc3a5e9781700b86e19d52cb120f13a4bd201f5efb35de29e4c25ba1d AS build

# Re-declare (no value) to inherit the global default into this stage.
ARG BRIDGE_VERSION

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      build-essential pkg-config git ca-certificates \
      libsecret-1-dev libglvnd-dev libfido2-dev libcbor-dev libssl-dev \
 && rm -rf /var/lib/apt/lists/*

# go.mod may require a newer toolchain than the image ships; let Go fetch it.
ENV GOTOOLCHAIN=auto

RUN git clone --depth 1 --branch "${BRIDGE_VERSION}" \
      https://github.com/ProtonMail/proton-bridge.git /build
WORKDIR /build
# Produces ./bridge and ./proton-bridge (launcher) in the repo root.
RUN make build-nogui


FROM docker.io/library/debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

# OCI labels (title, version, source, revision) are added by metadata-action
# in publish.yml, so they cannot drift from the real version.

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      socat pass gnupg ca-certificates libsecret-1-0 libfido2-1 libcbor0.10 \
 && rm -rf /var/lib/apt/lists/*

# Bridge's launcher (proton-bridge) execs ./bridge, so keep them together.
COPY --from=build /build/bridge /build/proton-bridge /protonmail/
COPY gpgparams entrypoint.sh /protonmail/
RUN chmod 0755 /protonmail/entrypoint.sh

# Single writable volume for vault, gpg key and pass store. Any UID works.
ENV HOME=/data \
    GNUPGHOME=/data/.gnupg \
    PASSWORD_STORE_DIR=/data/.password-store
VOLUME /data

# IMAP / SMTP (forwarded by socat from Bridge's loopback-only listeners).
EXPOSE 1143 1025

ENTRYPOINT ["/protonmail/entrypoint.sh"]
