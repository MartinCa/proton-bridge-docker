# proton-bridge-docker

Headless [Proton Mail Bridge](https://github.com/ProtonMail/proton-bridge)
built from the upstream release tag, with Renovate keeping the version and base
images current. Image: `ghcr.io/martinca/proton-bridge`.

Unofficial; not affiliated with Proton. Requires a paid Proton plan.

## Usage

One-time login (creates the GPG key / `pass` store Bridge uses as its keychain):

```sh
docker run --rm -it -v proton-bridge:/data ghcr.io/martinca/proton-bridge:latest init
# in the Bridge CLI:  login   ->   info   (prints the IMAP/SMTP username + password)
#                     exit
```

Then run it headless:

```yaml
services:
  proton-bridge:
    image: ghcr.io/martinca/proton-bridge:latest
    restart: unless-stopped
    volumes:
      - proton-bridge:/data
    # IMAP on 2143 and SMTP on 2025 (socat forwards them to Bridge's loopback-only
    # 1143/1025, so the ports must differ). Don't publish them unless you must.
```

Clients use the Bridge-generated credentials from `info`, not your Proton
password. Bridge uses a self-signed certificate; export it from the Bridge CLI
and trust it in the client.

## Security notes

- The GPG key is created without a passphrase (required for unattended
  start), so `/data` holds the Bridge vault and its key. Protect that volume.
- Bridge listens on loopback only; `socat` forwards the ports so other
  containers can reach it. Keep them off public interfaces.

## Updates

Renovate bumps `BRIDGE_VERSION` in the `Dockerfile` (stable GitHub releases)
and the base image digests. CI lints, builds and smoke-tests; a push to `main` publishes
`:X.Y.Z`, `:X.Y`, `:latest` and `:sha-<commit>`. Pin by digest in consumers.
