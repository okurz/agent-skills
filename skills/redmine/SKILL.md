---
name: redmine
description: Use when reading, creating, or updating Redmine tickets on progress.opensuse.org (notes, status, assignee, priority, new tickets).
---

# Redmine tickets (progress.opensuse.org)

## Read

`redmine-fetcher <id>` prints the ticket summary, description, and journals (read-only). It loads
`~/.query_redminerc` (`redmine-host=`, `redmine-token=`) with `REDMINE_HOST`/`REDMINE_API_TOKEN`
overrides. The file is `key = value`, so strip whitespace around both parts when parsing it.
progress.opensuse.org answers every API path with the anubis proof-of-work interstitial (403 and an
"openSUSE check" page) instead of the JSON; the fetcher passes it through `~/.local/bin/anubis-get`
by itself, so a hand-written request has to do the same.

## Create

`POST https://<host>/issues.json` with the same header and body `{"issue": {...}}`:

```json
{
  "issue": {
    "project_id": 125,
    "tracker_id": 4,
    "subject": "[infra] …",
    "description": "## Observation\n…",
    "category_id": 817,
    "priority_id": 4
  }
}
```

- IDs: `GET /projects/<id>.json?include=trackers` lists tracker ids; `GET /projects.json?limit=100`
  finds a project. `openQA Infrastructure (public)` is project 125, tracker `action` is 4.
- The ticket type is a `category_id`, never a keyword in the subject: a feature ticket gets
  the project's `Feature requests` category, not ` (feature)` appended to the subject. Ids
  are per project — `GET /projects/<id>.json?include=issue_categories` — as Feature requests
  / Organisational / Regressions-Crashes / Support: 125 → 811/814/817/820, 18 →
  142/208/134/188.
- House style there: subject `[infra] <what> <where>` (add `[alert]` for alert tickets), description
  sections `## Observation`, then `## Acceptance criteria` with `* **AC1:** …`, then `## Suggestions`
  last, with `#<id>` references inline. One ticket per root cause.
- Do not copy `size:` labels such as `size:S` into a proposed subject from existing tickets: the team
  assigns them in joined estimation. Include one only when the user or team explicitly provided it.
  New unestimated tickets stay status `New`; `Workable` is reserved for team-refined tickets with a size estimate.
- Use this exact shape for a new ticket description unless a dedicated template below applies (lessons-learned
  tickets have their own shape); do not copy headings or labels from unrelated existing tickets:

  ```text
  ## Observation
  <problem, evidence and links>

  ## Acceptance criteria
  * **AC1:** <outcome>
  * **AC2:** <outcome>

  ## Suggestions
  * <follow-up>
  ```

- Never leave a ticket `Blocked` without an assignee. When you create a ticket and the user
  did not name an assignee, set `assignee_id` to the current user (`GET /users/current.json`).
- Verify with `redmine-fetcher <new id>` and report the URL.

## Text conventions

- Do not hard-wrap the description or notes: one paragraph per line, Redmine wraps
  and renders markdown itself.
- Reference Redmine tickets as `#<id>`; never write `poo#<id>` in Redmine text, that
  prefix belongs to commit messages and job links where openQA tooling parses it.
- Refer to pull/merge requests by full URL, never as `#<n>`: Redmine auto-links `#<n>`
  to issue n, so `PR #8188` points at issue 8188. Write
  `https://github.com/os-autoinst/openQA/pull/8188`.
- 2-4 acceptance criteria, not one per assertion. Further work becomes sibling
  tickets under the same parent, never children of this ticket.
- Headings and criteria are literal markdown: `## Observation`, `## Acceptance criteria`, `## Suggestions`
  and `* **AC1:** text`, in that order with `## Suggestions` last for the default shape (dedicated
  templates such as lessons-learned tickets add their own sections). Re-read a proposed description for
  those exact characters before showing it: a bold-only `**Observation**`, a `###` heading, a missing
  section or a bare `AC1:` is a defect, and after publishing it costs a second note. Show the exact
  subject and description in fenced code blocks so the literal formatting stays visible.
- Hierarchy is `[saga]` -> `[epic]` -> user story/feature/bug: saga and epic are
  `coordination` tickets (the epic's parent is the saga), the story is an `action`
  ticket whose parent is the epic; the REST field is `parent_issue_id`. Three levels
  maximum. Action tickets are leaves: no children, only siblings under the same epic
  or `relates` links.
- Propose the parent epic for context when creating a ticket: link the existing
  epic via `parent_issue_id`, or name the new `[epic]` coordination ticket and the
  `[saga]` it belongs under.

## Lessons learned tickets

This ticket kind uses its own format: create it before the analysis, then document the results in the same ticket. Use title `[infra] Conduct lessons learned "Five Why" analysis for "<event or problem>"` (or the project's usual prefix), tracker `action`, category `Organisational` (814), and the same parent epic as the related incident ticket when one exists. Recent examples: #199643, #196073, #190059 and #206832.

Create the ticket with this template:

```markdown
## Motivation
<what happened, impact and links>

## Acceptance criteria
* **AC1:** A [Five-Whys](https://en.wikipedia.org/wiki/Five_whys) analysis has been conducted and results documented
* **AC2:** Improvements are planned

## Suggestions
* Conduct "Five-Whys" analysis for the topic
* Identify follow-up tasks in tickets
* Organize a call to conduct the 5 whys
```

After the team session, edit the description to append `## What Happened?` and `## Five Whys` below `## Suggestions`. In `## Five Whys`, number each why question and label answers `A<q>-<n>:` with nested tasks `T<q>-<a>-<n>:` (or improvements `I<q>-<a>-<n>:`) that link the follow-up ticket or PR; mark unfinished items `*TODO*` and completed items `*DONE*`. File each follow-up as a sibling ticket under the same parent epic, link it on its `T`/`I` line, add a journal note listing the follow-up tickets, then resolve the ticket.

## Write

Redmine REST API: `PUT https://<host>/issues/<id>.json` with header `X-Redmine-API-Key`. Send only
the fields that change:

```json
{
  "issue": {
    "notes": "text",
    "status_id": 12,
    "assignee_id": 7,
    "priority_id": 4
  }
}
```

- `notes` appends a journal entry; put the MR/PR link on its own line. Journals cannot
  be edited through the REST API (`GET /journals/<id>.json` is 404), so proofread the
  note first; a correction is another note.
- IDs come from the ticket JSON, not its labels. Look them up in the same call:
  `GET /issues/<id>.json` (status/assignee/priority carry `id`), `GET /issue_statuses.json`
  (`/statuses.json` is 404 on progress.opensuse.org).

Run the request with `ctx_execute` (python `requests`), never `curl`/`wget`/`webfetch`; one request
per tool call, explicit `timeout`, reuse the fetcher's config loader, never print the token, and
retry once on `503 server busy` (single-slot endpoints). Before a write, confirm the token is
non-empty and `GET /users/current.json` returns your login: an empty or wrong key still reads
public data anonymously and only the write fails with 403. Writes sit behind the same frontend, so
solve the challenge in the session that sends the PUT and reuse that session; a fresh session
without the challenge cookie is answered by the interstitial instead of a result.

Policy: show the exact note text, or subject and description for a new ticket, first; write only
after explicit approval, then verify with `redmine-fetcher <id>`. Leave the ticket In Progress until the MR
is merged. On missing token, 401, or 403, hand the note text to the user for manual entry.

Scope: notes, status, assignee, priority on existing tickets, and creation of single tickets.
Deletion, attachments, and bulk edits are out of scope.
