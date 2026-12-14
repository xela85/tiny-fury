#!/usr/bin/env bash
# Takes the standard gallery of in-game screenshots (title, world map, one shot per world)
# as small JPEGs in build/screenshots/. Used by CI on every PR and on main (README gallery).
# Needs a real renderer: run under xvfb on Linux.
#   tools/gallery.sh            (GODOT=~/godot/godot by default)
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/godot/godot}"
OUT=build/screenshots
rm -rf "$OUT"
mkdir -p "$OUT"

# name | scene | extra options
SHOTS=(
	"01_titre|res://scenes/ui/title.tscn|--frames=90"
	"02_carte|res://scenes/ui/world_map.tscn|--frames=90"
	"03_jungle|res://scenes/levels/jungle_1_1.tscn|--frames=240 --right --jump"
	"04_volcan|res://scenes/levels/volcan_2_1.tscn|--frames=240 --right --jump"
	"05_banquise|res://scenes/levels/banquise_3_1.tscn|--frames=240 --right --jump"
	"06_plage|res://scenes/levels/plage_4_1.tscn|--frames=240 --right --jump"
	"07_nuages|res://scenes/levels/nuages_5_1.tscn|--frames=240 --right --jump"
)

status=0
for shot in "${SHOTS[@]}"; do
	IFS='|' read -r name scene opts <<<"$shot"
	# shellcheck disable=SC2086
	if ! xvfb-run -a "$GODOT" --path . --rendering-driver opengl3 -s res://tools/screenshot.gd -- \
		--scene="$scene" --name="$name" --jpg --width=960 $opts; then
		echo "::warning::screenshot failed: $name"
		status=1
	fi
done
ls -la "$OUT"
exit $status
