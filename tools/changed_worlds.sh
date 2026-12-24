#!/usr/bin/env bash
# CI: which worlds this pull request touches (tools/changed_worlds.gd), as
# "worlds=all | none | jungle,plage". On main, and in any doubt: all.
#   tools/changed_worlds.sh                       "worlds=..."
#   tools/changed_worlds.sh jungle_1_1,plage_4_1  only the levels of that list
#                                                 to play: "worlds=jungle_1_1" or "worlds=none"
# In CI the checkout is the merge commit (fetch-depth 2): HEAD^1 = main.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/godot/godot}"
answer="worlds=all"
if [ "${GITHUB_EVENT_NAME:-pull_request}" = "pull_request" ]; then
	list="$(mktemp)"
	if git diff --name-only --no-renames HEAD^1 HEAD > "$list" && [ -s "$list" ]; then
		echo "Changed files:" >&2
		cat "$list" >&2
		found="$("$GODOT" --headless --path . -s res://tools/changed_worlds.gd -- "$list" 2>/dev/null | grep -E '^worlds=[a-z,]+$' | tail -1)"
		answer="${found:-worlds=all}"
	fi
fi
if [ -n "${1:-}" ] && [ "$answer" = "worlds=all" ]; then
	answer="worlds=$1"
elif [ -n "${1:-}" ] && [ "$answer" != "worlds=none" ]; then
	kept=""
	for level in ${1//,/ }; do
		[[ ",${answer#worlds=}," == *",${level%%_*},"* ]] && kept+="${kept:+,}$level"
	done
	answer="worlds=${kept:-none}"
fi
echo "$answer" >&2
echo "$answer"
