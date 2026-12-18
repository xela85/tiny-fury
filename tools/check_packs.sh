#!/usr/bin/env bash
# Checks that the web packs are complete: the bot plays each world (boss
# included) and every resource it loads must be in the first download or in
# that world's own pack. A miss is fixed in scripts/world_packs_data.gd (PINS).
# Usage: tools/check_packs.sh [world ...]     (4 worlds at a time)
set -uo pipefail
GODOT="${GODOT:-$HOME/godot/godot}"
cd "$(dirname "$0")/.."
mkdir -p build

if [ "${1:-}" = "--one" ]; then
	w="$2"
	"$GODOT" --headless --verbose --fixed-fps 120 --path . -s res://tools/bot_run.gd -- --boss --level="$w" > "build/verbose_$w.log" 2>&1
	python3 - "$w" <<'PY'
import re, sys
w = sys.argv[1]
owner = dict(l.rstrip("\n").split("\t") for l in open("build/owners.tsv"))
bad = set()
n = 0
for line in open(f"build/verbose_{w}.log", errors="replace"):
	m = re.match(r"Loading resource: (res://\S+)", line)
	if m:
		n += 1
		if owner.get(m.group(1), w) != w:
			bad.add(f"{m.group(1)} (pack {owner[m.group(1)]})")
print(f"{w}: {n} loads, {len(bad)} in another world's pack")
for b in sorted(bad):
	print("  MISSING", b)
sys.exit(1 if bad or n == 0 else 0)
PY
	exit $?
fi

"$GODOT" --headless --path . -s res://tools/dump_owners.gd > /dev/null 2>&1
WORLDS=("$@")
[ ${#WORLDS[@]} -eq 0 ] && WORLDS=($(grep -oP '^name="Pack \K\w+' export_presets.cfg) jungle)
printf '%s\n' "${WORLDS[@]}" | xargs -P 4 -I{} "$0" --one {}
