#!/usr/bin/env bash
# Export the game and pack it for itch.io: build/netcreatures-itch.zip (index.html at the root).
set -euo pipefail
cd "$(dirname "$0")/.."
tools/export_web.sh
# These packs must never be published (see docs/credits.md).
if grep -aqE "assets/tilesets/extracted|CGS_|assets/art/placeholder" build/web/index.pck; then
  echo "ERROR: the export contains assets that cannot be published. Check exclude_filter in export_presets.cfg." >&2
  exit 1
fi
rm -f build/netcreatures-itch.zip
(cd build/web && python3 -c "
import pathlib, zipfile
with zipfile.ZipFile('../netcreatures-itch.zip', 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for f in sorted(pathlib.Path('.').iterdir()):
        if f.is_file() and f.suffix != '.import':
            z.write(f)
")
echo "Ready: build/netcreatures-itch.zip ($(du -h build/netcreatures-itch.zip | cut -f1))"
