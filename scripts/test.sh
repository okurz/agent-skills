#!/usr/bin/env bash
set -uo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
fail=0
for test in "$here"/tests/*.sh; do
	printf '=== %s\n' "$(basename "$test")"
	GATE="$here/scripts/check-internal-data.sh" "$test" || fail=1
done
if [ "$fail" -ne 0 ]; then
	printf '\ntests failed\n' >&2
	exit 1
fi
printf '\ntests passed\n'
