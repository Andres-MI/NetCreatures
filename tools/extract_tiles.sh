#!/usr/bin/env bash
# Extract the needed PNGs (unmodified) from the CreativaStudio packs into
# assets/tilesets/extracted/. License: tiles must not be modified; this is only extraction.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=assets/tilesets/extracted
mkdir -p "$OUT"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
unzip -oq assets/tilesets/CGS_Rural_FREE.zip -d "$TMP"
for f in CGS_Rural_A5 CGS_RuralB CGS_RuralCSpr CGS_Urban_A2; do
  cp "$TMP/CGS_Rural_FREE/TILESETS/$f.png" "$OUT/$f.png"
done
unzip -oq assets/tilesets/CGS_RU_HouseFree.zip 'img/tilesets/CGS_UrbanB.png' -d "$TMP"
cp "$TMP/img/tilesets/CGS_UrbanB.png" "$OUT/CGS_UrbanB.png"
echo "Extracted to $OUT"
