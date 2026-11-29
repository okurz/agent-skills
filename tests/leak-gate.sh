#!/usr/bin/env bash
set -uo pipefail

gate="${GATE:?run through scripts/test.sh}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail=0

suse="suse.de"
suse_com="suse.com"
kurznet="kurznet"
lan="lan"
internal="internal"
home="/home"

fixture() {
	local repo="$work/$1"
	mkdir -p "$repo"
	git -C "$repo" init -q
	printf '%b\n' "$2" >"$repo/fixture.txt"
	git -C "$repo" add -A
	printf '%s' "$repo"
}

pass() {
	printf 'ok   %s\n' "$1"
}

flunk() {
	printf 'FAIL %s: %s\n' "$1" "$2"
	fail=1
}

refuses() {
	local name="$1" content="$2" repo out
	repo="$(fixture "$name" "$content")"
	if out="$("$gate" --root "$repo" 2>&1)"; then
		flunk "$name" "accepted '$content'"
	elif [[ "$out" != *"internal or sensitive data:"* ]]; then
		flunk "$name" "refused without naming a finding"
	else
		pass "$name"
	fi
}

key_middle="OPENSSH"
pat_prefix="github_pat_"
pat_tail="11ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
short_tail="0123456789abcdefghij"
long_tail="0123456789abcdefghijklmnopqrstuvwxyz"
aws_tail="AKIA$(printf 'Q%.0s' {1..16})"
ip_ten="$(printf '%s.%s.%s.%s' 10 1 2 3)"
ip_home="$(printf '%s.%s.%s.%s' 192 168 7 9)"
ip_private="$(printf '%s.%s.%s.%s' 172 20 1 2)"
password_value="correcthorsebattery"
token_value="0123456789abcdef0123"

refuses "private key" "-----BEGIN $key_middle PRIVATE KEY-----\nbody\n-----END $key_middle PRIVATE KEY-----"
refuses "github fine-grained token" "url=https://$pat_prefix$pat_tail@example.org/repo"
refuses "github classic token" "ghp_${short_tail}abcdefghijklmnopqrstuvwxyz"
refuses "gitlab token" "glpat-${short_tail}abcdefghij"
refuses "slack token" "xoxb-${short_tail}abcdefghij"
refuses "aws access key" "$aws_tail"
refuses "openai style key" "sk-${long_tail}"
refuses "google api key" "AIza${long_tail}"
refuses "suse host" "worker at build.$suse"
refuses "suse com host" "mirror at download.$suse_com"
refuses "kurznet host" "gateway at proxy.$kurznet"
refuses "lan host" "nas at storage.$lan"
refuses "internal tld" "registry at docker.$internal"
refuses "rfc1918 ten range" "listen on $ip_ten"
refuses "rfc1918 home range" "listen on $ip_home"
refuses "rfc1918 private range" "listen on $ip_private"
refuses "home directory" "cache in $home/alice/.cache"
refuses "password assignment" "$(printf 'DB_PASSWORD=%s' "$password_value")"
refuses "token assignment" "$(printf 'api_token: %s' "$token_value")"
refuses "api key assignment" "$(printf 'apiKey = %s' "$token_value")"

repo="$(fixture allowlisted "worker at build.$suse")"
mkdir -p "$repo/scripts"
printf 'build.%s # documentation example\n' "$suse" >"$repo/scripts/allowed-public.txt"
if out="$("$gate" --root "$repo" 2>&1)"; then pass "allowlisted literal"; else flunk "allowlisted literal" "$out"; fi

repo="$(fixture allowlist-under-tools "worker at build.$suse")"
mkdir -p "$repo/tools"
printf 'build.%s # documentation example\n' "$suse" >"$repo/tools/allowed-public.txt"
if out="$("$gate" --root "$repo" 2>&1)"; then pass "allowlist under tools/"; else flunk "allowlist under tools/" "$out"; fi

repo="$(fixture unlisted-hit "worker at build.$suse")"
mkdir -p "$repo/scripts"
printf 'download.%s # another host\n' "$suse" >"$repo/scripts/allowed-public.txt"
if out="$("$gate" --root "$repo" 2>&1)"; then flunk "allowlist is not a blanket" "accepted an unlisted host"; else pass "allowlist is not a blanket"; fi

repo="$(fixture clean "The test suite covers the loader and the widget.")"
if out="$("$gate" --root "$repo" 2>&1)"; then pass "clean content"; else flunk "clean content" "$out"; fi

if "$gate" >/dev/null 2>&1; then pass "default root is this repository"; else flunk "default root is this repository" "refused the repository itself"; fi

"$gate" --nonsense >/dev/null 2>&1
code=$?
if [ "$code" -eq 2 ]; then pass "unknown argument exits 2"; else flunk "unknown argument exits 2" "exited $code"; fi

exit "$fail"
