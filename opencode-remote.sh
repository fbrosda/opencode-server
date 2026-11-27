#!/usr/bin/env bash
set -euo pipefail

LOCAL_PORT=${LOCAL_PORT:-4096}
REMOTE_PORT=${REMOTE_PORT:-4096}
OPENCODE_PASSWORD=$(pass show /machines/arch/opencode)
export OPENCODE_PASSWORD

if (: >/dev/tcp/127.0.0.1/"$LOCAL_PORT") 2>/dev/null; then
  echo "local port $LOCAL_PORT is already in use" >&2
  exit 1
fi

cleanup() {
  if [[ -n ${TUNNEL_PID:-} ]] && kill -0 "$TUNNEL_PID" 2>/dev/null; then
    kill "$TUNNEL_PID" 2>/dev/null || true
    wait "$TUNNEL_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

ssh -N -T -o ExitOnForwardFailure=yes -L "$LOCAL_PORT:127.0.0.1:$REMOTE_PORT" arch &
TUNNEL_PID=$!

opencode --server "http://127.0.0.1:$LOCAL_PORT" "$@"
