#!/usr/bin/env bash
set -eu

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
case "${1:-}" in
  api)
    cd "$root/backend"
    exec .venv/bin/dotenv -f .env.flutterwave-hosted run --override -- \
      .venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8002 --no-access-log
    ;;
  frontend)
    cd "$root/frontend"
    export VITE_API_BASE_URL=http://127.0.0.1:8002
    export VITE_DEMO_MODE=false
    exec npm run dev -- --host 127.0.0.1 --port 5173 --strictPort
    ;;
  *)
    echo "Usage: bash scripts/dev-flutterwave.sh {api|frontend}" >&2
    exit 2
    ;;
esac
