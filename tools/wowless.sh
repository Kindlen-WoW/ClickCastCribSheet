#!/bin/bash
# Run ClickCastCribSheet and its tests in wowless (a fake, headless WoW client).
# Usage: tools/wowless.sh [product]   (default: wow_anniversary)
# Needs: Docker, wowless cloned at ../wowless (or set WOWLESS_DIR), image built with:
#   docker build -t wowless -f ../wowless/.devcontainer/Dockerfile ../wowless
set -euo pipefail
PRODUCT="${1:-wow_anniversary}"
ADDON_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WOWLESS_DIR="${WOWLESS_DIR:-$(cd "$ADDON_DIR/.." && pwd)/wowless}"
LOG="$ADDON_DIR/tools/wowless-$PRODUCT.log"

docker run --rm -u "$(id -u)" \
  -v "$WOWLESS_DIR:/workspaces/wowless" \
  -v "$ADDON_DIR:/addons/ClickCastCribSheet:ro" \
  -v "$ADDON_DIR/tests/ClickCastCribSheet_Tests:/addons/ClickCastCribSheet_Tests:ro" \
  -w /workspaces/wowless wowless \
  bash -c "bin/run.sh $PRODUCT -l 1 \
    --addondir /addons/ClickCastCribSheet \
    --addondir /addons/ClickCastCribSheet_Tests" > "$LOG" 2>&1 || true

echo "Log: $LOG"
FAILED=0
echo "--- Tests ---"
grep -o "CCC-TEST .*" "$LOG" || { echo "No test output. The tests did not run."; FAILED=1; }
grep -q "CCC-TEST FAIL" "$LOG" && FAILED=1
grep -q "CCC-TEST DONE" "$LOG" || FAILED=1
echo "--- Errors in addon files ---"
if grep -n 'addons[\\/]ClickCastCribSheet[^ ]*\.lua' "$LOG" | grep -v "CCC-TEST"; then FAILED=1; else echo "None found."; fi

if [ "$FAILED" = 1 ]; then echo "RESULT: FAIL"; exit 1; else echo "RESULT: PASS"; fi
