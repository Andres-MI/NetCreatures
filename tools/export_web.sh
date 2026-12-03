#!/usr/bin/env bash
# Export the Web (no threads) build to build/web/ and optionally serve it.
# Usage: tools/export_web.sh [--serve]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
mkdir -p build/web
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
echo "Exported to build/web/index.html"
if [[ "${1:-}" == "--serve" ]]; then
  python3 -m http.server -d build/web 8000
fi
