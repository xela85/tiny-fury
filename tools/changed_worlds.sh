#!/usr/bin/env bash
# CI: which worlds this pull request touches (tools/changed_worlds.gd), as
# "worlds=all | none | jungle,plage". On main, and in any doubt: all.
#   tools/changed_worlds.sh                       "worlds=..."
#   tools/changed_worlds.sh jungle_1_1,plage_4_1  only the levels of that list
#                                                 to play: "worlds=jungle_1_1" or "worlds=none"
#   tools/changed_worlds.sh --pictures            the worlds that can LOOK different: sounds,
#                                                 tests, notes and tools do not count
#   tools/changed_worlds.sh --visible             same question in one second, without Godot:
#                                                 "visible=true" or "visible=false"
# In CI the checkout is the merge commit (fetch-depth 2): HEAD^1 = main.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/godot/godot}"
mode=""
case "${1:-}" in --pictures | --visible) mode="$1"; shift ;; esac
# Files that never show on a screenshot, except the tools that take them.
UNSEEN='^(docs|tests|tools|\.claude|\.github/workflows|assets/audio|scripts/audio)/|\.md$|^\.gitignore$'
CAMERA='^tools/(screenshot\.gd|gallery\.sh)$'
answer="worlds=all"
if [ "${GITHUB_EVENT_NAME:-pull_request}" = "pull_request" ]; then
	list="$(mktemp)"
	# A deleted file shows only through the files that used it, listed too.
	filter=""
	[ -z "$mode" ] || filter="--diff-filter=d"
	if git diff --name-only --no-renames $filter HEAD^1 HEAD > "$list" && [ -s "$list" ]; then
		echo "Changed files:" >&2
		cat "$list" >&2
		if [ -n "$mode" ]; then
			seen="$(mktemp)"
			{ grep -vE "$UNSEEN" "$list"; grep -E "$CAMERA" "$list"; } > "$seen"
			list="$seen"
		fi
		if [ "$mode" = "--visible" ] || [ ! -s "$list" ]; then
			[ -s "$list" ] && visible=true || visible=false
			[ "$mode" = "--visible" ] && echo "visible=$visible" || echo "worlds=none"
			exit 0
		fi
		found="$("$GODOT" --headless --path . -s res://tools/changed_worlds.gd -- "$list" 2>/dev/null | grep -E '^worlds=[a-z,]+$' | tail -1)"
		answer="${found:-worlds=all}"
	fi
fi
[ "$mode" != "--visible" ] || { echo "visible=true"; exit 0; }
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
