# Scope

This repository holds the skills I load into my agents every day. It is curated: nothing is added because it might
be useful.

## The bar

A skill earns its place when a real session showed an agent doing worse without it, and when the behaviour cannot
be composed from skills that already exist. Every skill is permanent maintenance surface: it has to stay in step
with the others, with the README index, with the internal-data check and with the harnesses that load it.

## Out of scope

- Harness configuration: providers, permissions, commands, sub-agents and the `customize-opencode` skill stay in
  `okurz/opencode-config`.
- Vendored third-party skills: generated from `vendor-passlist.txt`, never edited or committed here.
- Procedures tied to one project: they belong in that project's `AGENTS.md`.
- Private material: internal hosts, credentials and hand-written skills for internal systems are not published.

Rejected directions live in `.out-of-scope/`, one file per direction with the reason and what would change the
decision.
