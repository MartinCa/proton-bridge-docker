#!/usr/bin/env bash
# Modes:
#   init   one-time setup: create GPG key + pass store, then open the Bridge
#          CLI (run with -it; type `login`, then `info` for the IMAP creds).
#   run    (default) start Bridge headless and forward IMAP/SMTP.
#   other  passed straight to the Bridge launcher. The launcher looks for the
#          GUI binary unless given --cli or --noninteractive (-n).
set -euo pipefail

# Ports other containers connect to. Must differ from Bridge's own 1143/1025.
IMAP_PROXY_PORT="${IMAP_PROXY_PORT:-2143}"
SMTP_PROXY_PORT="${SMTP_PROXY_PORT:-2025}"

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
  # Bridge listens on 127.0.0.1:1143 (IMAP) and :1025 (SMTP) only and expects
  # local clients, so forward from different, externally reachable ports.
  # NEVER listen on 1143/1025 here: socat would take the port before Bridge
  # starts, Bridge's loopback bind would fail, and socat would forward every
  # connection to itself, forking without end. max-children caps any runaway.
  socat "TCP-LISTEN:${IMAP_PROXY_PORT},fork,reuseaddr,max-children=64" TCP:127.0.0.1:1143 &
  socat "TCP-LISTEN:${SMTP_PROXY_PORT},fork,reuseaddr,max-children=64" TCP:127.0.0.1:1025 &
  exec /protonmail/proton-bridge --noninteractive
  ;;
*)
  exec /protonmail/proton-bridge "$@"
  ;;
esac
