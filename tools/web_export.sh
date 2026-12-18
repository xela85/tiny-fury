#!/usr/bin/env bash
# Web build in build/web: index.* holds the whole game (all worlds), loaded at startup.
# Usage: tools/web_export.sh        (needs the web export template installed)
set -euo pipefail
GODOT="${GODOT:-$HOME/godot/godot}"
cd "$(dirname "$0")/.."
mkdir -p build/web
touch build/.gdignore
rm -f build/web/*.pck
"$GODOT" --headless --path . --export-release "Web" build/web/index.html 2>&1 | tee build/export.log
test -s build/web/index.wasm && test -s build/web/index.pck
ls -la build/web
