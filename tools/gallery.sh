#!/usr/bin/env bash
# Takes the standard gallery of in-game screenshots (title, world map, one shot per world)
# as small JPEGs in build/screenshots/. Used by CI on every PR and on main (README gallery).
# Needs a real renderer: run under xvfb on Linux. Rendered directly at 960x540 (4x fewer
# pixels than 1080p: software OpenGL on CI is ~4x faster; same look thanks to canvas_items stretch).
#   tools/gallery.sh            (GODOT=~/godot/godot by default)
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/godot/godot}"
OUT=build/screenshots
rm -rf "$OUT"
mkdir -p "$OUT"

# name|scene|frame[|right][|jump][|at=x,y] — all shots are taken in ONE Godot launch (faster on CI).
SHOTS=(
	"01_titre|res://scenes/ui/title.tscn|60"
	"02_carte|res://scenes/ui/world_map.tscn|60"
	"03_jungle|res://scenes/levels/jungle_1_1.tscn|150|right|jump"
	"04_volcan|res://scenes/levels/volcan_2_1.tscn|150|right|jump"
	"05_banquise|res://scenes/levels/banquise_3_1.tscn|150|right|jump"
	"06_plage|res://scenes/levels/plage_4_1.tscn|150|right|jump"
	"07_jardin|res://scenes/levels/jardin_7_1.tscn|150|right|jump"
	"08_bonbons|res://scenes/levels/bonbons_6_1.tscn|150|right|jump"
	"09_lune|res://scenes/levels/lune_8_1.tscn|150|right|jump"
	"10_musique|res://scenes/levels/musique_9_1.tscn|150|right|jump"
	"11_poney|res://scenes/levels/poney_10_1.tscn|150|right|jump"
	"12_nuages|res://scenes/levels/nuages_5_1.tscn|150|right|jump"
	"13_cirque|res://scenes/levels/cirque_11_1.tscn|150|right|jump"
	"14_horloge|res://scenes/levels/horloge_12_1.tscn|150|right|jump"
	"15_coucou|res://scenes/levels/horloge_12_1.tscn|96|at=2420,-2700"
	"16_menage|res://scenes/levels/menage_13_1.tscn|150|right|jump"
	"17_aspirosaure|res://scenes/levels/menage_13_1.tscn|420|at=13700,700"
)

# WORLDS=jungle,plage: only these worlds (plus title and map); empty or "all" = every shot.
args=()
for shot in "${SHOTS[@]}"; do
	scene="${shot#*|}"
	level="$(basename "${scene%%|*}" .tscn)"
	if [[ "$scene" == *scenes/levels/* && "${WORLDS:-all}" != "all" && ",$WORLDS," != *",${level%%_*},"* ]]; then
		continue
	fi
	args+=("--shot=$shot")
done
status=0
if ! xvfb-run -a "$GODOT" --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 60 -s res://tools/screenshot.gd -- \
	--jpg --width=960 "${args[@]}"; then
	echo "::warning::some screenshots failed"
	status=1
fi
ls -la "$OUT"
exit $status
