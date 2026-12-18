#!/usr/bin/env python3
"""Check plan files against the contract the global AGENTS.md states."""

import argparse
import pathlib
import re
import sys

NAME = re.compile(r"^(\d{3})_[a-z0-9_]+\.md$")
LIFECYCLE = ("wip", "review", "completed")
REQUIRED = ("## Approvals", "## Gates", "## Session starter")
DATE = re.compile(r"\d{4}-\d{2}-\d{2}")
LINK = re.compile(r"\]\(([^)#]+\.md)\)")
STATUS_PREFIX = {"completed": "completed", "review": "done|review"}
# Files that live in the plans dir but are not plans: the backlog and docs.
NON_PLAN = {"todo.md", "README.md"}


def plans(root):
    for path in sorted(root.rglob("*.md")):
        if path.name in NON_PLAN:
            continue
        yield path, path.parent.relative_to(root).as_posix()


def check(root):
    problems = []
    names = {}
    entries = list(root.iterdir())
    for entry in sorted(entries):
        if entry.is_file() and entry.suffix == ".md":
            continue
        if entry.is_dir() and entry.name in LIFECYCLE:
            continue
        problems.append(f"{entry.name}: not a plan file and not one of {', '.join(LIFECYCLE)}/")

    checked = 0
    for path, directory in plans(root):
        checked += 1
        where = path.relative_to(root).as_posix()
        match = NAME.match(path.name)
        if not match:
            problems.append(f"{where}: name is not NNN_<snake_case>.md")
        else:
            names.setdefault(match.group(1), []).append(where)
        text = path.read_text()
        lines = text.splitlines()
        if not lines or not lines[0].startswith("# "):
            problems.append(f"{where}: no H1 on the first line")
        status = next((line for line in lines[:6] if line.startswith("Status:")), None)
        if status is None:
            problems.append(f"{where}: no Status: line below the H1")
        else:
            value = status.removeprefix("Status:").strip()
            if not value:
                problems.append(f"{where}: Status: line is empty")
            expected = STATUS_PREFIX.get(directory)
            if expected and not re.match(rf"^({expected})\b", value):
                problems.append(f"{where}: in {directory}/ the status must start with {expected!r}")
        for section in REQUIRED:
            if not re.search(rf"^{re.escape(section)}$", text, re.M):
                problems.append(f"{where}: missing {section}")
        blocked_header = re.search(r"^## Blocked$", text, re.M)
        if blocked_header:
            blocked = text[blocked_header.end():].split("\n## ", 1)[0]
            if not DATE.search(blocked):
                problems.append(f"{where}: ## Blocked without a recorded date")
            if "`" not in blocked:
                problems.append(f"{where}: ## Blocked without a read-only verification command")
        for target in LINK.findall(text):
            if not any(root.rglob(pathlib.PurePath(target).name)) and not (path.parent / target).exists():
                problems.append(f"{where}: link to {target} does not resolve")

    for prefix, where in sorted(names.items()):
        if len(where) > 1:
            problems.append(f"{prefix}: prefix used by {', '.join(where)}")
    for problem in problems:
        print(problem)
    print(f"{checked} plans checked, {len(problems)} problems")
    return 1 if problems else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plans_dir", nargs="?", default="tasks", type=pathlib.Path)
    args = parser.parse_args()
    root = args.plans_dir
    if not root.is_dir():
        print(f"{root}: not a directory", file=sys.stderr)
        return 2
    return check(root)


if __name__ == "__main__":
    sys.exit(main())
