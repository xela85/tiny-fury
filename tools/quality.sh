#!/usr/bin/env bash
# Quality loop measurements (see docs/QUALITY_LOOP.md).
#   tools/quality.sh bot [level]     bot playthrough metrics -> build/quality/bot.md
#   tools/quality.sh shots           one screenshot per world (start + middle) -> build/quality/shots/
#   tools/quality.sh all             both
set -uo pipefail
GODOT="${GODOT:-$HOME/godot/godot}"
cd "$(dirname "$0")/.."
mkdir -p build/quality/shots
LEVELS=(jungle volcan banquise plage jardin bonbons lune nuages)
SCENES=(jungle_1_1 volcan_2_1 banquise_3_1 plage_4_1 jardin_7_1 bonbons_6_1 lune_8_1 nuages_5_1)

bot() {
	local arg=()
	[ -n "${1:-}" ] && arg=(--level="$1")
	"$GODOT" --headless --path . -s res://tools/bot_run.gd -- "${arg[@]}" 2>&1 | grep '^BOT ' | sed 's/^BOT //' > build/quality/bot.jsonl
	python3 - <<'PY'
import json
rows=[json.loads(l) for l in open("build/quality/bot.jsonl")]
out=["| monde | fin | s | chutes | coups | sauts | étoiles | x max / longueur | bloqué à x | chutes à x |","|---|---|---|---|---|---|---|---|---|---|"]
for r in rows:
    out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |"%(r["level"],r["end"],r["seconds"],r["falls"],r["hits"],r["jumps"],r["stars"],"%s/%s"%(r.get("max_x","?"),r["length_px"]),r["stuck_at"] or "-",sorted(set(r["fall_at"])) or "-"))
open("build/quality/bot.md","w").write("\n".join(out)+"\n")
print("\n".join(out))
PY
}

shots() {
	for i in "${!LEVELS[@]}"; do
		for x in 0 5000; do
			xvfb-run -a "$GODOT" --path . --rendering-driver opengl3 -s res://tools/screenshot.gd -- \
				--scene="res://scenes/levels/${SCENES[$i]}.tscn" --frames=40 --start-x=$x \
				--prefix="${LEVELS[$i]}_x$x" >/dev/null 2>&1
		done
	done
	cp build/screenshots/*_x*_0040.png build/quality/shots/ 2>/dev/null
	ls build/quality/shots
}

case "${1:-all}" in
	bot) bot "${2:-}" ;;
	shots) shots ;;
	all) bot; shots ;;
esac
