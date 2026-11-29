#!/usr/bin/env python3
"""Turn a reviewer's answer into findings that a script can gate on."""

import argparse
import json
import pathlib
import re
import sys

SEVERITIES = ("blocker", "should-fix", "nit")
RANK = {name: rank for rank, name in enumerate(SEVERITIES)}
FENCE = re.compile(r"```(?:json)?\s*(.*?)```", re.S)


def extract(text):
    for candidate in [match.group(1) for match in FENCE.finditer(text)] + [text]:
        start = candidate.find("[")
        end = candidate.rfind("]")
        if start == -1 or end < start:
            continue
        try:
            parsed = json.loads(candidate[start : end + 1])
        except json.JSONDecodeError:
            continue
        if isinstance(parsed, list):
            return parsed
    return None


def line_count(path):
    try:
        return len(path.read_text(errors="replace").splitlines())
    except OSError:
        return 0


def validate(raw, tree, changed):
    file = str(raw.get("file", "")).strip()
    claim = str(raw.get("claim", "")).strip()
    severity = str(raw.get("severity", "")).strip()
    try:
        line = int(raw.get("line", 0))
    except (TypeError, ValueError):
        return None, "line is not a number"
    if severity not in RANK:
        return None, f"severity {severity!r} is not one of {', '.join(SEVERITIES)}"
    if not claim:
        return None, "empty claim"
    if len(claim) > 400:
        claim = claim[:397] + "..."
    if file not in changed:
        return None, f"{file} is not in the diff"
    limit = line_count(tree / file)
    if limit and not 1 <= line <= limit:
        return None, f"{file}:{line} is outside the new file ({limit} lines)"
    return {"file": file, "line": line, "severity": severity, "claim": claim}, None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--answer", required=True, type=pathlib.Path)
    parser.add_argument("--tree", required=True, type=pathlib.Path)
    parser.add_argument("--changed", required=True, type=pathlib.Path)
    parser.add_argument("--fail-on", default="blocker", choices=(*SEVERITIES, "never"))
    parser.add_argument("--out", type=pathlib.Path)
    args = parser.parse_args()

    changed = {line.strip() for line in args.changed.read_text().splitlines() if line.strip()}
    raw = extract(args.answer.read_text())
    if raw is None:
        print("no JSON array in the reviewer's answer", file=sys.stderr)
        return 2

    findings, dropped = [], []
    for entry in raw:
        if not isinstance(entry, dict):
            dropped.append("not an object")
            continue
        finding, reason = validate(entry, args.tree, changed)
        if finding:
            findings.append(finding)
        else:
            dropped.append(reason)

    findings.sort(key=lambda item: (-RANK[item["severity"]], item["file"], item["line"]))
    lines = [json.dumps(item, sort_keys=True) for item in findings]
    if args.out:
        args.out.write_text("".join(line + "\n" for line in lines))
    else:
        sys.stdout.write("".join(line + "\n" for line in lines))

    counts = {name: sum(1 for item in findings if item["severity"] == name) for name in SEVERITIES}
    summary = ", ".join(f"{name}={count}" for name, count in counts.items() if count)
    print(
        f"{len(findings)} findings ({summary or 'none'}), {len(dropped)} dropped",
        file=sys.stderr,
    )
    for reason in dropped:
        print(f"dropped: {reason}", file=sys.stderr)

    if args.fail_on == "never" or not findings:
        return 0
    worst = min(RANK[item["severity"]] for item in findings)
    return 1 if worst <= RANK[args.fail_on] else 0


if __name__ == "__main__":
    sys.exit(main())
