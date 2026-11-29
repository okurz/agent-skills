#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

patterns=(
	'-----BEGIN [A-Z ]*PRIVATE KEY-----'
	'github_pat_[A-Za-z0-9_]{20,}'
	'gh[pousr]_[A-Za-z0-9]{20,}'
	'glpat-[A-Za-z0-9_-]{20,}'
	'xox[baprs]-[A-Za-z0-9-]{10,}'
	'AKIA[0-9A-Z]{16}'
	'sk-[A-Za-z0-9]{24,}'
	'AIza[0-9A-Za-z_-]{30,}'
	'[A-Za-z0-9.-]+\.suse\.(de|com)'
	'[A-Za-z0-9.-]+\.(kurznet|lan|internal)\b'
	'\b10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\b'
	'\b192\.168\.[0-9]{1,3}\.[0-9]{1,3}\b'
	'\b172\.(1[6-9]|2[0-9]|3[01])\.[0-9]{1,3}\.[0-9]{1,3}\b'
	'/home/[a-z]+'
	'(api[_-]?key|token|password|passwd|secret)[[:space:]]*[:=][[:space:]]*[A-Za-z0-9/+_-]{8,}'
)

allowed=()
if [ -f tools/allowed-public.txt ]; then
	while IFS= read -r line; do
		line="${line%%#*}"
		line="$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
		[ -z "$line" ] && continue
		allowed+=("$line")
	done <tools/allowed-public.txt
fi

fail=0
for pattern in "${patterns[@]}"; do
	while IFS= read -r hit; do
		for entry in "${allowed[@]}"; do
			case "$hit" in *"$entry"*) continue 2 ;; esac
		done
		printf 'internal or sensitive data: %s\n' "$hit"
		fail=1
	done < <(git grep -nIE -e "$pattern" -- . ':!tools/allowed-public.txt' || true)
done

if [ "$fail" -ne 0 ]; then
	printf '\nRefused. Remove the data, or allowlist a deliberately public literal in tools/allowed-public.txt.\n' >&2
	exit 1
fi
printf 'no internal or sensitive data found\n'
