---
name: slack-handoff
description: Use when a Slack thread or permalink is handed off to become an implementation plan or ticket, including threads whose message by the user carries :todo_added:.
---

# Slack handoff

Turn one Slack discussion into a durable plan or ticket without writing in Slack.

## Prompt template

> Process Slack thread `<permalink>` as `<plan|ticket>`. Fetch the full thread and linked evidence. Summarize the immediate issue, evidence, root-cause hypothesis, and long-term improvement. Then write the plan following the repo's plan contract, or draft the ticket following the redmine skill and show it before writing externally.

Use `/slack-handoff <permalink> [plan|ticket]` for the same handoff as a command.

## Capture

Slack tool output reports only reaction counts, not who added a reaction, so never trigger on reactions on messages written by other people. The fallback marker is `:todo_added:` on a message authored by the user's own Slack account; another person's message that happens to use the same emoji does not qualify. If reactor identity becomes available, a `:todo_added:` reaction added by the user may also count on someone else's message. Marking only queues the thread; act only when an interactive session is told to process it.

## Find the thread

- From a permalink: read the channel id and message ts from `/archives/<channel>/p<digits>`. Convert `p1786448725547319` to `1786448725.547319`; use the `thread_ts` query parameter when present, otherwise the message ts, and load the full thread with `conversations_replies`.
- Without a permalink: search with `conversations_search_messages` using `search_query: "from:@<user> has::todo_added:"`; add a channel filter when asked. Keep only rows where `UserName` is the user's own account, then take the newest match. A message authored by anyone else does not qualify even if it uses the emoji.
- In this harness `conversations_search_messages` takes `search_query`, `conversations_replies` requires `thread_ts`, and Slack tool output is CSV-like table text. Check for truncation and resolve names with `channels_list` or `users_search`.

## Extract

Summarize the thread before drafting:

- the immediate issue and what the requester needs now;
- evidence: exact errors, jobs, links, dates, and who said what;
- confirmed facts versus root-cause hypotheses;
- the long-term improvement candidate and its scope boundary;
- unresolved questions and missing evidence.

Do not invent Slack facts. Quote only what the destination needs.

## Destination

- `plan`: load `planning-and-task-breakdown` and the target repository's `AGENTS.md`. Write the plan in the repo's plans directory using its naming and contract (`## Approvals`, `## Gates`, `## Blocked` when needed, `## Session starter`). Modify no code files.
- `ticket`: load the `redmine` skill first. Propose project, tracker, category, parent epic/hierarchy, then show the exact subject and description and wait for explicit approval before creating it.
- If neither destination is stated and both fit, ask one question instead of guessing.

## Output

Show the extracted summary first, then the plan path or ticket draft. Include the Slack permalink only as a pointer when safe; do not copy private thread content into a public ticket without approval. Never post to Slack.
