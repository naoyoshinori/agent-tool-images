#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?usage: smoke.sh <image>}"

echo "==> Checking user, UID/GID, workdir, /workspace, /mnt, /etc/agent-env.md, PATH, and absence of sudo"
docker run --rm "${IMAGE}" bash -lc '
set -euo pipefail
test "$(id -u)" = "1000"
test "$(id -g)" = "1000"
test "$(whoami)" = "agent"
test "${HOME}" = "/home/agent"
test "$(pwd)" = "/workspace"
test -d /workspace
test "$(stat -c %U:%G /workspace)" = "agent:agent"
test -d /mnt
test -d /home/agent/.local/bin
test -r /etc/agent-env.md
test "${AGENT_ENV_DOC}" = "/etc/agent-env.md"
test "${NPM_CONFIG_PREFIX}" = "/home/agent/.npm-global"
test "${VIRTUAL_ENV}" = "/opt/venv"
test "${PLAYWRIGHT_BROWSERS_PATH}" = "/opt/ms-playwright"
case ":${PATH}:" in
  *:/home/agent/.local/bin:*:/opt/venv/bin:*) ;;
  *) echo "ERROR: login PATH missing expected entries: ${PATH}" >&2; exit 1 ;;
esac
touch /workspace/.smoke-write && rm /workspace/.smoke-write
touch /mnt/.smoke-write && rm /mnt/.smoke-write
touch "${HOME}/.smoke-write" && rm "${HOME}/.smoke-write"
if command -v sudo >/dev/null 2>&1; then
  echo "ERROR: sudo must not be installed" >&2
  exit 1
fi
'

docker run --rm "${IMAGE}" bash -c '
set -euo pipefail
case ":${PATH}:" in
  *:/home/agent/.local/bin:*:/opt/venv/bin:*) ;;
  *) echo "ERROR: non-login PATH missing expected entries: ${PATH}" >&2; exit 1 ;;
esac
test "$(command -v python)" = "/opt/venv/bin/python"
test "$(command -v python3)" = "/opt/venv/bin/python3"
'

echo "==> Checking installed toolchain and Japanese font"
docker run --rm "${IMAGE}" bash -lc '
set -euo pipefail
for cmd in git gh rg fd jq node npm python python3 uv uvx tsc unzip zip sqlite3 less tree file patch wget curl zstd pdftotext pdftoppm; do
  command -v "$cmd" >/dev/null
done
dpkg -s fonts-ipafont-gothic >/dev/null
test -n "$(fc-list :lang=ja)"
'

echo "==> Checking Python utility packages and dependency integrity"
docker run --rm "${IMAGE}" bash -lc '
set -euo pipefail
pip check
python - <<"PY"
import bs4
import charset_normalizer
import docx
import lxml
import matplotlib
import matplotlib.pyplot
import openpyxl
import pandas
import pdfplumber
import PIL
import pptx
import pypdf
import reportlab
import yaml

print("Verified Python packages OK")
PY
'

echo "==> Checking Playwright Chromium launch as non-root agent"
docker run --rm "${IMAGE}" python - <<'PY'
from playwright.sync_api import sync_playwright

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page()
    page.goto("about:blank")
    assert page.url == "about:blank"
    browser.close()
print("Playwright Chromium launch OK")
PY

echo "==> Checking invalid AGENT_TOOLS fails fast"
if docker run --rm -e AGENT_TOOLS=invalid-tool-name "${IMAGE}" true 2>/dev/null; then
  echo "ERROR: Expected failure for invalid AGENT_TOOLS, but container exited 0" >&2
  exit 1
fi

if [[ -n "${SMOKE_INSTALL_TOOLS:-}" ]]; then
  echo "==> Testing startup tool installation: ${SMOKE_INSTALL_TOOLS}"
  docker run --rm -e AGENT_TOOLS="${SMOKE_INSTALL_TOOLS}" "${IMAGE}" bash -euo pipefail -c '
    IFS=", " read -r -a tools <<< "'"${SMOKE_INSTALL_TOOLS}"'"
    for t in "${tools[@]}"; do
      case "${t}" in
        antigravity) agy --version ;;
        claude-code) claude --version ;;
        codex)       codex --version ;;
        gemini-cli)  gemini --version ;;
        opencode)    opencode --version ;;
        all)
          agy --version
          claude --version
          codex --version
          gemini --version
          opencode --version
          ;;
      esac
    done
  '
fi

echo "All smoke checks passed for ${IMAGE}"
