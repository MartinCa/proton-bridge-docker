# check=skip=SecretsUsedInArgOrEnv
# (PASSWORD_STORE_DIR is the path to pass's store, not a secret.)

# Headless Proton Mail Bridge, built from the upstream source tag.
# Bump BRIDGE_VERSION (Renovate does this) and CI rebuilds and re-tests.

# Declared once, before the first FROM, so Renovate has a single line to bump.
# renovate: datasource=github-releases depName=ProtonMail/proton-bridge
ARG BRIDGE_VERSION=v3.27.3

FROM docker.io/library/golang:1.27-trixie@sha256:9e90ede802d84ae4c908cea5ebd9751386bd5c925d94e51c45b38844341e4e50 AS build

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


FROM docker.io/library/debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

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

# IMAP / SMTP, forwarded by socat to Bridge's loopback-only 1143 / 1025.
EXPOSE 2143 2025

ENTRYPOINT ["/protonmail/entrypoint.sh"]
