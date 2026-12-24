---
name: circleci-analysis
description: Use when a GitHub PR check is a CircleCI job (for example the fullstack ci/circleci check) and you need the failure cause, failing test names or log excerpt, or must verify a CI-only failure before fixing it.
---

# CircleCI failure analysis

Locate the failed CircleCI job from the PR check, fetch only its failed step output with a read-only token, and extract the failure summary without printing the token or the full log.

## Working access

Use a read-only CircleCI token from the user's local secret storage (a `circleci_ro_token` file in their secrets directory) or an environment variable; ask for its location if none is configured. Send it as the `Circle-Token` header. Never print it, put it on a shell command line, or copy it into a repository or skill. Run the HTTP calls inside `ctx_execute` (Python `urllib`) so the token and raw logs stay out of the conversation.

## Find the failed job

1. Get the failed check details from GitHub:

   `gh api repos/:owner/:repo/commits/<sha>/statuses --jq '.[]|select(.state=="failure")|{context,description,target_url}'`

   The description names a `circleci run get <run-id> --failure-report` command; the run id is not the job number, so use the workflow/job UUIDs from `target_url` or `gh pr checks <n>`.

2. Get workflow jobs with `GET https://circleci.com/api/v2/workflow/<workflow-id>/job`. The `items` array has each job's `id` (UUID), `job_number`, `name` and `status`; select the failed job.

3. Get step metadata with `GET https://circleci.com/api/v1.1/project/gh/<owner>/<repo>/<job-number>`. The v2 project job endpoint omits step action `output_url` (the bare `/api/v2/job/<job-number>` path returns 404), so use this v1.1 path. Find the action with `status == "failed"` and read its `output_url`.

4. Fetch `output_url` with the same token header. The response is JSON (or JSON lines) with `message` chunks. Concatenate the text and print only matches for `Failed test`, `Result: FAIL`, `Test Summary Report`, `Bail out`, `Files=`, `not ok`, plus a few surrounding lines; keep the full output out of context.

## From failure to fix

- Compare the failing assertion/stack trace with the PR diff and the post-base master code; a targeted UI suite can pass while a full-stack browser test fails on integration state such as WebSocket URLs or type coercion.
- Reproduce the suspected helper logic in Node/browser terms when the local fullstack target is unavailable (for example missing `Core-7.2.iso`); say it could not run locally and verify through the next CI run after pushing.
- Pause for approval before editing or force-pushing when the PR is under review, per the `pr-followup` skill.
