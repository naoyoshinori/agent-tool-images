# Container Environment Reference (`/etc/agent-env.md`)

## User & Permissions

- You run as the non-root user `agent` (UID/GID `1000`, no `sudo`).
- System directories and `/opt/venv` are read-only; `/workspace`, `/mnt`, and `/home/agent` are writable.

## Working Directories

- `/workspace`: Default `WORKDIR` and host project mount point.
- `/home/agent`: Writable container home (persisted via Docker Compose volume).
- `/mnt`: Writable mount point for auxiliary host directories.

## Preinstalled Toolchain

- **CLI**: `git`, `gh`, `rg`, `fd`, `jq`, `sqlite3`, `unzip`, `zip`, `zstd`, `tree`, `file`, `patch`, `less`, `wget`, `curl`, `ssh`, `pdftotext` / `pdftoppm` (`poppler-utils`), `node`, `npm`, `tsc`, `python` / `python3`, `uv`, `uvx`.
- **Python (`/opt/venv`)**:
  - Office & PDF: `openpyxl`, `python-docx`, `python-pptx`, `pypdf`, `pdfplumber`, `reportlab`, `pillow`
  - Parsing & Data: `pyyaml`, `beautifulsoup4`, `lxml`, `charset-normalizer`, `pandas`, `matplotlib`
  - Browser & Fonts: `playwright` with Chromium (`PLAYWRIGHT_BROWSERS_PATH=/opt/ms-playwright`, non-root ready) and Japanese Gothic font (`fonts-ipafont-gothic`)
- **AI CLI Tools (`AGENT_TOOLS`)**: Requested tools (`antigravity`, `claude-code`, `codex`, `gemini-cli`, `opencode`, or `all`) are installed on first startup into `/home/agent` (already on `PATH`) and support in-place self-updates without `sudo`.

## Installing Additional Tools & Packages

Do not run `apt-get` or write to `/opt/venv`. Install extra tools under `$HOME` (`~/.local/bin` and `~/.npm-global/bin` are already on `PATH`):

```bash
# Project-local or scratch Python virtual environment
uv venv ~/venv && uv pip install --python ~/venv/bin/python <package>

# Standalone Python CLI tools (installed into ~/.local/bin)
uv tool install <tool>

# Global Node CLI tools (installed into ~/.npm-global)
npm install -g <package>
```
