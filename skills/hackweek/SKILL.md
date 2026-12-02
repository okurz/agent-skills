---
name: hackweek
description: Use when reading, drafting, or formatting project descriptions and daily updates on openSUSE Hack Week (hackweek.opensuse.org).
---

# Hack Week

## Fetching Pages

- **Interstitials**: `hackweek.opensuse.org` answers plain `curl` and `wget` with an "openSUSE check" interstitial.
- **Helper tool**: Run `anubis-get <url>` (`--raw` for HTML). Never summarise the interstitial as page content.

## Markdown & Formatting Constraints

The Hack Week web UI parses markdown with strict syntax constraints:

- **Preformatted / Code Blocks**: Fenced backticks do NOT render as code blocks. Always use **4-space indentation** for preformatted code and log blocks.
- **Identifiers & Underscores**: Bare underscores inside words (e.g. branch names, variable names) are parsed as markdown italics (`<em>`). Wrap branch names, variable names, and file paths in inline backticks or escape underscores.
- **Heading Structure**: Use `###` for daily update headers, `####` for subsections, and bullet lists (`- **Label**: Description`).

## Drafting Updates

- **Web Entry**: Hack Week has no public programmatic write API for project descriptions. Draft updates in full markdown for user review and web UI entry.
- **Content**: Keep updates fact-dense, quantitative, and milestone-oriented: lines changed, tests passing, CI workflow status, architectural decisions, and unblocked bottlenecks.
