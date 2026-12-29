---
name: security-update-workflow
description: Use when fixing a CVE/VUL security bug for an RPM package across openSUSE and SUSE channels, or triaging a queue of open high-priority security tickets and coordinating submissions.
---

# Security update workflow

- Read the security bug, all comments and referenced commits; identify the fixed upstream version. Confirm
  the devel source contains every referenced fix (changelogs may omit the CVE number) and check dependencies,
  spec compatibility and build logs across the target repositories.
- Batch triage: group related bugs by package and fixed version, check whether one existing update already
  covers every referenced CVE, and reuse its submission list instead of creating duplicate requests per bug.
  Sort the queue by priority and nearest deadline; update every covered bug with the shared submission URLs.
- Enumerate every affected supported channel, not just one: Factory, openSUSE Leap/Backports update projects,
  internal SUSE codestreams and product git branches. Separate active channels from EOL or legacy projects.
- Prepare the source once, then adapt spec/changelog per target. List every covered bug's `bsc#` and its
  CVE in the changelog entry and in each submission description or PR body, not only one bug or a CVE-only
  list; reviewers close a multi-CVE update whose references are incomplete. For maintained product git
  branches, only the package source PR is the contributor's job; the maintenance team creates the
  codestream/product PR and patchinfo.
- Load the matching forge skills: `obs-authentication` and `obs-package-updates`, plus the available
  Bugzilla, IBS and SLFO Gitea skills. Submit via each forge's documented mechanism instead of inventing a
  product PR or editing release-managed projects; OBS Factory updates always come from the devel project.
- Verify the authenticated identity, check comments/reviews after submission, and revoke reopening or
  wrong-account submissions. Post the complete submission list with URLs to the bug, and correct the list
  when requests are revoked or closed. A review request like "missing bsc references for CVEs" means the
  changelog or submission text is incomplete: amend the changelog, push or resubmit, reopen or replace the
  submission and update the ticket list. If a request was accepted before the text fix, open a small
  follow-up submission for the accepted channel to sync its changelog or description.
- On VUL/CVE security bugs, never set RESOLVED FIXED directly: post the verification evidence and reassign
  the bug back to the Security team, who track and close it.
- Record each submission's forge host, repository and ID in the ticket list, and keep a scheduled check's
  submission list in sync whenever a request is superseded or replaced. During state checks report only
  transitions (accepted, merged, released, declined, new human change requests), not bot rebuild noise,
  re-approvals of unchanged code, or re-review churn triggered by a fresh build.

## Queue triage

When asked to work the security queue, use the available Bugzilla queue-lookup skill to list open
high-priority security incidents assigned to the user. Read each ticket and its comments, sort P1 before P2
then nearest deadline, and group tickets by package and fixed upstream version. For each group check whether
the fixed version already exists in the devel project and whether existing submissions cover every CVE;
reuse those submissions and update every covered ticket instead of opening duplicates. Only create missing
submissions after confirming coverage, then set processed tickets to assigned/in progress and comment the
submission URLs. Report a table of ticket, package, fixed version, covered channels and gaps.
