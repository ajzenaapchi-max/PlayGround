#!/usr/bin/env bash
set -Eeuo pipefail

# Build (when this is a package project), publish the static-output location for
# the preview worker, and keep the HTTP server in the foreground for tmux.
PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
OPENCODE_WEB_DIR="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"

if [[ ! "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  echo "PORT must be an integer from 1 to 65535 (got: $PORT)." >&2
  exit 1
fi

if [[ -f package.json ]]; then
  if [[ ! -d node_modules ]]; then
    if [[ -f package-lock.json || -f npm-shrinkwrap.json ]]; then
      /usr/bin/time -p npm ci --no-audit --no-fund
    else
      /usr/bin/time -p npm install --no-audit --no-fund
    fi
  fi
  if /usr/bin/time -p node -e 'const p=require("./package.json"); process.exit(p.scripts?.build ? 0 : 1)'; then
    /usr/bin/time -p npm run build
  fi
fi

# Prefer built static output; plain static projects may serve their project root.
OUTPUT_DIR=""
for candidate in dist build out; do
  if [[ -f "$PROJECT_DIR/$candidate/index.html" ]]; then
    OUTPUT_DIR="$PROJECT_DIR/$candidate"
    break
  fi
done
if [[ -z "$OUTPUT_DIR" && -f "$PROJECT_DIR/index.html" ]]; then
  OUTPUT_DIR="$PROJECT_DIR"
fi
if [[ -z "$OUTPUT_DIR" ]]; then
  echo "No static index.html found. Add a supported package build or a static entry point before starting the preview." >&2
  exit 1
fi
OUTPUT_DIR="$(cd -- "$OUTPUT_DIR" && pwd -P)"
case "$OUTPUT_DIR/" in
  "$PROJECT_DIR/"*) ;;
  *) echo "Static output must remain inside $PROJECT_DIR (got $OUTPUT_DIR)." >&2; exit 1 ;;
esac

/usr/bin/time -p mkdir -p "$OPENCODE_WEB_DIR"
/usr/bin/time -p node -e 'const fs=require("node:fs"); fs.writeFileSync(process.argv[1], JSON.stringify({project:process.argv[2],directory:process.argv[3]}))' \
  "$OPENCODE_WEB_DIR/deployment-output.json" "$PROJECT_DIR" "$OUTPUT_DIR"

echo "Serving $OUTPUT_DIR on 0.0.0.0:$PORT"
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$OUTPUT_DIR"
