# Harness configuration in this repository

Commands, sub-agents, prompt fragments, providers and the `customize-opencode` skill could live here so that one
clone configures everything.

## Why not here

Those files are specific to opencode and pi, they change when a harness changes, and `customize-opencode` documents
the configuration repository itself. Keeping the split also means this repository is consumable by any harness that
reads `~/.agents/skills`, with no harness code in it. The other half is `okurz/opencode-config`.

## What would change it

A second harness that needs the same non-skill resources, or the configuration repository growing content that is
about skills rather than about configuring opencode.
