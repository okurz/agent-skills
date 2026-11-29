#!/usr/bin/env python3
"""Check the invariants that keep the skill set loadable and documented."""

import pathlib
import re
import sys

NAME = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")


def frontmatter(text):
    match = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not match:
        return None
    fields = {}
    for line in match.group(1).splitlines():
        key, sep, value = line.partition(":")
        if sep and not line.startswith((" ", "\t")):
            fields[key.strip()] = value.strip()
    return fields


def main():
    root = pathlib.Path(__file__).resolve().parent.parent
    readme = (root / "README.md").read_text()
    problems = []
    seen = {}
    skill_files = sorted(root.glob("skills/*/SKILL.md"))
    for path in skill_files:
        skill = path.parent.name
        fields = frontmatter(path.read_text())
        if fields is None:
            problems.append(f"{skill}: no frontmatter block")
            continue
        name = fields.get("name", "")
        description = fields.get("description", "")
        if name != skill:
            problems.append(f"{skill}: frontmatter name is {name!r}, directory is {skill!r}")
        if not NAME.match(name) or len(name) > 64:
            problems.append(f"{skill}: name is not lowercase alphanumeric with single hyphens, max 64 chars")
        if not description.startswith("Use"):
            problems.append(f"{skill}: description does not start with 'Use'")
        if not 10 <= len(description) <= 1024:
            problems.append(f"{skill}: description is {len(description)} chars, want 10 to 1024")
        if name in seen:
            problems.append(f"{skill}: duplicate name, also used by {seen[name]}")
        seen[name] = skill
        if f"skills/{skill}/SKILL.md" not in readme:
            problems.append(f"{skill}: not linked from README.md")
    directories = {p.name for p in (root / "skills").iterdir() if p.is_dir()}
    for directory in sorted(directories - {p.parent.name for p in skill_files}):
        problems.append(f"{directory}: skill directory without SKILL.md")
    for problem in problems:
        print(problem)
    print(f"{len(skill_files)} skills checked, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
