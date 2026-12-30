# agent-tool-images

Multi-arch (`linux/amd64`, `linux/arm64`) shared base container image (`naoyoshinori/agent-tools:latest`) for running AI coding agent CLIs with Docker Compose.

## Highlights

- **Single shared base image**: Node.js 26 (`node:26-trixie-slim`, digest-pinned), Python `/opt/venv` with document/data libraries, `uv`/`uvx`, Playwright Chromium, Japanese fonts (`fonts-ipafont-gothic`), GitHub CLI (`gh`), and core CLI utilities (`rg`, `fd`, `jq`, `sqlite3`, `poppler-utils`, etc.).
- **First-run official CLI installers**: Set `AGENT_TOOLS` to install only the CLIs you need on first startup. Subsequent restarts reuse the persisted `/home/agent` volume immediately.
- **Non-root & self-update ready**: Runs as `agent` (UID/GID `1000`, no `sudo`) with user-writable `/home/agent` (`~/.local/bin`, `~/.opencode/bin`, `~/.npm-global`) so each CLI can self-update cleanly.
- **In-container environment guide**: Bundled at `/etc/agent-env.md` (`$AGENT_ENV_DOC`) so AI agents can inspect available runtimes, libraries, and constraints directly.

## Supported `AGENT_TOOLS`

Pass a comma-separated list or `all`. When unset or empty, the container starts immediately as a plain base environment.

| Value | Command | Official install method |
|---|---|---|
| `antigravity` | `agy` | `https://antigravity.google/cli/install.sh` (`--dir ~/.local/bin`) |
| `claude-code` | `claude` | `curl -fsSL https://claude.ai/install.sh \| bash` |
| `codex` | `codex` | `curl -fsSL https://chatgpt.com/codex/install.sh \| sh` |
| `gemini-cli` | `gemini` | `npm install -g @google/gemini-cli` (`NPM_CONFIG_PREFIX=/home/agent/.npm-global`) |
| `opencode` | `opencode` | `curl -fsSL https://opencode.ai/v2/install \| bash` |

## Quick Start (Docker Compose)

Per-tool templates are available under `templates/`, and a multi-tool example is provided in `compose.example.yaml`:

```text
templates/
├── antigravity/compose.yaml
├── claude-code/compose.yaml
├── codex/compose.yaml
├── gemini-cli/compose.yaml
└── opencode/compose.yaml
```

For example, to run Claude Code:

```bash
cp templates/claude-code/compose.yaml compose.yaml
docker compose up -d
docker compose exec agent claude
```

Or use `compose.example.yaml` to run multiple tools in a single container:

```bash
cp compose.example.yaml compose.yaml
docker compose up -d
docker compose exec agent bash
```

- **Playwright Chromium**: Templates set `ipc: host` and `shm_size: "1gb"` for reliable headless browser execution.
- **Agent environment doc**: Reference `/etc/agent-env.md` in `CLAUDE.md`, `AGENTS.md`, or `GEMINI.md` so the agent knows which tools and Python packages are preinstalled.

## Volumes & Operations

The templates separate host files from container-managed tool state:

- **`/home/agent` (shared fixed-name Docker volume `agent-home`)**: Persists installed CLIs, self-updates, and login credentials across container restarts, image upgrades, and multiple projects on the same machine, while avoiding host UID/GID and permission issues.
- **`/workspace` (host bind mount)**: Mounts your project directory so you can edit and commit files directly from the host. The container runs as `agent` (UID/GID `1000`), which matches macOS (Docker Desktop / OrbStack) and standard Linux/WSL2 users out of the box.

Common day-to-day commands:

```bash
# Stop the container while keeping shared CLIs and login sessions
docker compose down

# Upgrade the base image while keeping installed CLIs and login sessions
docker compose pull && docker compose up -d

# Reset the shared agent-home volume across all projects (stop other containers first; keeps host ./workspace untouched)
docker compose down && docker volume rm agent-home && docker compose up -d
```

## Authentication

### API keys (recommended for headless / non-interactive use)

Pass API keys via `.env` or `compose.yaml` environment variables—no browser login is required and credentials survive `docker compose down -v`:

- **Claude Code**: `ANTHROPIC_API_KEY`
- **Codex**: `OPENAI_API_KEY`
- **Gemini CLI / Antigravity**: `GEMINI_API_KEY`
- **GitHub CLI (`gh`)**: `GH_TOKEN`

### OAuth / Subscription login

Because the container does not open a host browser, authenticate once on first run:

1. Start the CLI with `docker compose exec agent <cli>` and copy the login URL (or device code) printed in the terminal.
2. Open the URL in your host browser, sign in, and paste the verification code back into the container terminal.
3. Credentials are stored under `/home/agent` (e.g. `~/.claude/`, `~/.codex/`, `~/.gemini/`, `~/.config/gh/`) inside the named volume, so subsequent restarts and base image updates do not require logging in again.

For headless/device-code flows when a tool defaults to a `localhost` callback, use the CLI's headless option (such as `agy login --no-browser`, `codex login --device-auth`, `claude setup-token`, or `gh auth login`).

## Tagging & Release Policy

| Trigger | Published Docker Hub tags |
|---|---|
| `pull_request` to `main` | None (build & smoke test only) |
| `push` to `main` | `:latest`, `:sha-<short7>` |
| Git tag `vX.Y.Z` (e.g. `v1.0.0`) | `:X.Y.Z`, `:X.Y`, `:X`, `:latest` |
| `workflow_dispatch` (with `version`) | `:X.Y.Z`, `:X.Y`, `:X`, `:latest` |

To cut a versioned release:

```bash
git tag v1.0.0
git push origin v1.0.0
```

## CI/CD (GitHub Actions)

Required repository configuration:

- **Variable**: `DOCKER_IMAGE_REGISTRY` (set to `docker.io` for Docker Hub)
- **Secrets**: `DOCKER_REGISTRY_USER`, `DOCKER_REGISTRY_PASSWORD`

Dependabot tracks the pinned base image digests in `Dockerfile` and GitHub Actions versions weekly.

## License

MIT — see [LICENSE](LICENSE).
