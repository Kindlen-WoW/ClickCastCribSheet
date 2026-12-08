#!/bin/bash
# Build an installable zip: dist/ClickCastCribSheet-<version>.zip
# Unzip it into Interface/AddOns. Test files are left out.
set -euo pipefail
ADDON_DIR="$(cd "$(dirname "$0")/.." && pwd)"
python3 "$ADDON_DIR/tools/changelog.py" >&2 # per-release files; fails if the TOC and changelog disagree
VERSION="$(grep -m1 '^## Version:' "$ADDON_DIR/ClickCastCribSheet.toc" | awk '{print $3}')"
OUT="$ADDON_DIR/dist/ClickCastCribSheet-$VERSION.zip"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

mkdir -p "$STAGE/ClickCastCribSheet" "$ADDON_DIR/dist"
cp "$ADDON_DIR"/ClickCastCribSheet.toc "$ADDON_DIR"/*.lua "$ADDON_DIR"/README.md "$ADDON_DIR"/LICENSE "$STAGE/ClickCastCribSheet/"
cp -r "$ADDON_DIR"/media "$STAGE/ClickCastCribSheet/"
rm -f "$OUT"
(cd "$STAGE" && zip -rq "$OUT" ClickCastCribSheet)
echo "$OUT"
