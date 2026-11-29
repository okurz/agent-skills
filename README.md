# agent-skills

Personal skills for coding agents, in the [Agent Skills](https://agentskills.io/specification) layout: one
directory per skill with a `SKILL.md`.

## Layout

| Path | Purpose |
|---|---|
| `skills/<name>/SKILL.md` | one skill; frontmatter `name` equals the directory |
| `tools/check-internal-data.sh` | refuses secrets and internal hosts; run on every commit, CI runs it on pushes and PRs |
| `tools/allowed-public.txt` | internal-looking strings that are deliberately public, one literal plus reason per line |

The script accepts `--root <repository>` and reads that repository's own `tools/allowed-public.txt`, so another
repository can run the same patterns with its own exceptions.

Not vendored third-party skills: those are generated into `~/.agents/skills` from their own repositories.

## Use

The checkout is consumed through `~/.agents/skills`, the root opencode and pi both scan:

```
ln -sfn ~/local/agent-skills/skills ~/.agents/skills/okurz
```

`~/.agents/sync-vendor-skills.sh` pulls this checkout and the vendored upstreams in one run. opencode V1 reads
`~/.config/opencode-1/opencode/skills`, which links the same directory.

Elsewhere, install it as a pi package instead of linking: `pi install git:github.com/okurz/agent-skills`; the
`pi.skills` key in `package.json` points pi at `./skills`.

## Rules

- `skills/<name>/SKILL.md` needs `name` equal to the directory and a `description` starting with `Use` that
  names the triggering situations.
- Nothing internal becomes public: tokens, keys, private IPs, `/home/<user>` paths and internal hosts fail the
  check. Add a justified line to `tools/allowed-public.txt` instead of weakening a pattern.
- One topic per skill; procedures that belong to a repository stay in that repository.
