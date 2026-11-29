#!/usr/bin/env bash
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"

usage() {
	cat <<'EOF'
usage: review.sh [<base>] [--repo <dir>] [--out <file>] [--fail-on blocker|should-fix|nit|never]

Reviews the commits between <base> and HEAD in a scratch worktree and prints one
JSON object per finding: {"file", "line", "severity", "claim"}. Findings without
a location inside the diff are dropped. Exit 1 when a finding reaches --fail-on
(default: blocker), 2 when the reviewer's answer carries no JSON.

REVIEW_HARNESS overrides the reviewer with a command that takes the prompt file
as its only argument; the harness is the session's model otherwise.
EOF
}

repo=""
out=""
fail_on="blocker"
base=""
while [ $# -gt 0 ]; do
	case "$1" in
		--repo) repo="${2:?--repo needs a directory}"; shift 2 ;;
		--out) out="${2:?--out needs a file}"; shift 2 ;;
		--fail-on) fail_on="${2:?--fail-on needs a severity}"; shift 2 ;;
		-h | --help) usage; exit 0 ;;
		-*) printf 'unknown argument: %s\n' "$1" >&2; exit 2 ;;
		*) base="$1"; shift ;;
	esac
done

if [ -z "$repo" ]; then
	repo="$(git rev-parse --show-toplevel)"
fi
repo="$(cd "$repo" && pwd)"

if [ -z "$base" ]; then
	for candidate in origin/main origin/master main master; do
		if git -C "$repo" rev-parse --verify --quiet "$candidate" >/dev/null; then
			base="$candidate"
			break
		fi
	done
fi
if [ -z "$base" ]; then
	printf 'no base branch found; pass one, e.g. review.sh origin/main\n' >&2
	exit 2
fi
if ! git -C "$repo" rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
	printf 'cannot resolve %s in %s\n' "$base" "$repo" >&2
	exit 2
fi

work="$(mktemp -d)"
tree="$work/tree"
cleanup() {
	git -C "$repo" worktree remove --force "$tree" >/dev/null 2>&1 || rm -rf "$tree"
	rm -rf "$work"
}
trap cleanup EXIT

changed="$work/changed.txt"
git -C "$repo" diff --name-only "$base...HEAD" >"$changed"
if [ ! -s "$changed" ]; then
	printf 'no diff between %s and HEAD in %s\n' "$base" "$repo" >&2
	exit 0
fi

git -C "$repo" diff --no-color --no-ext-diff "$base...HEAD" >"$work/diff.txt"
if [ "$(wc -c <"$work/diff.txt")" -gt 200000 ]; then
	head -c 200000 "$work/diff.txt" >"$work/diff-cut.txt"
	printf '\n[diff truncated at 200000 bytes]\n' >>"$work/diff-cut.txt"
	mv "$work/diff-cut.txt" "$work/diff.txt"
fi

git -C "$repo" worktree add --detach --quiet "$tree" HEAD

conventions=""
for candidate in AGENTS.md CONTRIBUTING.md; do
	if [ -f "$tree/$candidate" ]; then
		conventions="${conventions}$(printf '\n### %s\n\n' "$candidate")$(cat "$tree/$candidate")"
	fi
done

prompt="$work/prompt.md"
{
	printf 'Review the change below against the conventions of this repository.\n'
	printf 'Report only defects a maintainer would send back: a wrong behaviour, an uncovered edge case, a\n'
	printf 'missing test for changed logic, a claim the code does not support, duplicated logic, a resource\n'
	printf 'or exception handled wrongly. No praise, no summary, no suggestions about scope.\n\n'
	printf 'Answer with a JSON array and nothing else. One object per finding:\n'
	printf '{"file": "<path exactly as in the diff>", "line": <line in the new file>, "severity": '
	printf '"blocker|should-fix|nit", "claim": "<one sentence: the defect and its consequence>"}\n'
	printf 'Answer [] when you find nothing. Findings without a file and line are discarded, so cite them.\n'
	printf '\nBase: %s\nRepository: %s\n' "$base" "$(basename "$repo")"
	[ -n "$conventions" ] && printf '\nConventions:%s\n' "$conventions"
	printf '\nDiff:\n\n'
	cat "$work/diff.txt"
} >"$prompt"

instruction="Answer with the JSON array only."

harness_status=0
if [ -n "${REVIEW_HARNESS:-}" ]; then
	read -r -a harness <<<"$REVIEW_HARNESS"
	(cd "$tree" && "${harness[@]}" "$prompt") >"$work/answer.txt" 2>"$work/harness.err" || harness_status=$?
elif command -v pi >/dev/null 2>&1; then
	(cd "$tree" && pi -p --no-session -t read "@$prompt" "$instruction") >"$work/answer.txt" 2>"$work/harness.err" || harness_status=$?
elif command -v opencode >/dev/null 2>&1; then
	(cd "$tree" && opencode run --archived -f "$prompt" "$instruction") >"$work/answer.txt" 2>"$work/harness.err" || harness_status=$?
else
	printf 'no reviewer available: install pi or opencode, or set REVIEW_HARNESS\n' >&2
	exit 2
fi

if [ "$harness_status" -ne 0 ] || [ ! -s "$work/answer.txt" ]; then
	printf 'the reviewer failed (exit %s)\n' "$harness_status" >&2
	tail -5 "$work/harness.err" >&2 || true
	exit 2
fi

verdict=(--answer "$work/answer.txt" --tree "$tree" --changed "$changed" --fail-on "$fail_on")
[ -n "$out" ] && verdict+=(--out "$out")
status=0
python3 "$here/review-verdict.py" "${verdict[@]}" || status=$?
exit "$status"
