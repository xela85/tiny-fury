#!/usr/bin/env bash
# Web build in build/web: index.* (title, map, first world) + one world_<id>.pck
# per other world (downloaded in the background by the WorldPacks autoload).
# Usage: tools/web_export.sh        (needs the web export template installed)
set -euo pipefail
GODOT="${GODOT:-$HOME/godot/godot}"
cd "$(dirname "$0")/.."
mkdir -p build/web
touch build/.gdignore
rm -f build/web/*.pck
"$GODOT" --headless --path . --export-release "Web" build/web/index.html 2>&1 | tee build/export.log
test -s build/web/index.wasm && test -s build/web/index.pck
for id in $(grep -oP '^name="Pack \K\w+' export_presets.cfg); do
	"$GODOT" --headless --path . --export-pack "Pack $id" "build/web/world_$id.pck" 2>&1 | tee -a build/export.log
	test -s "build/web/world_$id.pck"
done
ls -la build/web
