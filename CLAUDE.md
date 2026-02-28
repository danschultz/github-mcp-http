# github-mcp-http

An HTTP/SSE bridge for the [GitHub MCP Server](https://github.com/github/github-mcp-server), using [mcp-proxy](https://github.com/sparfenyuk/mcp-proxy) to expose the stdio-based GitHub MCP server over HTTP so remote MCP clients can connect to it.

## Architecture

```
Remote MCP client (HTTP/SSE)
        │
        ▼
  mcp-proxy (HTTP server, port 8080)
        │  stdin/stdout
        ▼
  github-mcp-server (stdio mode)
        │
        ▼
   GitHub API
```

Both binaries are bundled in a single Docker image. `mcp-proxy` is the main process; it spawns `github-mcp-server` as a stdio subprocess and bridges the transports.

## Repository layout

```
Dockerfile                        # production image
entrypoint.sh                     # container entrypoint (handles secrets, starts mcp-proxy)
.github/workflows/release.yml     # workflow: tag → build → GHCR → GitHub Release
```

## Version pins (Dockerfile ARGs)

| ARG | Default | Purpose |
|---|---|---|
| `GITHUB_MCP_SERVER_VERSION` | `v0.31.0` | github-mcp-server release tag |
| `MCP_PROXY_VERSION` | `0.11.0` | mcp-proxy PyPI version |
| `UV_VERSION` | `0.6.3` | uv installer version |
| `PYTHON_VERSION` | `3.12` | Python base image version |

Override at build time:
```bash
docker build \
  --build-arg GITHUB_MCP_SERVER_VERSION=v0.32.0 \
  --build-arg MCP_PROXY_VERSION=0.12.0 \
  -t github-mcp-http .
```

## Environment variables

### GitHub MCP Server

| Variable | Required | Description |
|---|---|---|
| `GITHUB_PERSONAL_ACCESS_TOKEN` | Yes* | GitHub PAT for API access |
| `GITHUB_PERSONAL_ACCESS_TOKEN_FILE` | Yes* | Path to a file containing the PAT (Docker Secret). **Overrides** `GITHUB_PERSONAL_ACCESS_TOKEN`. |
| `GITHUB_HOST` | No | GitHub Enterprise base URL (e.g. `https://your-domain.ghe.com`) |
| `GITHUB_TOOLSETS` | No | Comma-separated list of enabled toolsets |

\* One of `GITHUB_PERSONAL_ACCESS_TOKEN` or `GITHUB_PERSONAL_ACCESS_TOKEN_FILE` is required.

### mcp-proxy / container

| Variable | Default | Description |
|---|---|---|
| `PORT` | `8080` | HTTP listen port |
| `HOST` | `0.0.0.0` | HTTP listen address |
| `ALLOW_ORIGIN` | _(none)_ | CORS allowed origins |

## Running

### Basic (env var token)

```bash
docker run --rm \
  -e GITHUB_PERSONAL_ACCESS_TOKEN=ghp_... \
  -p 8080:8080 \
  ghcr.io/<owner>/github-mcp-http:latest
```

### With a Docker Secret (recommended for production)

```bash
# Create the secret once
echo "ghp_..." | docker secret create github_pat -

# Deploy with the secret mounted
docker service create \
  --secret github_pat \
  -e GITHUB_PERSONAL_ACCESS_TOKEN_FILE=/run/secrets/github_pat \
  -p 8080:8080 \
  ghcr.io/<owner>/github-mcp-http:latest
```

Or with `docker run --mount`:
```bash
docker run --rm \
  --mount type=secret,id=github_pat \
  -e GITHUB_PERSONAL_ACCESS_TOKEN_FILE=/run/secrets/github_pat \
  -p 8080:8080 \
  ghcr.io/<owner>/github-mcp-http:latest
```

### Custom port or CORS

```bash
docker run --rm \
  -e GITHUB_PERSONAL_ACCESS_TOKEN=ghp_... \
  -e PORT=9000 \
  -e ALLOW_ORIGIN=https://my-app.example.com \
  -p 9000:9000 \
  ghcr.io/<owner>/github-mcp-http:latest
```

## Local development build

```bash
docker build -t github-mcp-http .

docker run --rm \
  -e GITHUB_PERSONAL_ACCESS_TOKEN=ghp_... \
  -p 8080:8080 \
  github-mcp-http
```

## Releasing

Releases are created via the **Release** GitHub Actions workflow
(`.github/workflows/release.yml`).

1. Go to **Actions → Release → Run workflow**
2. Enter the version in `X.Y.Z` format (no leading `v`)
3. The workflow will:
   - Create and push the `vX.Y.Z` git tag
   - Build a multi-arch image (`linux/amd64`, `linux/arm64`)
   - Push to `ghcr.io/<owner>/github-mcp-http` with tags `X.Y.Z`, `X.Y`, `X`, and `latest`
   - Create a GitHub Release with auto-generated release notes

The workflow requires the default `GITHUB_TOKEN` — no extra secrets needed.

## Security notes

- Always prefer `GITHUB_PERSONAL_ACCESS_TOKEN_FILE` (Docker Secret) over passing the token as a plain env var in production.
- Use the minimal GitHub PAT scopes needed (`repo`, `read:packages`, `read:org` are common starting points).
- Add authentication (reverse proxy, firewall rules) in front of the container if the port is exposed beyond localhost.
- The image exposes `0.0.0.0:8080` by default — bind to `127.0.0.1` on single-host deployments: `-p 127.0.0.1:8080:8080`.
