# ── build-time version pins ────────────────────────────────────────────────────
ARG GITHUB_MCP_SERVER_VERSION=v0.31.0
ARG MCP_PROXY_VERSION=0.11.0
ARG UV_VERSION=0.6.3
ARG PYTHON_VERSION=3.12

# ── stage 1: pull github-mcp-server binary from official image ─────────────────
# ghcr.io/github/github-mcp-server is a multi-arch image; buildx will
# automatically select the correct variant for the target platform.
FROM ghcr.io/github/github-mcp-server:${GITHUB_MCP_SERVER_VERSION} AS github-mcp-server

# ── stage 2: uv installer ──────────────────────────────────────────────────────
# Named stage so ARG expansion works — COPY --from= does not support variables.
FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv

# ── stage 3: final image ───────────────────────────────────────────────────────
FROM python:${PYTHON_VERSION}-slim

ARG MCP_PROXY_VERSION

# Install uv for fast Python package installation
COPY --from=uv /uv /usr/local/bin/uv

# Install mcp-proxy into the system Python environment
RUN uv pip install --system --no-cache "mcp-proxy==${MCP_PROXY_VERSION}"

# Copy the github-mcp-server binary from the official image
COPY --from=github-mcp-server /server/github-mcp-server /usr/local/bin/github-mcp-server

# Copy the entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# ── runtime configuration ──────────────────────────────────────────────────────
# mcp-proxy listen address (override with PORT / HOST env vars)
EXPOSE 8080

# GitHub MCP Server environment variables
# GITHUB_PERSONAL_ACCESS_TOKEN      — GitHub PAT (required unless using _FILE)
# GITHUB_PERSONAL_ACCESS_TOKEN_FILE — path to a Docker secret; overrides above
# GITHUB_HOST                       — GitHub Enterprise base URL (optional)
# GITHUB_TOOLSETS                   — comma-separated toolsets to enable (optional)

# mcp-proxy environment variables
# PORT         — listen port          (default: 8080)
# HOST         — listen address       (default: 0.0.0.0)
# ALLOW_ORIGIN — CORS allowed origins (optional)

ENTRYPOINT ["/entrypoint.sh"]
