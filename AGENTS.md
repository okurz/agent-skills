# agent-skills

Authoring rules for this repository. Harness configuration lives in
[okurz/opencode-config](https://github.com/okurz/opencode-config); this repository holds skills only.

## Adding or changing a skill

1. One topic per skill in `skills/<name>/SKILL.md`. The `name` equals the directory, and `description` starts with
   `Use` and names the situations that trigger it, because that line is the only routing input the model gets.
2. Nothing internal becomes public: no hostnames, tokens, private IPs or personal paths. A deliberate exception
   needs a literal plus a reason in `scripts/allowed-public.txt`, never a weakened pattern.
3. Link the skill from the README index, then run `scripts/check-skills.py` and `scripts/check-internal-data.sh`.
4. Procedures that belong to one repository stay in that repository's `AGENTS.md`. Vendored third-party skills stay
   generated: add the upstream to `vendor-passlist.txt` and run `scripts/sync-vendor-skills.sh`.
5. After adding, renaming or removing a skill run `scripts/link-skills.sh` so the harness directories follow, and
   restart opencode: it caches its skill list until the service restarts.

## Repository rules

- `SCOPE.md` decides whether a skill belongs here; `.out-of-scope/` holds a file per rejected direction with the
  reason, so it is not argued twice.
- Commit messages follow the `git-workflow` skill and `.gitlint` here: a conventional title is required, a
  body is not, and CI lints the pushed range.
- Both checks (`.github/workflows/`) gate `main`; a change that fails them is not merged by hand.
- Every script that gates the repository has a case in `tests/`; `scripts/test.sh` runs them and CI repeats it, so a
  detector that stops detecting fails instead of passing quietly.
- Plans are checked, not remembered: `scripts/check-tasks.py <plans-dir>` reads the plan contract of the
  global `AGENTS.md` and fails on a missing `Status:` line, section, or blocked gate.
