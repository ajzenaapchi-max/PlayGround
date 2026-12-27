#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$PROJECT_DIR"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL to capture.}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR to the evidence output directory.}"
RUNTIME_DIR="${RUNTIME_DIR:-/home/runner/work/_temp/omgithub-runtime}"
CAPTURE_HELPER="$RUNTIME_DIR/scripts/default-capture.mjs"

if [[ ! -f "$CAPTURE_HELPER" ]]; then
  echo "Capture helper not found: $CAPTURE_HELPER" >&2
  exit 1
fi
/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
echo "Capturing exact URL: $CAPTURE_URL"
# The helper launches and closes its own Chromium instance, waits for page load,
# visible content and fonts, then writes final-desktop.png and final-mobile.png.
# It returns 75 for transient browser/navigation failures and 1 for page defects.
exec /usr/bin/time -p node "$CAPTURE_HELPER"
