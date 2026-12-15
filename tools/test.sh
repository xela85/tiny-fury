#!/usr/bin/env bash
# Quiet test run for agents: prints only failures, errors and the summary line
# (the full log has one line per test and wastes tokens). Exit code 1 on failure.
# Usage: tools/test.sh            (full log kept in build/test.log)
set -uo pipefail
GODOT="${GODOT:-$HOME/godot/godot}"
cd "$(dirname "$0")/.."
mkdir -p build
"$GODOT" --headless --path . --import > build/import.log 2>&1
"$GODOT" --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd > build/test.log 2>&1
status=$?
grep -hE "FAIL|SCRIPT ERROR|Parse Error" build/import.log build/test.log | head -40
grep -E "^[0-9]+ tests, [0-9]+ failed" build/test.log || echo "no summary line (crash?) - see build/test.log"
if [ $status -ne 0 ] || grep -qE "FAIL|SCRIPT ERROR|Parse Error" build/test.log build/import.log; then
	exit 1
fi
