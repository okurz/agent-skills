---
name: review-analysis
description: Use when PR review comments are classified or recurring review feedback is turned into durable prevention.
---

# Review analysis and prevention

Root-cause each review comment and prevent recurring classes instead of only fixing the instance.

## Root-cause and classify

For each comment:
- Classify as `lintable` | `repo-rule` | `global-rule` | `checklist` | `design` | `one-off`.
- If `~/.config/opencode/review-checklist.md` already covers it, note why pre-push review missed it (too vague, skipped, or missed by model).
- Search `~/.config/opencode/review-learnings.md` for prior occurrences of the same class.

## Prevention proposal

Only if the class occurred at least twice (including this one) or is security-related, propose the most automatic target that fits (merge or rewrite existing entries; never append for one-offs):
1. Repo linter/fixer/test (`tidy`, `perlcritic`, `eslint`, `xt/`, markdown check).
2. Repo `AGENTS.md` or contributing docs.
3. Global `~/.config/opencode/AGENTS.md`, `~/.config/opencode/skills/`, or a topic skill in `~/local/agent-skills/skills/`.
4. `~/.config/opencode/review-checklist.md`.
