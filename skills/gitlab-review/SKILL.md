---
name: gitlab-review
description: Use when inspecting, reviewing, triaging, sweeping own, commenting, or approving GitLab merge requests using glab or glab-as-bot.
---

# GitLab merge request review

## CLI helper & identity

- Use `glab-as-bot` to invoke `glab` under configured review credentials. It automatically reads `~/.config/review-assistant/<host-slug>.env` (e.g. `gitlab-suse-de.env`) and injects `GITLAB_TOKEN` and `GITLAB_HOST`.
- Check active identity before writing:
  ```sh
  glab-as-bot api user | jq -r '.username + " (" + .name + ") bot=" + (.bot|tostring)'
  ```
- Bot provisioning:
  - GitLab Self-Managed supports **Project Access Tokens** (Settings -> Access Tokens) or **Group Access Tokens** with role Developer / Maintainer and scopes `api` (or `read_api` + `write_repository`).
  - When configuring a dedicated bot, name it appropriately (e.g. `os-autoinst-review` or project bot), save its token to `~/.config/review-assistant/<host-slug>.env` (`chmod 600`), and the helper automatically adopts that identity.

## Finding candidates

- `glab mr list` lacks a `--state` flag on some versions; query the REST API directly for robust sorting:
  ```sh
  # URL-encode the repo path, e.g. openqa/salt-states-openqa -> openqa%2Fsalt-states-openqa
  glab-as-bot api "projects/<owner>%2F<repo>/merge_requests?state=opened&order_by=created_at&sort=asc&per_page=100" \
    | jq -r '.[] | select(.draft==false) | [.iid, .created_at[0:10], .author.username, .title, (.reviewers|length), (.detailed_merge_status // "n/a")] | @tsv'
  ```
- Exclude MRs authored by the active reviewer identity when reviewing incoming work.
- Check approvals via the separate `/approvals` endpoint (the single-MR endpoint does not list `approved_by` users):
  ```sh
  glab-as-bot api "projects/<owner>%2F<repo>/merge_requests/<iid>/approvals" | jq -r '.approved_by[].user.username'
  ```

## Inspection & Rebase Truth

- **Details & Diff**:
  ```sh
  glab-as-bot mr view <iid>
  glab-as-bot mr diff <iid>
  glab-as-bot api "projects/<owner>%2F<repo>/merge_requests/<iid>" | jq -r '"pipeline=\(.head_pipeline.status // "none") changes=\(.changes_count)"'
  ```
- **Rebase Truth**:
  GitLab's `detailed_merge_status` can be stale or `unchecked`. Verify locally without checking out the branch:
  ```sh
  git fetch origin "refs/merge-requests/<iid>/head:mr-<iid>" --quiet
  git merge-tree --write-tree origin/master mr-<iid>
  ```
  A non-zero exit or `CONFLICT` output indicates a rebase is required before merge.

## Verdicts & Submission

GitLab has no native `REQUEST_CHANGES` review verb. Map verdicts as follows:

| Verdict | GitLab Action |
|---|---|
| `APPROVE` | Submit review comment + `glab-as-bot mr approve <iid>` |
| `COMMENT` | Submit review comment |
| `REQUEST_CHANGES` | Submit review comment listing blocking items |

- **Submitting comments**: Write review bodies to temporary files first to avoid shell quoting and backtick breakage:
  ```sh
  glab-as-bot mr note create <iid> -m "$(cat /tmp/mr-reviews/<iid>.body)"
  ```
- **Approving**:
  ```sh
  glab-as-bot mr approve <iid>
  ```
- If a call fails with `403 {error: insufficient_scope}`, the token lacks `api` write scope for the project the call goes to; `glab mr create` runs the call in the project of the branch's remote, so a fork remote makes a token scoped to the upstream fail there. Verify token permissions in `~/.config/review-assistant/<host-slug>.env`.
- The token `glab` picks up from the keyring for personal work is read-only, so every write (MR create, note, approval) fails that way until the write-scoped token, kept outside any version-controlled tree at `~/.secrets/gitlab_<host_slug>_api_key`, is passed for that call. The secret file spells the slug with underscores where `<host-slug>` uses dashes (`gitlab-suse-de` becomes `gitlab_suse_de_api_key`). `glab` defaults to gitlab.com, so set the host too:
  ```sh
  GITLAB_HOST=<host> GITLAB_TOKEN=$(cat ~/.secrets/gitlab_<host_slug>_api_key) glab mr note <iid> -m '...'
  ```

## Creating fork-to-upstream MRs

- `source_project_id` is not a merge-request create parameter: sending it is ignored and the MR ends up
  in the target project pointing at a nonexistent branch (API shows `sha: null`, `has_conflicts: true`,
  no diff). Create in the **fork** project with the target id instead:
  `POST projects/<fork>%2F<repo>/merge_requests -f source_branch=<b> -f target_branch=master -f target_project_id=<upstream id>`.
- Verify with `.../merge_requests/<iid>`: `sha` non-null, `has_conflicts: false`, and `.../changes` listing
  the expected files.
- With no write token at hand, create the MR from the push itself. Push options reject newline characters, so the
  description is one line and the reasoning belongs in the commit body:
  ```sh
  git push <remote> <branch> -o merge_request.create -o merge_request.target=master \
    -o merge_request.title='<title>' -o merge_request.description='<one line>'
  ```
  The ref must move for the options to be processed: an already pushed branch needs a delete and re-push.
  Verify with `glab mr view <iid>`; the keyring token reads MRs fine even when it cannot create them.

## Sweeping own MRs

`pr-sweep` drives GitHub only; on a GitLab remote select the open MRs authored by the active user
with the same flag semantics: drafts stay out even with `--all`, which only adds MRs without
feedback, and without `--all` keep only MRs that owe an answer — an unresolved thread whose last
non-system note is not mine, a failing pipeline, or a conflict. A thread I answered last is
answered even while unresolved. Verify a stale `detailed_merge_status` with
`git merge-tree --write-tree origin/master` against the fetched `refs/merge-requests/<iid>/head`,
and reuse the checkout that already has the branch, else
`git worktree add ~/local/worktrees/<repo>-<iid> <branch>`. Report state, worktree and fix command;
with `--apply` verify, commit, force-push to the fork and reply. Follow `pr-followup` for the loop.
