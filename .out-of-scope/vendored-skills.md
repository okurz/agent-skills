# Committing vendored third-party skills

Copying the curated upstream skills into this repository would make it self-contained: one clone, no pull script,
no upstream clones in `~/.local/share/agent-skills`.

## Why not here

The copies are not mine: they carry their own licences, they change upstream without notice, and a committed copy
turns a `git pull` into a merge conflict. `vendor-passlist.txt` plus `scripts/sync-vendor-skills.sh` keeps them
regenerable and keeps the attribution upstream's problem.

## What would change it

Upstreams that disappear, or a licence change that makes regeneration impossible.
