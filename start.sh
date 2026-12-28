#!/usr/bin/env bash
# One-command start (macOS / Linux). Creates a virtual env on first run, then serves API + website.
set -e
PYTHON_BIN="${PYTHON_BIN:-python3}"
if ! "$PYTHON_BIN" -c "import sys; raise SystemExit(0 if sys.version_info >= (3,11) else 1)"; then
  echo "ChargeMap AI requires Python 3.11+ for its saved ML model artifacts. Set PYTHON_BIN to a Python 3.11+ executable." >&2
  exit 1
fi
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
FRONTEND_DIR="$PROJECT_DIR/frontend"
# Rebuild the bundled website when source files are newer than the production build.
if command -v npm >/dev/null 2>&1; then
  if [ ! -f "$FRONTEND_DIR/dist/index.html" ] || [ "$(find "$FRONTEND_DIR/src" -type f -newer "$FRONTEND_DIR/dist/index.html" -print -quit)" ]; then
    echo "Building ChargeMap AI website..."
    cd "$FRONTEND_DIR"
    if [ ! -x node_modules/.bin/vite ]; then npm ci; fi
    npm run build
  fi
else
  echo "Node.js/npm not found. The existing website build will be served; install Node.js and run: cd frontend && npm ci && npm run build" >&2
fi
cd "$PROJECT_DIR/backend"
if [ ! -d venv ]; then "$PYTHON_BIN" -m venv venv; fi
source venv/bin/activate
pip install -q -r requirements.txt
echo "Open http://127.0.0.1:8000  (API docs: /docs)"
uvicorn app.main:app --port 8000
