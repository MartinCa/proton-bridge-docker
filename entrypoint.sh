#!/usr/bin/env bash
# Modes:
#   init   one-time setup: create GPG key + pass store, then open the Bridge
#          CLI (run with -it; type `login`, then `info` for the IMAP creds).
#   run    (default) start Bridge headless and forward IMAP/SMTP.
#   other  passed straight to the Bridge launcher. The launcher looks for the
#          GUI binary unless given --cli or --noninteractive (-n).
set -euo pipefail

mkdir -p "$HOME" "$GNUPGHOME"
chmod 700 "$GNUPGHOME"

# Stale agent sockets/locks from an unclean stop make gpg hang on restart.
rm -f "$GNUPGHOME"/S.gpg-agent* "$GNUPGHOME"/*.lock 2>/dev/null || true

have_store() { [ -f "$PASSWORD_STORE_DIR/.gpg-id" ]; }

mode="${1:-run}"
case "$mode" in
init)
  shift
  if ! have_store; then
    gpg --batch --generate-key /protonmail/gpgparams
    pass init pass-key
  fi
  exec /protonmail/proton-bridge --cli "$@"
  ;;
run)
  if ! have_store; then
    echo "pass store missing in $PASSWORD_STORE_DIR; run once with: init (docker run -it ... init)" >&2
    exit 1
  fi
  # Bridge listens on loopback only and expects local clients, so forward.
  socat TCP-LISTEN:1143,fork,reuseaddr TCP:127.0.0.1:1143 &
  socat TCP-LISTEN:1025,fork,reuseaddr TCP:127.0.0.1:1025 &
  exec /protonmail/proton-bridge --noninteractive
  ;;
*)
  exec /protonmail/proton-bridge "$@"
  ;;
esac
