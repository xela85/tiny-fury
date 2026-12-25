#!/usr/bin/env bash
# CI, on a push to main: were these exact files already checked in their pull
# request? Prints "run=<id of that pull request's CI run>" when they were, so
# that the site is published at once with the build made there. Prints "run="
# in any doubt (direct push, main moved meanwhile, a check missing or red):
# the whole CI then runs again on main.
# Also prints "shots=copy" (the pictures taken there are the ones of main too),
# "shots=none" (nothing visible changed) or "shots=" (take them again).
# Usage: GH_REPO=owner/name tools/ci_already_checked.sh <commit of main>
set -uo pipefail
sha="$1"
repo="$GH_REPO"
# Jobs that must be green (number of jobs whose name starts with it).
required=("test 1" "playtest 1" "frame-budget 3" "web-export 1")

no() { echo "Full CI: $1" >&2; echo "run="; exit 0; }

# GitHub can take a few seconds to link the commit to its pull request.
head=""
for wait in 0 3 5; do
	sleep "$wait"
	head=$(gh api "repos/$repo/commits/$sha/pulls" --jq "[.[] | select(.merge_commit_sha == \"$sha\" and .merged_at != null and .base.ref == \"main\" and .head.repo.full_name == \"$repo\")][0].head.sha // empty") || head=""
	[ -n "$head" ] && break
done
[ -n "$head" ] || no "no merged pull request for $sha"

run=$(gh api "repos/$repo/actions/workflows/ci.yml/runs?event=pull_request&head_sha=$head&per_page=1" --jq '.workflow_runs[0].id // empty') || run=""
[ -n "$run" ] || no "no CI run for $head"
jobs=$(gh api "repos/$repo/actions/runs/$run/jobs?per_page=100" --jq '.jobs[] | select(.conclusion == "success") | .name') || no "cannot read run $run"
for need in "${required[@]}"; do
	read -r name count <<<"$need"
	[ "$(grep -cE "^$name( \(|\$)" <<<"$jobs")" -ge "$count" ] || no "$name is not green in run $run"
done
# Same git tree = the very same files, byte for byte. The run says which tree
# it built (head merged with main at that time) in the name of an artifact.
tree=$(gh api "repos/$repo/git/commits/$sha" --jq .tree.sha) || no "cannot read $sha"
[ -n "$tree" ] || no "cannot read $sha"
artifacts=$(gh api "repos/$repo/actions/runs/$run/artifacts?per_page=100" --jq '.artifacts[] | select(.expired | not) | .name') || no "cannot list the artifacts of run $run"
grep -qx "tree-$tree" <<<"$artifacts" || no "main has other files than the ones checked in run $run"
grep -qx "TinyFury-web" <<<"$artifacts" || no "the web build of run $run is gone"
echo "Already checked in run $run" >&2
echo "run=$run"
if grep -qx "screenshots" <<<"$jobs"; then
	grep -qx "screenshots" <<<"$artifacts" && echo "shots=copy" || echo "shots=none"
fi
