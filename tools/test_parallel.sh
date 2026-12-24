#!/usr/bin/env bash
# CI: the whole test suite, split between N Godot running at the same time.
#   tools/test_parallel.sh [3]   -> prints every log one after the other, all in test.log; exit 1 if a part fails
# On a developer's machine prefer tools/test.sh.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/godot/godot}"
parts="${1:-3}"
logs="$(mktemp -d)"
pids=()
for i in $(seq "$parts"); do
	TEST_PART="$i/$parts" "$GODOT" --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd > "$logs/$i.log" 2>&1 &
	pids+=($!)
done
status=0
for pid in "${pids[@]}"; do
	wait "$pid" || status=1
done
cat "$logs"/*.log | tee test.log
[ "$(grep -cE '^[0-9]+ tests, 0 failed' test.log)" = "$parts" ] || status=1
exit $status
