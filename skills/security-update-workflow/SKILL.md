---
name: security-update-workflow
description: Use when fixing a CVE/VUL security bug for an RPM package across openSUSE and SUSE channels, coordinating version updates, submissions and bug-report tracking.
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
- Prepare the source once, then adapt spec/changelog per target. Include `bsc#`/CVE references in the
  changelog or submission description. For maintained product git branches, only the package source PR is
  the contributor's job; the maintenance team creates the codestream/product PR and patchinfo.
- Load the matching forge skills: `obs-authentication` and `obs-package-updates`, plus the available
  Bugzilla, IBS and SLFO Gitea skills. Submit via each forge's documented mechanism instead of inventing a
  product PR or editing release-managed projects.
- Verify the authenticated identity, check comments/reviews after submission, and revoke reopening or
  wrong-account submissions. Post the complete submission list with URLs to the bug, and correct the list
  when requests are revoked or closed.
