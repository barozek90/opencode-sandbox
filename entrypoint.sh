#!/usr/bin/env bash
set -euo pipefail

# ── walidacja klucza API ──────────────────────────────────────────────────────
if [[ -z "${ANTHROPIC_API_KEY:-}" && \
      -z "${OPENAI_API_KEY:-}"    && \
      -z "${OPENROUTER_API_KEY:-}" ]]; then
    echo "BŁĄD: brak klucza API (ANTHROPIC_API_KEY / OPENAI_API_KEY / OPENROUTER_API_KEY)"
    exit 1
fi

# ── proxy ─────────────────────────────────────────────────────────────────────
if [[ -n "${HTTP_PROXY:-}" || -n "${HTTPS_PROXY:-}" ]]; then
    PROXY="${HTTPS_PROXY:-$HTTP_PROXY}"
    export http_proxy="$PROXY"
    export https_proxy="$PROXY"
    git config --global http.proxy  "$PROXY"
    git config --global https.proxy "$PROXY"
    npm config set proxy        "$PROXY" 2>/dev/null || true
    npm config set https-proxy  "$PROXY" 2>/dev/null || true
    echo "[sandbox] proxy: $PROXY"
fi

# ── SSH agent socket ──────────────────────────────────────────────────────────
if [[ -S "/run/ssh/agent.sock" ]]; then
    export SSH_AUTH_SOCK="/run/ssh/agent.sock"
    echo "[sandbox] SSH agent socket aktywny"
fi

# ── git identity ──────────────────────────────────────────────────────────────
[[ -n "${GIT_USER_NAME:-}"  ]] && git config --global user.name  "$GIT_USER_NAME"
[[ -n "${GIT_USER_EMAIL:-}" ]] && git config --global user.email "$GIT_USER_EMAIL"

# ── konfiguracja opencode ─────────────────────────────────────────────────────
OPENCODE_CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
mkdir -p "$OPENCODE_CFG_DIR"
if [[ ! -f "$OPENCODE_CFG_DIR/opencode.jsonc" ]]; then
    cp /home/agent/.config-sandbox/opencode.jsonc "$OPENCODE_CFG_DIR/opencode.jsonc"
fi

INSTRUCTIONS_SRC="/home/agent/.config-sandbox/instructions.md"
if [[ ! -f "$OPENCODE_CFG_DIR/instructions.md" ]]; then
    cp "$INSTRUCTIONS_SRC" "$OPENCODE_CFG_DIR/instructions.md"
fi
if [[ ! -f "/workspace/AGENTS.md" && ! -f "/workspace/CLAUDE.md" ]]; then
    cp "$INSTRUCTIONS_SRC" "/workspace/AGENTS.md"
fi
if [[ ! -f "/workspace/.opencodeignore" ]]; then
    cp /home/agent/.config-sandbox/.opencodeignore /workspace/.opencodeignore
fi

# ── sesje: upewnij się że storage jest dostępny i należy do nas ───────────────
OPENCODE_STORAGE="${XDG_DATA_HOME:-$HOME/.local/share}/opencode"
mkdir -p "$OPENCODE_STORAGE"

# Policz sesje (tr usuwa whitespace żeby [[  działało poprawnie)
SESSION_COUNT=0
if [[ -d "$OPENCODE_STORAGE/storage" ]]; then
    SESSION_COUNT=$(find "$OPENCODE_STORAGE/storage" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | wc -l | tr -d '[:space:]')
fi

echo "────────────────────────────────────────────────"
echo " OpenCode Sandbox gotowy"
echo " Workspace : /workspace"
if [[ "$SESSION_COUNT" -gt 0 ]]; then
    echo " Sesje     : $SESSION_COUNT zapisanych – /sessions lub --continue"
else
    echo " Sesje     : brak (nowa sesja)"
fi
echo "────────────────────────────────────────────────"

exec "$@"
