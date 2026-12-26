#!/usr/bin/env bash
set -euo pipefail

# If a command was passed (e.g. `docker compose run --rm opencode bash`),
# just run it instead of starting the server.
if [[ $# -gt 0 ]]; then
    exec "$@"
fi

PORT="${OPENCODE_PORT:-49374}"
HOST="${OPENCODE_HOST:-0.0.0.0}"

log() { printf '[entrypoint] %s\n' "$*"; }

# --- Configure the managed background service -------------------------------
# 0.0.0.0 is required inside a container, otherwise the server only listens on
# 127.0.0.1 inside the container and port mapping from the host cannot reach it.
log "Configuring OpenCode background service (hostname=${HOST}, port=${PORT})"
opencode service set hostname "${HOST}"
opencode service set port "${PORT}"

if [[ -n "${OPENCODE_PASSWORD:-}" ]]; then
    log "Applying password from OPENCODE_PASSWORD"
    opencode service set password "${OPENCODE_PASSWORD}"
fi

# Persist optional proxy / TLS settings for the managed service process.
for var in HTTP_PROXY HTTPS_PROXY NO_PROXY NODE_EXTRA_CA_CERTS; do
    if [[ -n "${!var:-}" ]]; then
        opencode service set env "${var}" "${!var}" >/dev/null
    fi
done

# --- Start the service -------------------------------------------------------
log "Starting OpenCode background service..."
opencode service start

log "OpenCode service started on http://${HOST}:${PORT} (inside the container)."
log "Pair a browser or app from your host with: docker compose exec opencode opencode pair"

# --- Keep the container alive ------------------------------------------------
# `opencode service start` detaches and returns immediately. Without something
# keeping PID 1 alive, the container would exit and take the service with it.
stop_service() {
    log "Stopping OpenCode background service..."
    opencode service stop >/dev/null 2>&1 || true
    exit 0
}
trap stop_service TERM INT

while opencode service status >/dev/null 2>&1; do
    sleep 5 &
    wait $! || true
done

log "OpenCode background service is no longer running; exiting." >&2
exit 1
