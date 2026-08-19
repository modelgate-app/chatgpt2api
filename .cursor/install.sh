#!/usr/bin/env bash
# Idempotent Cloud Agent setup for chatgpt2api.
# Provisions the Python 3.13 backend (via uv) and builds the Next.js admin panel
# into web_dist so the FastAPI backend can serve it. Safe to run repeatedly.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

export PATH="$HOME/.local/bin:$PATH"

# 1. Ensure uv is installed (manages Python 3.13 pinned in .python-version).
if ! command -v uv >/dev/null 2>&1; then
  echo "[install] installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi
echo "[install] uv $(uv --version)"

# 2. Sync backend dependencies into .venv (downloads Python 3.13 if needed).
echo "[install] syncing backend dependencies"
uv sync

# 3. Install frontend dependencies and build the static admin panel.
echo "[install] installing frontend dependencies"
cd "$REPO_ROOT/web"
npm install

echo "[install] building admin panel (next export)"
NEXT_PUBLIC_APP_VERSION="$(cat "$REPO_ROOT/VERSION")" npm run build

# 4. Publish the static export where the backend serves it (see api/support.py).
echo "[install] publishing web_dist"
cd "$REPO_ROOT"
rm -rf web_dist
cp -r web/out web_dist

echo "[install] done"
