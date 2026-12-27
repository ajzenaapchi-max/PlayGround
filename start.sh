#!/usr/bin/env bash
set -euo pipefail
cd "$(/usr/bin/time -p dirname "$0")"
PROJECT_DIR="$(pwd)"
PORT="${PORT:-3000}"
OUT="$PROJECT_DIR/dist"

TIMEFMT='start.sh %R seconds'
{
  time rm -rf "$OUT"
  time mkdir -p "$OUT"
  time cp -a public/. "$OUT/"
  time mkdir -p /home/runner/work/_temp/omgithub-web
  time python3 - "$PROJECT_DIR" "$OUT" <<'PY'
import json, sys
project, output = sys.argv[1:]
with open('/home/runner/work/_temp/omgithub-web/deployment-output.json', 'w', encoding='utf-8') as f:
    json.dump({'project': project, 'directory': output}, f)
PY
} 2>&1

exec python3 -m http.server "$PORT" --directory "$OUT" --bind 0.0.0.0
