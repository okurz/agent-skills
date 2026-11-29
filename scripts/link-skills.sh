#!/usr/bin/env bash
# Dev-only installer for this machine, not a supported installer: it links the
# skills of this checkout into the directories the harnesses scan, so a
# `git pull` is the whole update.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
AGENTS_ROOT="$HOME/.agents/skills"
V1_ROOT="$HOME/.config/opencode-1/opencode/skills"
CONFIG_SKILL="$HOME/.config/opencode/skills/customize-opencode"

# opencode V2 and pi scan ~/.agents/skills recursively, so one directory link
# covers every skill here.
mkdir -p "$AGENTS_ROOT"
ln -sfn "$REPO/skills" "$AGENTS_ROOT/okurz"

# customize-opencode documents the configuration repository and stays with it.
if [ -d "$CONFIG_SKILL" ]; then
	ln -sfn "$CONFIG_SKILL" "$AGENTS_ROOT/customize-opencode"
fi

# opencode V1 scans one level, so it gets a flat link per skill.
if [ -d "$V1_ROOT" ]; then
	find "$V1_ROOT" -maxdepth 1 -type l ! -exec test -e {} \; -delete
	for skill in "$REPO"/skills/*/; do
		ln -sfn "${skill%/}" "$V1_ROOT/$(basename "${skill%/}")"
	done
	[ -d "$CONFIG_SKILL" ] && ln -sfn "$CONFIG_SKILL" "$V1_ROOT/customize-opencode"
fi

printf 'linked %s into %s%s\n' "$REPO/skills" "$AGENTS_ROOT" "${V1_ROOT:+ and $V1_ROOT}"
