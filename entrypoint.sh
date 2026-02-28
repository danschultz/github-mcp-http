#!/bin/sh
set -eu

# Docker Secrets support:
# If GITHUB_PERSONAL_ACCESS_TOKEN_FILE is set it takes precedence over
# GITHUB_PERSONAL_ACCESS_TOKEN, matching the convention used by Docker Swarm
# secrets and Kubernetes secret mounts.
if [ -n "${GITHUB_PERSONAL_ACCESS_TOKEN_FILE:-}" ]; then
    if [ ! -f "$GITHUB_PERSONAL_ACCESS_TOKEN_FILE" ]; then
        echo "Error: GITHUB_PERSONAL_ACCESS_TOKEN_FILE='$GITHUB_PERSONAL_ACCESS_TOKEN_FILE' does not exist" >&2
        exit 1
    fi
    GITHUB_PERSONAL_ACCESS_TOKEN=$(cat "$GITHUB_PERSONAL_ACCESS_TOKEN_FILE")
    export GITHUB_PERSONAL_ACCESS_TOKEN
fi

# Build mcp-proxy argument list
set -- \
    --port "${PORT:-8080}" \
    --host "${HOST:-0.0.0.0}" \
    --pass-environment

if [ -n "${ALLOW_ORIGIN:-}" ]; then
    set -- "$@" --allow-origin "$ALLOW_ORIGIN"
fi

exec mcp-proxy "$@" -- /usr/local/bin/github-mcp-server stdio
