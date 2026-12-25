#!/usr/bin/env bash
# CI only. Publishes build/screenshots/*.jpg to the orphan branch "screenshots":
#   tools/publish_screenshots.sh main      -> screenshots/main/   (README gallery)
#   tools/publish_screenshots.sh pr-<N>    -> screenshots/pr-<N>/ + one comment on PR N (updated in place)
# KEEP_OTHERS=1: the pictures already there and not taken again stay (only some worlds changed).
# The branch is rebuilt as a single commit each time, so the repo does not grow.
# Folders of the last KEEP_PRS PRs are kept (merged ones too: their comment
# keeps showing its pictures). Needs GH_TOKEN, GH_REPO, SHA (commit shown in the comment).
set -euo pipefail
TARGET="$1"
SRC="$(cd "$(dirname "$0")/.." && pwd)/build/screenshots"
BRANCH=screenshots
MARKER="<!-- tiny-fury-screenshots -->"
## PR folders kept on the branch (the newest ones), ~1 MB each.
KEEP_PRS=40
shopt -s nullglob
files=("$SRC"/*.jpg)
if [ ${#files[@]} -eq 0 ]; then
	echo "::warning::no screenshot to publish"
	exit 0
fi

WORK="$(mktemp -d)"
cd "$WORK"
git init -q
git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git remote add origin "https://x-access-token:${GH_TOKEN}@github.com/${GH_REPO}.git"

pushed=0
for attempt in 1 2 3 4 5; do
	git rm -rq --cached . 2>/dev/null || true
	find . -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
	lease=""
	if git fetch -q --depth=1 origin "$BRANCH" 2>/dev/null; then
		lease="$(git rev-parse FETCH_HEAD)"
		git archive FETCH_HEAD | tar -x
	fi
	[ -n "${KEEP_OTHERS:-}" ] || rm -rf "$TARGET"
	mkdir -p "$TARGET"
	cp "${files[@]}" "$TARGET/"
	# Merged / closed PRs keep their folder, so the screenshots in their
	# comment stay visible; only the oldest ones beyond KEEP_PRS are dropped.
	for dir in $(ls -d pr-* 2>/dev/null | sort -t- -k2 -n -r | tail -n +$((KEEP_PRS + 1))); do
		rm -rf "$dir"
	done
	printf '# Captures du jeu\nGénérées par la CI (`tools/gallery.sh`). `main/` = dernière version fusionnée (galerie du README), `pr-<N>/` = PR ouverte N.\nCette branche est réécrite à chaque publication : ne pas y travailler.\n' > README.md
	git checkout -q --orphan "tmp-$attempt"
	git add -A
	git commit -qm "Captures ${TARGET} (${SHA:0:7})"
	if git push -q --force-with-lease="${BRANCH}:${lease}" origin "HEAD:refs/heads/${BRANCH}"; then
		pushed=1
		break
	fi
	echo "push rejected (another run published at the same time), retry $attempt"
	sleep $((attempt * 3))
done
[ "$pushed" = 1 ] || { echo "::error::could not publish screenshots"; exit 1; }

case "$TARGET" in
pr-*) ;;
*) exit 0 ;;
esac

# One comment per PR, edited on each run.
PR="${TARGET#pr-}"
base="https://github.com/${GH_REPO}/blob/${BRANCH}/${TARGET}"
body="${MARKER}
### 📸 Captures du jeu (commit ${SHA:0:7})
| | |
|---|---|"
row=""
i=0
for f in "${files[@]}"; do
	name="$(basename "$f")"
	label="${name%.jpg}"
	label="${label#*_}"
	cell="**${label}**<br><img src=\"${base}/${name}?raw=true&v=${SHA:0:7}\" width=\"420\">"
	if [ $((i % 2)) -eq 0 ]; then row="| ${cell} |"; else body+=$'\n'"${row} ${cell} |"; row=""; fi
	i=$((i + 1))
done
[ -z "$row" ] || body+=$'\n'"${row}  |"
body+=$'\n\n'"_Mises à jour automatiquement à chaque push (\`tools/gallery.sh\`)._"

existing="$(gh api "repos/${GH_REPO}/issues/${PR}/comments?per_page=100" \
	--jq "[.[] | select(.body | startswith(\"${MARKER}\"))][0].id // empty")"
if [ -n "$existing" ]; then
	gh api -X PATCH "repos/${GH_REPO}/issues/comments/${existing}" -f body="$body" >/dev/null
else
	gh api -X POST "repos/${GH_REPO}/issues/${PR}/comments" -f body="$body" >/dev/null
fi
echo "PR #${PR} screenshot comment up to date"
