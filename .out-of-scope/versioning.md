# Versions, changesets and a changelog

Upstream bumps a version per release with changesets, a generated `CHANGELOG.md`, and a plugin manifest that has to
match the version.

## Why not here

Nothing is released: consumers are this checkout, a symlink and a git-installed pi package, all of which read
`main`. `git log` is the changelog, and the pi package version exists only because `package.json` requires a field.

## What would change it

Publishing to a registry where a consumer can pin a version, or installing the skills on a machine that cannot
track `main`.
