#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
while [ $# -gt 0 ]; do
	case "$1" in
		--root) root="$(cd "$2" && pwd)"; shift 2 ;;
		-h | --help)
			printf 'usage: %s [--root <repository>]\n' "$(basename "$0")"
			exit 0
			;;
		*)
			printf 'unknown argument: %s\n' "$1" >&2
			exit 2
			;;
	esac
done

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
allowlist=""
for candidate in "$root/scripts/allowed-public.txt" "$root/tools/allowed-public.txt"; do
	if [ -f "$candidate" ]; then
		allowlist="$candidate"
		break
	fi
done
if [ -n "$allowlist" ]; then
	while IFS= read -r line; do
		line="${line%%#*}"
		line="$(printf '%s' "$line" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
		[ -z "$line" ] && continue
		allowed+=("$line")
	done <"$allowlist"
fi

fail=0
for pattern in "${patterns[@]}"; do
	while IFS= read -r hit; do
		for entry in "${allowed[@]}"; do
			case "$hit" in *"$entry"*) continue 2 ;; esac
		done
		printf 'internal or sensitive data: %s\n' "$hit"
		fail=1
	done < <(git -C "$root" grep -nIEi -e "$pattern" -- . ':!scripts/allowed-public.txt' ':!tools/allowed-public.txt' || true)
done

if [ "$fail" -ne 0 ]; then
	printf '\nRefused. Remove the data, or allowlist a deliberately public literal in %s.\n' "${allowlist:-scripts/allowed-public.txt}" >&2
	exit 1
fi
printf 'no internal or sensitive data found in %s\n' "$root"
