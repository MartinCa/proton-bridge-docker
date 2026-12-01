# Agent instructions

Guidance for AI coding agents (and humans) working in this repository.

This repo builds a headless Proton Mail Bridge image from the upstream source
tag. A push to `main` publishes `ghcr.io/martinca/proton-bridge`.

## Repo conventions

- `BRIDGE_VERSION` is declared once, before the first `FROM` in the
  `Dockerfile`, with a `# renovate:` comment. Renovate bumps it; do not add a
  second copy or a default in another stage (it would drift).
- `publish.yml` derives the image tags from that line. OCI labels come from
  `docker/metadata-action`, not the Dockerfile.
- CI workflows use SHA-pinned actions with version comments and minimal
  permissions — keep it that way for any new workflow.
- `shellcheck -x entrypoint.sh` and `actionlint` must pass (CI runs both).
- Dockerfile builds cannot be run in the agent container; verify via CI.

## Git hooks

Local hooks run through [lefthook](https://github.com/evilmartians/lefthook)
using the shared `MartinCa/lefthook-configs` fragments pinned in
`lefthook.yml` (secret scan + workflow audit, shell format/lint,
Conventional Commits).

**AI agents**: do not install the lefthook binary yourself — it is included in
the OpenCode image. If `lefthook` is not on `PATH`, report this to the user and
ask whether to install it. Do not bypass the hooks with `--no-verify`.
