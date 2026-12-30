#!/usr/bin/env bash
set -euo pipefail

# Ensure user-local directories exist even when /home/agent is mounted as a fresh volume.
mkdir -p \
    "${HOME}/.local/bin" \
    "${HOME}/.opencode/bin" \
    "${HOME}/.npm-global/bin"

install_tool() {
    local tool="$1"
    case "${tool}" in
        antigravity)
            if ! command -v agy >/dev/null 2>&1; then
                echo "[agent-entrypoint] Installing Antigravity CLI (agy)..." >&2
                local tmp_script
                tmp_script="$(mktemp /tmp/agy-install.XXXXXX.sh)"
                curl -fsSL -o "${tmp_script}" https://antigravity.google/cli/install.sh
                bash "${tmp_script}" --dir "${HOME}/.local/bin"
                rm -f "${tmp_script}"
            fi
            ;;
        claude-code)
            if ! command -v claude >/dev/null 2>&1; then
                echo "[agent-entrypoint] Installing Claude Code..." >&2
                curl -fsSL https://claude.ai/install.sh | bash
            fi
            ;;
        codex)
            if ! command -v codex >/dev/null 2>&1; then
                echo "[agent-entrypoint] Installing Codex CLI..." >&2
                curl -fsSL https://chatgpt.com/codex/install.sh | sh
            fi
            ;;
        gemini-cli)
            if ! command -v gemini >/dev/null 2>&1; then
                echo "[agent-entrypoint] Installing Gemini CLI..." >&2
                npm install -g @google/gemini-cli
            fi
            ;;
        opencode)
            if ! command -v opencode >/dev/null 2>&1; then
                echo "[agent-entrypoint] Installing OpenCode..." >&2
                curl -fsSL https://opencode.ai/v2/install | bash
            fi
            ;;
        "")
            ;;
        *)
            echo "[agent-entrypoint] Error: unknown tool '${tool}' in AGENT_TOOLS." >&2
            echo "[agent-entrypoint] Supported tools: antigravity, claude-code, codex, gemini-cli, opencode, all" >&2
            exit 1
            ;;
    esac
}

if [[ -n "${AGENT_TOOLS:-}" ]]; then
    raw_tools="${AGENT_TOOLS}"
    if [[ "${raw_tools}" == "all" ]]; then
        raw_tools="antigravity,claude-code,codex,gemini-cli,opencode"
    fi

    # Split on commas or whitespace
    IFS=', ' read -r -a tool_list <<< "${raw_tools}"
    for t in "${tool_list[@]}"; do
        [[ -z "${t}" ]] && continue
        install_tool "${t}"
    done
fi

exec "$@"
