#!/usr/bin/env bash
set -uo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
review="$here/scripts/review.sh"
stub="$here/tests/fixtures/stub-harness.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail=0

repo="$work/repo"
mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.email test@example.org
git -C "$repo" config user.name Test
git -C "$repo" config commit.gpgsign false
printf 'def add(a, b):\n    return a + b\n' >"$repo/calc.py"
git -C "$repo" add -A
git -C "$repo" commit -qm "feat: add an addition helper"
printf 'def add(a, b):\n    return a - b\n' >"$repo/calc.py"
git -C "$repo" commit -qam "fix: return the sum"

pass() {
	printf 'ok   %s\n' "$1"
}

flunk() {
	printf 'FAIL %s: %s\n' "$1" "$2"
	fail=1
}

code=0
out=""
err=""
review_fixture() {
	local answer="$1"
	shift
	out="$work/out.txt"
	err="$work/err.txt"
	STUB_ANSWER="$answer" REVIEW_HARNESS="bash $stub" "$review" --repo "$repo" HEAD~1 "$@" >"$out" 2>"$err"
	code=$?
}

check() {
	local name="$1" want="$2"
	if [ "$code" -ne "$want" ]; then
		flunk "$name" "exited $code, want $want: $(head -2 "$err" | tr '\n' ' ')"
		return 1
	fi
	return 0
}

blocker='[{"file": "calc.py", "line": 2, "severity": "blocker", "claim": "subtracts instead of adding, so every caller gets the wrong result"}]'
should_fix='[{"file": "calc.py", "line": 2, "severity": "should-fix", "claim": "the change has no test, so a regression would pass"}]'
elsewhere='[{"file": "nope.py", "line": 1, "severity": "blocker", "claim": "a file that is not in this diff"}]'
beyond='[{"file": "calc.py", "line": 99, "severity": "blocker", "claim": "a line past the end of the file"}]'
unknown_severity='[{"file": "calc.py", "line": 2, "severity": "important", "claim": "a severity nobody defined"}]'
fenced='```json
[{"file": "calc.py", "line": 2, "severity": "blocker", "claim": "subtracts instead of adding"}]
```'

review_fixture '[]'
if check "clean answer exits 0" 0; then
	if [ -s "$out" ]; then flunk "clean answer prints nothing" "$(cat "$out")"; else pass "clean answer prints nothing"; fi
	if grep -q "0 findings" "$err"; then pass "clean answer is counted"; else flunk "clean answer is counted" "$(cat "$err")"; fi
fi

review_fixture "$blocker"
if check "a blocker fails the gate" 1; then
	if grep -q '"severity": "blocker"' "$out" && grep -q '"file": "calc.py"' "$out"; then
		pass "a blocker is reported as JSON with its location"
	else
		flunk "a blocker is reported as JSON with its location" "$(cat "$out")"
	fi
fi

review_fixture "$elsewhere"
if check "a finding outside the diff is dropped" 0; then
	if [ -s "$out" ]; then flunk "an undropped finding is printed" "$(cat "$out")"; else pass "a finding outside the diff is dropped"; fi
	if grep -q "dropped: nope.py is not in the diff" "$err"; then pass "the drop names the reason"; else flunk "the drop names the reason" "$(cat "$err")"; fi
fi

review_fixture "$beyond"
if check "a line past the end of the file is dropped" 0; then
	if grep -q "is outside the new file" "$err"; then pass "a line past the end of the file is dropped"; else flunk "a line past the end of the file is dropped" "$(cat "$err")"; fi
fi

review_fixture "$unknown_severity"
if check "an unknown severity is dropped" 0; then
	if grep -q "is not one of" "$err"; then pass "an unknown severity is dropped"; else flunk "an unknown severity is dropped" "$(cat "$err")"; fi
fi

review_fixture "$should_fix"
check "should-fix does not fail the default gate" 0 && pass "should-fix does not fail the default gate"

review_fixture "$should_fix" --fail-on should-fix
check "--fail-on should-fix tightens the gate" 1 && pass "--fail-on should-fix tightens the gate"

review_fixture "$blocker" --fail-on never
check "--fail-on never only reports" 0 && pass "--fail-on never only reports"

review_fixture "$fenced"
check "a fenced JSON block is understood" 1 && pass "a fenced JSON block is understood"

review_fixture "the change looks fine to me"
if check "prose without JSON exits 2" 2; then
	if grep -q "no JSON array" "$err"; then pass "prose explains the missing JSON"; else flunk "prose explains the missing JSON" "$(cat "$err")"; fi
fi

outfile="$work/findings.jsonl"
review_fixture "$blocker" --out "$outfile"
if check "--out writes the findings to a file" 1; then
	if [ -s "$outfile" ]; then pass "--out writes the findings"; else flunk "--out writes the findings" "file is empty"; fi
fi

git -C "$repo" worktree list >"$work/worktrees.txt"
if [ "$(wc -l <"$work/worktrees.txt")" -eq 1 ]; then pass "the scratch worktree is removed"; else flunk "the scratch worktree is removed" "$(cat "$work/worktrees.txt")"; fi

STUB_ANSWER="$blocker" REVIEW_HARNESS="bash $stub" STUB_EXIT=1 "$review" --repo "$repo" HEAD~1 >/dev/null 2>"$err"
code=$?
if [ "$code" -eq 2 ]; then pass "a failing reviewer exits 2"; else flunk "a failing reviewer exits 2" "exited $code"; fi

"$review" --repo "$repo" HEAD >/dev/null 2>"$err"
code=$?
if [ "$code" -eq 0 ] && grep -q "no diff" "$err"; then pass "an empty diff is not reviewed"; else flunk "an empty diff is not reviewed" "exited $code: $(cat "$err")"; fi

exit "$fail"
