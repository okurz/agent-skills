# agent-skills

Skills my agents load on demand, in the [Agent Skills](https://agentskills.io/specification) layout. Harness
configuration is not here: it stays in [okurz/opencode-config](https://github.com/okurz/opencode-config).

## Skills

| Skill | Use when |
|---|---|
| [bevy-game](skills/bevy-game/SKILL.md) | a Rust/Bevy 3D game, its effects, UI, audio or trailer is built or verified |
| [project-expose-video](skills/project-expose-video/SKILL.md) | a Slack exposé, announcement screenshots or demo/trailer video is created or delivered |
| [branch-triage](skills/branch-triage/SKILL.md) | local branches or open pull requests need triage |
| [circleci-analysis](skills/circleci-analysis/SKILL.md) | a GitHub PR check is a CircleCI job and its failure log or cause is needed |
| [code-review](skills/code-review/SKILL.md) | review comments, reviewer feedback or a pre-push review are addressed |
| [colgrep](skills/colgrep/SKILL.md) | a behaviour has to be located, or semantic code search with colgrep |
| [git-workflow](skills/git-workflow/SKILL.md) | committing, amending, squashing, rebasing, resolving conflicts, writing commit messages |
| [gitlab-review](skills/gitlab-review/SKILL.md) | GitLab merge requests are inspected, triaged or approved |
| [hackweek](skills/hackweek/SKILL.md) | Hack Week project pages are read, drafted or formatted |
| [leap-sync](skills/leap-sync/SKILL.md) | Leap packages are synced from Factory or OBS build dependencies fail |
| [obs-authentication](skills/obs-authentication/SKILL.md) | osc credentials, keyring/SSH auth or wrong-account requests are handled |
| [obs-github-package](skills/obs-github-package/SKILL.md) | a GitHub project is packaged in OBS or OBS builds are wired to GitHub pushes |
| [obs-package-updates](skills/obs-package-updates/SKILL.md) | package updates are submitted to openSUSE OBS Factory, Leap or Backports |
| [openqa-llm-investigate](skills/openqa-llm-investigate/SKILL.md) | prompts, verdicts or classification of openqa-llm-investigate change |
| [openqa-log-analysis](skills/openqa-log-analysis/SKILL.md) | openQA job logs are read or a failed openQA test is diagnosed |
| [openqa-svirt](skills/openqa-svirt/SKILL.md) | the svirt/VMWare backend, VMFS images or ESXi worker caches change |
| [perl-dev](skills/perl-dev/SKILL.md) | Perl or Mojolicious code is written, refactored or tested |
| [pr-followup](skills/pr-followup/SKILL.md) | an open pull request is followed up in the same session |
| [python-dev](skills/python-dev/SKILL.md) | Python code is written, refactored or tested |
| [redmine](skills/redmine/SKILL.md) | Redmine tickets are read, created or updated |
| [review-analysis](skills/review-analysis/SKILL.md) | review comments are classified or recurring review feedback becomes durable prevention |
| [rpm-packaging](skills/rpm-packaging/SKILL.md) | specs, OBS build dependencies or native-extension link errors are handled |
| [security-update-workflow](skills/security-update-workflow/SKILL.md) | a CVE/VUL RPM update spans openSUSE and SUSE channels |
| [slack-handoff](skills/slack-handoff/SKILL.md) | a Slack thread is handed off to become a plan or ticket |
| [testing](skills/testing/SKILL.md) | tests, coverage, lint or type-check run before completion |
| [video-download](skills/video-download/SKILL.md) | a Vimeo review link or a login-required video has to be fetched |

## Layout

| Path | Purpose |
|---|---|
| `skills/<name>/SKILL.md` | one skill; frontmatter `name` equals the directory |
| `scripts/check-skills.py` | the invariants above, enforced in CI |
| `scripts/check-tasks.py` | plan files elsewhere: name, lifecycle directory, `Status:`, `## Approvals`, `## Gates`, `## Session starter`, blocked sections |
| `scripts/check-internal-data.sh` | refuses secrets and internal hosts; `--root <repo>` checks another checkout |
| `scripts/allowed-public.txt` | internal-looking strings that are deliberately public, one literal plus reason per line; `--root` reads that repository's `scripts/` or `tools/` copy |
| `scripts/review.sh` | runs a fresh reviewer session over a diff in a scratch worktree and prints one JSON finding per line; `--fail-on` gates the exit code |
| `scripts/review-verdict.py` | the validation behind `review.sh`: drops findings without a location in the diff and assigns the exit code |
| `scripts/test.sh` | runs `tests/`, which drives each script against a fixture repository; in CI |
| `scripts/link-skills.sh` | dev-only installer for this machine: links the skills into `~/.agents/skills` and opencode V1 |
| `scripts/sync-vendor-skills.sh` | pulls this checkout and the vendored upstreams, then re-links |
| `vendor-passlist.txt` | which upstream skills are copied into `~/.agents/skills`, `<repo>:<path>` per line |
| `SCOPE.md`, `.out-of-scope/` | what belongs here, and what was rejected with the reason |

## Install

Any harness, with the [`skills`](https://skills.sh) installer (Node 22.20 or newer):

```sh
npx skills add okurz/agent-skills -g                             # pick skills and agents, global
npx skills add okurz/agent-skills -a opencode                    # into the current project
npx skills add okurz/agent-skills --skill git-workflow -a pi     # one skill only
```

`-g` installs into the agent's global directory (`~/.config/opencode/skills/` for opencode, `~/.agents/skills/`
for pi), without it into the current project's `.agents/skills/`. Update with `npx skills update`.

Manual, tracking this checkout: `~/.agents/skills` is the root opencode V2 and pi both scan, so one link is
enough:

```sh
ln -sfn ~/local/agent-skills/skills ~/.agents/skills/okurz
```

`scripts/link-skills.sh` creates that link, keeps the flat links opencode V1 needs, and drops dangling ones.
On a machine without the checkout, install it as a pi package instead:
`pi install git:github.com/okurz/agent-skills`.

Use one install method only: a second installed copy reports every skill name twice, and `npx skills add`
repoints the agent directories at its own pinned copy, so the checkout linked by hand stops being what the agent
reads.

Authoring rules are in [AGENTS.md](AGENTS.md). Both checks run on every push and pull request.
