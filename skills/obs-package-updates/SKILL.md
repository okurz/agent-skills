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
- Add the bug/CVE reference to the changelog or request message, e.g.
  `CVE-YYYY-NNNNN (bsc#NNNNNN): update <pkg> to <version>`.
- Factory: `osc sr -m "<message>" <devel-project> <package> openSUSE:Factory`. Factory submits are not
  Gitea PRs; check staging reviews and the request diff.
- openSUSE maintenance: submit from the devel project to the update project, e.g.
  `osc mr -m "<message>" devel:languages:perl <package> openSUSE:Leap:15.6:Update` or
  `openSUSE:Backports:SLE-15-SP7:Update`. If another maintenance request from the same source package is
  already open, answer `n` to the supersede prompt to create a separate release-target request.
- Verify with `osc request show <id>`: check the target, creator, message, state and reviews. Revoke
  wrong-account or duplicate requests with `osc request revoke -m "<reason>" <id>`.
- Re-read request states and comments before reporting completion; reviews or bots may have added
  clarifying comments after submission.
