#!/usr/bin/env bash
# Refresh the vendored upstream skills and this checkout into the directories
# opencode and pi scan. Vendored skills are generated, never edited here.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
VROOT="$HOME/.local/share/agent-skills"
DEST="$HOME/.agents/skills"
CMDS="$HOME/.config/opencode/commands"
PASSLIST="$REPO/vendor-passlist.txt"

for repo in mattpocock addyosmani openQA-skill; do
	git -C "$VROOT/$repo" pull --ff-only
done
git -C "$REPO" pull --ff-only

mkdir -p "$DEST"
listed=""
while IFS= read -r entry; do
	[ -z "$entry" ] && continue
	repo="${entry%%:*}"
	sub="${entry#*:}"
	name="$(basename "$sub")"
	listed="$listed $name"
	rm -rf "$DEST/$name"
	cp -rL "$VROOT/$repo/skills/$sub" "$DEST/$name"
	[ -d "$VROOT/$repo/references" ] && ln -sfn "$VROOT/$repo/references" "$DEST/$name/references"
done <"$PASSLIST"

for f in "$VROOT"/addyosmani/.claude/commands/*.md; do
	name="$(basename "$f" .md)"
	case "$name" in
	ship | webperf) continue ;;
	esac
	sed 's/agent-skills://g' "$f" >"$CMDS/addy-$name.md"
done

"$REPO/scripts/link-skills.sh"

# An unlisted directory is left alone, because it may be a private hand-written
# skill, but it is named so a skill dropped from the passlist cannot silently
# keep loading.
for dir in "$DEST"/*/; do
	name="$(basename "${dir%/}")"
	case " $listed " in *" $name "*) continue ;; esac
	[ -L "${dir%/}" ] && continue
	printf 'unmanaged skill directory: %s\n' "$DEST/$name"
done
