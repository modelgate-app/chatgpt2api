#!/usr/bin/env bash
# Per-boot reconciliation for chatgpt2api.
# Cloud Agent pods boot from a prebuilt snapshot with a fresh git checkout, so
# gitignored runtime artifacts (.venv, web/node_modules, web_dist) are not
# guaranteed to persist and the install script is skipped. This script cheaply
# ensures those artifacts exist before the backend/web terminals start.
# It is idempotent: when everything is already present it finishes in seconds.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

export PATH="$HOME/.local/bin:$PATH"

# uv is installed by install.sh; reinstall only if the snapshot lost it.
if ! command -v uv >/dev/null 2>&1; then
  echo "[start] installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

# Backend virtualenv (fast no-op when already synced; uses uv cache otherwise).
echo "[start] ensuring backend dependencies"
uv sync

# Frontend dependencies (only when missing).
if [ ! -d "web/node_modules" ]; then
  echo "[start] installing frontend dependencies"
  (cd web && npm install)
fi

# Built admin panel served by the backend (only when missing).
if [ ! -f "web_dist/index.html" ]; then
  echo "[start] building admin panel"
  (cd web && NEXT_PUBLIC_APP_VERSION="$(cat "$REPO_ROOT/VERSION")" npm run build)
  rm -rf web_dist
  cp -r web/out web_dist
fi

echo "[start] ready"
