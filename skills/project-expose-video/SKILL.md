---
name: project-expose-video
description: Use when creating, updating or delivering a short Slack exposé, screenshot-based announcement or demo/trailer video for a software project.
---

# Project exposé and demo video

- **Keep it short and concrete**: write the exposé from what a reader can do today: one-line hook, what a round looks like, why it matters (real example with a link), status and next step. State only claims the demo proves; avoid marketing words. Keep the exact text in the message or a file beside the screenshots, never only in a plan.
- **Assets first**: take fresh screenshots from the real application at standard sizes, and for a game or UI record the trailer through the real UI with a reproducible script (`--record DIR` or equivalent frame capture, fixed timestep, demo-only data that never touches real state). Use synthesized or licensed audio; never download unlicensed assets.
- **Script the video like a story**: 60-90 s, hook, concrete payoff shown on screen, interaction (visible cursor, selected states), outcome held at least a few seconds, end card with the project URL and run/install commands. Keep captions off the evidence; every cut is a fade or hard cut with an audio tail, never a truncated clip.
- **Verify frames, not just the render log**: extract stills every few seconds and around each transition, open them as images at full size (a model without image input delegates this), and check text legibility, framing, dark/blank frames, caption overlap and that claimed effects are visible. Re-record after visual changes.
- **Publish**: attach the video to a release asset (or gist) when the repository is public, replace the previous asset with `--clobber`, and keep install instructions matching what actually works (verify in a clean container or fresh clone). Never include judgments, credentials, internal hosts or personal data; use demo player names labelled as demo data.
- **Deliver**: send the exposé as a Slack DM to the user with the video attached, the tested install command, repository and release links. If the Slack tool has no file upload, use the configured token only for your own DM upload and never print it, or upload to a release/gist and link it. A fresh release link and a direct upload can both be provided. If a mail fallback is needed, attach the assets rather than asking the user to open a local file.
- **Template**: target plus file paths, then a fenced block: `*Name*: one-line hook`; what happens per use; `*Why:*`; `*Example:*`; install block (`opi`, `zypper` or `make`); code, package and video links.
