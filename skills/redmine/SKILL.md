---
name: redmine
description: Use when reading, creating, or updating Redmine tickets on progress.opensuse.org (notes, status, assignee, priority, new tickets, parent epics, relations).
---

# Redmine tickets (progress.opensuse.org)

## Read

`redmine-fetcher <id>` prints the ticket summary, description, and journals (read-only). It loads
`~/.query_redminerc` (`redmine-host=`, `redmine-token=`) with `REDMINE_HOST`/`REDMINE_API_TOKEN`
overrides. The file is `key = value`, so strip whitespace around both parts when parsing it.
progress.opensuse.org answers every API path with the anubis proof-of-work interstitial (403 and an
"openSUSE check" page) instead of the JSON; the fetcher passes it through `~/.local/bin/anubis-get`
by itself, so a hand-written request has to do the same. After fetching, compare `updated_on` with
`created_on` and the journal count: zero journals with a newer update means notes were not
retrieved, so re-fetch with the API key before concluding there is no discussion. Anonymous lists
also hide issues from private projects, so a global filter can show fewer tickets than the logged-in
browser: use the API key on the session for list/count checks and compare `total_count`. Relations
and children are absent from fetcher output: read `GET /issues/<id>.json?include=relations` and
`/issues.json?parent_id=<id>&status_id=*&limit=100`.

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
  last, with `#<id>` references inline. One ticket per root cause. Other projects use a
  component prefix instead of `[infra]` (e.g. `[qem-bot] <job name> fails with <error>` for
  bot-ng CI failures); CI failure tickets embed the failing job URL, the error line or traceback,
  timestamps, and whether later runs recovered.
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

- Do NOT assign tickets to teammates. Team members self-pick from target version `Ready`; leave new tickets unassigned in `Ready` with the right tags/category so they are attractive to pick up. Never leave a ticket `Blocked` without an assignee: when creating a ticket and the user did not name an assignee, set `assigned_to_id` to the current user (`GET /users/current.json`) only when the ticket records okurz's own blockage; otherwise leave it unassigned. `assignee_id` is silently ignored (204 on PUT, field stays unset).
- Verify with `redmine-fetcher <new id>` and report the URL.

## Text conventions

- Do not hard-wrap the description or notes: one paragraph per line, Redmine wraps
  and renders markdown itself.
- Reference Redmine tickets as `#<id>` even in short notes: write `Duplicating #211842`, never a bare `211842` (no auto-link without the `#`). Never write `poo#<id>` in Redmine text, that prefix belongs to commit messages and job links where openQA tooling parses it.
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
- To place existing tickets, list open epics (`tracker_id=6&status_id=o`) and their children and
  match by sibling precedent, not title alone; cross-project parents are normal. For a ticket about
  an introduced limit or configuration, find the original ticket in the commit history and reuse its
  parent epic. Check `include=relations` before proposing to close: blockers are not in journals.

## Lessons learned tickets

This ticket kind uses its own format: create it before the analysis, then document the results in the same ticket. Use title `[infra] Conduct lessons learned "Five Why" analysis for "<event or problem>"` (or the project's usual prefix), tracker `action`, category `Organisational` (814), and the same parent epic as the related incident ticket when one exists. Recent examples: #199643, #196073, #190059 and #206832.

Create the ticket with this template:

```markdown
## Motivation

<what happened, impact and links>

## Acceptance criteria

- **AC1:** A [Five-Whys](https://en.wikipedia.org/wiki/Five_whys) analysis has been conducted and results documented
- **AC2:** Improvements are planned

## Suggestions

- Conduct "Five-Whys" analysis for the topic
- Identify follow-up tasks in tickets
- Organize a call to conduct the 5 whys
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
    "assigned_to_id": 7,
    "priority_id": 4
  }
}
```

- `notes` appends a journal entry; put the MR/PR link on its own line. When the note
  carries a PR/MR URL, also assign the ticket to yourself (`assigned_to_id` from
  `/users/current.json`) so the pending review has an owner. Journals cannot be edited
  through the REST API (`GET /journals/<id>.json` is 404), so proofread the note first;
  a correction is another note.
- Issue tags use the `redmineup_tags` plugin, which does not expose tags in the REST API
  response (`include=tags` is ignored). Set them with `PUT` field `issue[tag_list]` as a JSON
  **array** of tag names (a comma-separated string returns 500). Reuse existing tags from
  `GET /auto_completes/redmine_tags?term=<text>` and verify them from the issue HTML `Tags:` block
  or the `issue_tags` filter (`/issues.json?project_id=<id>&status_id=*&f[]=issue_tags&op[issue_tags]==&v[issue_tags][]=<tag>`).
  Team scopes are tags: the infra backlog query filters `issue_tags = infra`, the flow backlog
  filters `issue_tags = flow`, and the dev backlog is the default with neither tag (all open
  issues in version `Ready`). Add the scope tag plus a component tag such as `osd`, `telegraf`,
  `nginx`, `postgresql`, `webui` or `performance`. Check what a saved query filters on by reading
  the hidden `f[]`/`op[...]`/`v[...]` inputs on `/issues?query_id=<id>`; REST has no query endpoint
  (`/queries/<id>.json` is 404).
  Unset an assignee with `assigned_to_id: ""`; set a target version with `fixed_version_id` from
  `/projects/<id>/versions.json` using an **open** version: the list also contains closed and
  inherited versions with duplicate names (e.g. `future`), and a closed id fails with 422
  "Target version is not included in the list". Set a parent with `parent_issue_id` (empty string
  clears it); add a relation with `POST /issues/<id>/relations.json` and
  `{"relation":{"issue_to_id":<id>,"relation_type":"relates"}}`, then verify via `include=relations`.
- IDs come from the ticket JSON, not its labels. Look them up in the same call:
  `GET /issues/<id>.json` (status/assignee/priority carry `id`), `GET /issue_statuses.json`
  (`/statuses.json` is 404 on progress.opensuse.org).

Run the request with `ctx_execute` (python `requests`), never `curl`/`wget`/`webfetch`; one request
per tool call, explicit `timeout`, reuse the fetcher's config loader, never print the token, and
retry once on `503 server busy` (single-slot endpoints). Before a write, confirm the token is
non-empty and `GET /users/current.json` returns your login: an empty or wrong key still reads
public data anonymously and only the write fails with 403. Writes sit behind the same frontend, so
solve the challenge in a session that sends the PUT and reuse that session with the
`X-Redmine-API-Key` header set on the session itself (the solver's `fetch(url, session)` re-gets
the URL after solving with that session; without the header it gets the interstitial again). A
fresh headerless session is answered by the interstitial instead of a result.

Policy: show the exact note text and status/assignee change, or subject and description for a new ticket, first; write only after explicit approval (except the low-risk pre-approved backlog metadata in "Working okurz's PO backlog" below), then verify with `redmine-fetcher <id>`. Leave the ticket In Progress until the MR
is merged. On missing token, 401, or 403, hand the note text to the user for manual entry.

Scope: notes, status, assignee, priority on existing tickets, and creation of single tickets.
Deletion, attachments, and bulk edits are out of scope.

## Working okurz's PO backlog

- okurz is Product Owner of SUSE QE Tools. He never assigns tickets to individuals; people pick up from the `Ready` backlog themselves.
- To route work: leave the ticket untouched and unassigned, and tell okurz privately (not in a public comment or team channel) `suggest <name> could pick this up`. Keep any who-works-on-what mapping internal, derived from ticket/commit evidence; never publish it or use it to assign.
- Make tickets attractive to self-pick: clear `[component]` title, `## Observation` with evidence links, `## Motivation`/user value, 2–4 testable acceptance criteria, actionable `## Suggestions`, correct tags and category, target version `Ready`, unassigned. Do not add a size estimate or `size:*` label — sizing is a team decision; only mention a concrete technical constraint as a fact in Observation/Suggestions.
- Pre-approved without asking: memory/skill updates, read-only investigation, drafting, and backlog-metadata edits (tags, target version, priority, category, related-ticket links, `New`↔`Workable`) on any ticket in okurz's PO scope projects (46 SUSE QA (private), 125 openQA Infrastructure, 115 QA).
- Still ask okurz first: any assignment change, `Resolved`/`Rejected`/`Closed` transition, Slack/email send, public comment on someone else's ticket, content rewrite of someone else's description/acceptance criteria (propose exact rewrite first), any Git/GitLab/GitHub write, any host/system change.
- Priority order for his PO work: (1) team blocked or urgent deadlines/alerts, (2) decisions/questions awaiting his PO input, (3) ticket attractiveness, (4) reporting/admin, (5) long-term shaping. Urgency signals: `alert` tag or due date/SLA tags, `Blocked` with an explicit dependency/deadline, direct Slack/email questions awaiting reply, active failing infra/CI alerts. Surface the single most urgent one first.
- For a decision awaiting his input, draft the recommended answer plus one-line reasoning and the exact place it would go (ticket note/Slack reply/email); wait for his go before posting.
- Never send/post externally as okurz without approval, never invent commitments/deadlines/positions; treat personnel/performance topics as sensitive unless he opens them.
