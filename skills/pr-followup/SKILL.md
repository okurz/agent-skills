---
name: pr-followup
description: Use when an open pull request must be followed up in the same session, e.g. right after opening it or when its review feedback, CI status, or merge state needs a reaction.
---

# Following up on an open PR

The session that opened the PR owns the first feedback cycle: do not end it while the user
expects a reaction to review or CI. React immediately, but never merge and never chase approvals
(`Merge Advice` in `AGENTS.md`).

## Waiting

Poll with one bounded read-only `gh` call per cycle — a `sleep`/`for` loop inside a single `bash`
call with an explicit `timeout`, never one tool call per interval. Print one line per cycle
(`time | state | new items | action`). Stop a cycle on the first actionable event:

- a review or inline comment newer than the handled ids
  (`gh api repos/:owner/:repo/pulls/<n>/comments`, `.../pulls/<n>/reviews`),
- a failed required check (`gh pr view <n> --json statusCheckRollup`),
- a new merge-state blocker (conflict, `DIRTY`, blocking label, dismissed approval, or a branch
  behind its base where the forge's automerge demands linear history — `mergeStateStatus` reports
  `CLEAN` there, so also read `git rev-list --left-right --count origin/<base>...HEAD` and the
  repo's merge rules),
- a resolved change request that leaves a stale `CHANGES_REQUESTED` needing a re-review request.

An approval alone, a missing human approval, or a thread that is already answered is not
actionable: report the state plus the single remaining blocker ("nothing to do" when none) and stop.

## Dedupe

Keep handled ids in `~/.cache/pr-followup/<owner>-<repo>-<n>.json` (`comment_ids`, `review_ids`,
`handled_head`, `replied_ids`), updated after the fix is pushed, so a resumed session reacts only to
what is new instead of re-reading the whole thread. A comment id is handled only when `replied_ids`
names its reply at the pushed head; a force-push is not a reply. When a point comes from another PR
and is ported, store `origin_pr` and `origin_comment_ids` and reply on the origin thread: a per-PR
cache cannot see that thread.

## Reacting

Evaluate each new item with the `code-review` skill, then present the fix set, prevention findings
and draft thread replies in one `Blocked on you:` decision block (AGENTS.md `Turn Endings`) with an
index-first draft packet: numbered index, at most two full bodies, `Next: drafts <nos>`. Pause for
approval before editing or pushing. Unattended application
(`--auto`) is allowed only when the user pre-authorized it; a `/pr-sweep` session is unattended
(`PR_SWEEP=1`), so it reports its fix set and stops instead of pausing, and applies no code unless
`PR_SWEEP_APPLY=1` (`--apply`) and posts no reply unless `PR_SWEEP_APPLY_COMMENTS=1`
(`--post-replies`) is set too; otherwise it writes the body to
`~/.cache/pr-followup/drafts/<owner>-<repo>-<n>.md` and reports it: the reply body is pasted into
the session message with the path as a pointer, since the reader does not open the file. Verify (repo tests, lint,
coverage), then run `/pre-push-review` over `origin/HEAD..HEAD` and resolve every
`blocker`/`should-fix` before pushing — the reviewer reads `review-checklist.md`, so this catches
what the session missed (e.g. a check an existing test target already runs). Skip it only for an
empty diff (a reply-only reaction) or with `--no-pre-push-review`. Push, reply when permitted
(`Public text`), update the cache, then wait again. Reply in the run that pushes: a batch over PRs
or repos does not defer it.
Replying belongs to this loop, which unlike `/address-review` reports the pushed fix in the thread it
answers; an applied point that needs a reply is `unfinished` until answered. An obvious mechanical fix
such as a conflict rebase or formatting change needs no comment: push and re-request review.

## Public text

A thread reply is a statement about the project, written for a reviewer who never saw this session,
not chat with the user: `Voice (chat)` does not apply to it.

- **Reply where the point lives when a reply is needed.** An inline point gets its reply under that
  comment (`POST /pulls/<n>/comments/<id>/replies`), so the thread shows the parent; resolve the
  thread once its decision is recorded and nothing more is asked. A review with no inline comments
  that needs a reply gets one conversation comment that opens with a permalink to it
  (`#pullrequestreview-<id>`, `#discussion_r<id>`, `#issuecomment-<id>`). Skip the comment when a
  conflict rebase, formatting fix, or other self-explanatory push already answers the point.
- **Use the quoted format for human threads.** In an inline human comment or a multi-reviewer thread,
  open with `@handle in [<message>](<permalink>) you wrote:`, then a blockquote of the sentence
  carrying the claim, cut with `[…]` to at most ~20 words, verbatim. A reply that starts mid-argument
  leaves the reader guessing whether it answers one person or three. For a bot-only hold or a simple
  no-inline answer, `@bot Pushed <sha>: <one-line change>. Next: @bot re-reviews <sha>.` is enough;
  omit the quote and permalink.
- **One person per reply.** Two reviewers plus a bot on the same point get one addressed reply each,
  or `### @handle` sections in one comment; never one "you all" message.
- **Cite the pinned tree**: `blob/<sha>/<path>#L<n>` at the reviewed head, not a bare `file:line`,
  which goes stale the moment the code moves.
- **Close with `Next:`** naming exactly one actor: `Next: @reviewer re-reviews <sha>.` A decision
  says what happened; `Next:` says who moves next and keeps a thread from ending unowned.
- **Name the subject.** A sentence that decides something names what it decides: "the PR", "the
  per-PID temp name", "commit <sha>". Never close on `this`, `it` or `that` alone.
- **State one decision**, from a small vocabulary: `Pushed <sha>: …` with the real commit,
  `Closing as withdrawn`, `Keeping this as <scope>`, `Re-scoped to <scope>`, `No change: <reason>`.
  A reply that waits for a push is not postable: keep it in the draft with the placeholder and post
  it only once the commit exists, because a comment is not a promise to the reviewer. A conclusion
  that reads as either merge or drop ("this should go") is not a decision, and `Pushed <sha>`
  before the push happened asserts something the branch does not show.
- **Check a claim before conceding.** A concession names the evidence that supports the reviewer.
  When the claim is wrong, answer `No change: <file:line>` instead of agreeing to delete working
  code; a reviewer's confidence, including a review bot's, is not evidence. A correction that
  changes nothing for the reader, such as a moved path or a line count, stays out; state the current
  path only where the reviewer acts on it.
- **Never address the reviewer with an imperative** ("name the scenario", "point me at it"), and
  never ask them for evidence after the first round: state what the tree shows, or say there is
  none. One question is allowed only when the answer changes the next commit, and it names the
  default.
- **A thread whose remaining blocker is an author decision gets no reply.** Report the decision to
  the user and stop — the user is the author, so a reply never defers that call to unnamed
  "maintainers" and never calls an own rebase "unilateral": name the recommendation, or take the
  decision from the plan's `## Approvals`.
- **Gate the post.** Write the body to the draft file with the file tool, confirm it with `test -f`
  before naming the path in the report, and run `pr-reply-check --addressed <body>` for the quoted
  format (`pr-reply-check <body>` for the compact bot reply; add `--source <message>` when the quoted
  message is at hand, so each fragment is checked verbatim): no `blocker` may remain, and the run
  must carry `--post-replies`. A draft reported without its file
  is a claim the sweep checks; a draft reported by path alone leaves the reader to open a file, so
  paste its body in the session and keep the path as the pointer. Never reword a body after the
  facts step or soften a verified conclusion for tone: that rewrite is where a clear concession
  turns into an ambiguous one.

## Pushing

Push to the remote that holds the PR head, not to `origin`: in a fork checkout `origin` is the
upstream repo and the head lives in the fork (`gh pr view <n> --json headRepositoryOwner`, then
`git ls-remote <remote> 'refs/heads/<branch>'`). A push reporting `[new branch]` created a branch
upstream, so push to the fork instead; before deleting that stray ref, check that no open PR bases
on it (`gh pr list --state open --json number,baseRefName`). A stacked PR whose base lives upstream
is closed within a second when its base branch disappears, and that base is content the review
needs, not a stray: leave it alone and name the PR it serves. Never answer a review with
`git push --delete` or `gh pr close`. A stack whose base is `master` and whose branch carries its
parent's commits needs no upstream branch at all, so prefer it. Read the base branch from `origin`
regardless, and re-check `git ls-remote origin` after a rebase so automerge sees a linear branch.
A force-push notifies nobody: post the thread reply in the same run, naming the pushed commit.

## Several PRs

More than one own open PR that owes an answer: `/pr-sweep` drives the loop instead of repeating
`/pr-watch` by hand.

- **Scope**: only my PRs that still owe an answer — `CHANGES_REQUESTED`, or a failing required check.
  A PR waiting for a missing approval owes nothing (`Merge Advice`), and a PR another session already
  works stays out (`--exclude 1,2`). A head behind its base on a linear-history repo cannot merge at
  all: it owes the rebase even with no review feedback, so pass it with `--pr <n>`.
- **One worktree per PR**: reuse the checkout that already has the PR branch, else create
  `~/local/worktrees/<repo>-<PR#>`. Never run two sessions in one worktree, and never work a PR whose
  worktree is dirty or lacks commits of the PR head: both mean an earlier session is mid-change.
- **Writes stay serial**: work the PRs one at a time. `-j N` pays off only when the endpoint has slots
  and every session stays inside its own worktree; reviewer-facing text is where parallel sessions
  contradict each other.
- **Test isolation**: openQA's `TEST_PG_PATH` defaults to one fixed `/dev/shm/tpg`, so concurrent suites
  share a cluster. Give each session its own (`/dev/shm/tpg-sweep-<PR#>`), or run only the tests that
  touch the diff and leave the full matrix to PR CI. Stop and remove your cluster before the session
  ends (`pg_ctl -D "$TEST_PG_PATH" -s -m fast stop && rm -rf "$TEST_PG_PATH"`), including after failed
  or timed-out runs. `pr-sweep` reaps its own per-PR cluster after the session exits or times out and
  reaps stale clusters without client connections when it starts.
- **Resume**: `<cache>/<slug>.json` records the head each session worked on, `<cache>/logs/<slug>.log`
  its JSONL transcript, so a run started with `setsid … &` can be tailed from a later call. A session
  killed at the timeout leaves its checkout mid-operation: that reports as `unfinished` with the command
  that finishes it, and a branch rebased past the PR head still counts as workable. A cached
  `handled_head` without the matching `replied_ids` also reports as `unfinished`. Set
  `PR_SWEEP_MODEL` when the runner's own default model is unavailable.

## Stopping

Stop when nothing is actionable and the PR is green, when the user stops the loop, or when the
remaining work is human-only (approval, label) or would hold the session for days: record
`## Blocked` with the read-only verification command in the plan or hand off, name the exact
command that resumes the watch, and emit one decision block. Do not schedule repeated reminders;
a timer run that sees the same blocker writes nothing and exits 0.
