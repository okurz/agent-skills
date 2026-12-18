---
name: obs-package-updates
description: Use when submitting package updates to openSUSE OBS, including Factory submit requests, Leap or Backports maintenance requests, source preparation and cleanup of wrong-account requests.
---

# openSUSE OBS package updates

- Prepare the fixed source version once from the devel project (`osc ls`, `osc cat`, or the public
  `/public/source` API). Check the target branch's spec/changes differences, upstream metadata and
  dependencies, and build results; do not add a dependency update for a packaging error.
- Check for existing requests first: `osc request list -s new <project> <package>` and `-s review`.
  Read the existing request before creating a duplicate.
- Reference every covered bug and CVE in both the changelog entry and the request message, e.g.
  `CVE-YYYY-NNNNN (bsc#NNNNNN), CVE-YYYY-MMMMM (bsc#MMMMMM): update <pkg> to <version>`; a single bug or a
  CVE-only list on a multi-CVE update is rejected in review as missing bsc references.
- Factory: submit from the devel project only:
  `osc sr -m "<message>" <devel-project> <package> openSUSE:Factory`. Never use `--nodevelproject` from a
  `home:*` branch; `factory-auto` declines those with "Expected submission from devel package <project>/<package>".
  If the devel package is a link to Factory or lacks the prepared files, update it in the devel project (or submit
  to it from a devel-project branch) first, then submit from the devel project. Factory submits are not Gitea PRs;
  check staging reviews and the request diff.
- openSUSE maintenance: submit from the devel project to the update project, e.g.
  `osc mr -m "<message>" devel:languages:perl <package> openSUSE:Leap:15.6:Update` or
  `openSUSE:Backports:SLE-15-SP7:Update`. If another maintenance request from the same source package is
  already open, answer `n` to the supersede prompt to create a separate release-target request.
- Verify with `osc request show <id>`: check the source project, target, creator, message, state and reviews.
  Revoke wrong-account, wrong-source or duplicate requests with `osc request revoke -m "<reason>" <id>` once the
  correct request is open; remove leftover branch packages afterwards.
- Re-read request states and comments before reporting completion; reviews or bots may have added
  clarifying comments after submission.
