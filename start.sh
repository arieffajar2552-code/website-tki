#!/bin/sh
set -eu

HOST=127.0.0.1 PORT=4321 node /app/frontend/dist/server/entry.mjs &
NODE_PID=$!

caddy run --config /etc/caddy/Caddyfile --adapter caddyfile &
CADDY_PID=$!

cleanup() {
  kill -TERM "$CADDY_PID" "$NODE_PID" 2>/dev/null || true
  wait "$CADDY_PID" "$NODE_PID" 2>/dev/null || true
}
trap cleanup INT TERM

while kill -0 "$NODE_PID" 2>/dev/null && kill -0 "$CADDY_PID" 2>/dev/null; do
  sleep 2
done

cleanup
exit 1
