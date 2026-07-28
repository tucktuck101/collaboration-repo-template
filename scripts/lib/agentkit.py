#!/usr/bin/env python3
"""Structured-data helpers used by the Bash scripts in `scripts/`.

The Bash scripts own control flow, exit codes and messages. This module owns
the fiddly parts that Bash does badly: parsing YAML, reading Markdown
frontmatter, validating against JSON Schema and inspecting Markdown headings.

Every subcommand prints human-readable errors to stderr and exits non-zero on
failure, so callers can simply check the exit status.

Run `python3 scripts/lib/agentkit.py --help` for the subcommand list.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import jsonschema_mini  # noqa: E402
import miniyaml  # noqa: E402

PLACEHOLDER_RE = re.compile(r"<[A-Z][A-Z0-9_ -]{2,}>|TODO\(FILL\)|\bFILL_ME\b")


def _fail(message: str) -> None:
    print(f"error: {message}", file=sys.stderr)
    raise SystemExit(1)


def _read(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8") as handle:
            return handle.read()
    except OSError as exc:
        _fail(f"cannot read {path}: {exc}")
        raise  # unreachable, keeps type checkers happy


def split_frontmatter(text: str, path: str) -> tuple[str, str]:
    """Return (frontmatter_yaml, body). Fails if no frontmatter block exists."""
    lines = text.split("\n")
    if not lines or lines[0].strip() != "---":
        _fail(f"{path}: missing YAML frontmatter (file must start with '---')")
    for index in range(1, len(lines)):
        # Only an unindented delimiter closes the block; an indented one is
        # part of a block scalar inside the frontmatter.
        if lines[index].rstrip() in ("---", "..."):
            return "\n".join(lines[1:index]), "\n".join(lines[index + 1 :])
    _fail(f"{path}: unterminated YAML frontmatter (no closing '---')")
    raise SystemExit(1)


def load_data(path: str, kind: str):
    text = _read(path)
    try:
        if kind == "json":
            return json.loads(text)
        if kind == "frontmatter":
            return miniyaml.loads(split_frontmatter(text, path)[0]) or {}
        return miniyaml.loads(text)
    except miniyaml.YAMLError as exc:
        _fail(f"{path}: {exc}")
    except json.JSONDecodeError as exc:
        _fail(f"{path}: invalid JSON: {exc}")
    raise SystemExit(1)


def guess_kind(path: str) -> str:
    lower = path.lower()
    if lower.endswith(".json"):
        return "json"
    if lower.endswith((".md", ".mdc", ".markdown")):
        return "frontmatter"
    return "yaml"


# -- subcommands ----------------------------------------------------------


def cmd_yaml(args) -> int:
    failures = 0
    for path in args.paths:
        try:
            data = miniyaml.load(path)
        except miniyaml.YAMLError as exc:
            print(f"FAIL {path}: {exc}", file=sys.stderr)
            failures += 1
            continue
        except OSError as exc:
            print(f"FAIL {path}: {exc}", file=sys.stderr)
            failures += 1
            continue
        if args.print_json:
            print(json.dumps(data, indent=2, sort_keys=False))
        elif not args.quiet:
            print(f"ok   {path}")
    return 1 if failures else 0


def cmd_json(args) -> int:
    failures = 0
    for path in args.paths:
        try:
            with open(path, "r", encoding="utf-8") as handle:
                json.load(handle)
        except (OSError, json.JSONDecodeError) as exc:
            print(f"FAIL {path}: {exc}", file=sys.stderr)
            failures += 1
            continue
        if not args.quiet:
            print(f"ok   {path}")
    return 1 if failures else 0


def cmd_frontmatter(args) -> int:
    data = load_data(args.path, "frontmatter")
    if not isinstance(data, dict):
        _fail(f"{args.path}: frontmatter must be a mapping")
    print(json.dumps(data, indent=2))
    return 0


def cmd_get(args) -> int:
    data = load_data(args.path, args.kind or guess_kind(args.path))
    node = data
    for part in args.key.split("."):
        if part == "":
            continue
        if isinstance(node, list):
            try:
                node = node[int(part)]
            except (ValueError, IndexError):
                node = None
        elif isinstance(node, dict):
            node = node.get(part)
        else:
            node = None
        if node is None:
            break
    if node is None:
        if args.default is not None:
            print(args.default)
            return 0
        print(f"error: {args.path}: key {args.key!r} not found", file=sys.stderr)
        return 1
    if isinstance(node, (dict, list)):
        print(json.dumps(node))
    elif isinstance(node, bool):
        print("true" if node else "false")
    else:
        print(node)
    return 0


def cmd_keys(args) -> int:
    data = load_data(args.path, args.kind or guess_kind(args.path))
    node = data
    for part in args.key.split("."):
        if part == "" or node is None:
            continue
        node = node.get(part) if isinstance(node, dict) else None
    if isinstance(node, dict):
        for key in node:
            print(key)
        return 0
    if isinstance(node, list):
        for item in node:
            if isinstance(item, dict) and "name" in item:
                print(item["name"])
            elif isinstance(item, (str, int)):
                print(item)
        return 0
    print(f"error: {args.path}: {args.key!r} is not a mapping or list", file=sys.stderr)
    return 1


def cmd_validate(args) -> int:
    kind = args.kind or guess_kind(args.data)
    instance = load_data(args.data, kind)
    try:
        errors = jsonschema_mini.validate_file(instance, args.schema, args.label or "")
    except jsonschema_mini.SchemaError as exc:
        _fail(f"{args.schema}: {exc}")
        raise SystemExit(1)
    except (OSError, json.JSONDecodeError) as exc:
        _fail(f"{args.schema}: {exc}")
        raise SystemExit(1)
    if errors:
        print(f"FAIL {args.data} (schema: {args.schema})", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1
    if not args.quiet:
        print(f"ok   {args.data}")
    return 0


def cmd_sections(args) -> int:
    text = _read(args.path)
    headings = {
        re.sub(r"\s+", " ", line.lstrip("#").strip()).strip().lower()
        for line in text.split("\n")
        if line.startswith("#")
    }
    missing = [
        section
        for section in args.section
        if section.strip().lower() not in headings
    ]
    if missing:
        print(f"FAIL {args.path}: missing required section(s):", file=sys.stderr)
        for section in missing:
            print(f"  - {section}", file=sys.stderr)
        return 1
    if not args.quiet:
        print(f"ok   {args.path}")
    return 0


def cmd_placeholders(args) -> int:
    text = _read(args.path)
    allowed = set(args.allow or [])
    hits = []
    for number, line in enumerate(text.split("\n"), start=1):
        if line.lstrip().startswith("<!--"):
            continue
        for match in PLACEHOLDER_RE.finditer(line):
            token = match.group(0)
            if token in allowed:
                continue
            hits.append((number, token, line.strip()))
    if hits:
        print(f"FAIL {args.path}: unresolved template placeholders:", file=sys.stderr)
        for number, token, line in hits:
            print(f"  - line {number}: {token} :: {line[:100]}", file=sys.stderr)
        return 1
    if not args.quiet:
        print(f"ok   {args.path}")
    return 0


def cmd_workflow_audit(args) -> int:
    """Audit a GitHub Actions workflow for permissions and action pinning."""
    problems: list[str] = []
    warnings: list[str] = []
    for path in args.paths:
        try:
            data = miniyaml.load(path)
        except (miniyaml.YAMLError, OSError) as exc:
            problems.append(f"{path}: cannot parse: {exc}")
            continue
        if not isinstance(data, dict):
            problems.append(f"{path}: workflow must be a mapping")
            continue
        top = data.get("permissions")
        jobs = data.get("jobs") or {}
        if top is None:
            job_perms = all(
                isinstance(job, dict) and "permissions" in job for job in jobs.values()
            ) and bool(jobs)
            if not job_perms:
                problems.append(f"{path}: no explicit 'permissions:' block")
        if top == "write-all" or top == "read-all":
            problems.append(f"{path}: permissions '{top}' is too broad")
        for scope, level in (top or {}).items() if isinstance(top, dict) else []:
            if level == "write" and scope not in args.allow_write:
                problems.append(
                    f"{path}: top-level permission '{scope}: write' is not allowlisted"
                )
        for job_name, job in jobs.items() if isinstance(jobs, dict) else []:
            if not isinstance(job, dict):
                continue
            perms = job.get("permissions")
            if isinstance(perms, str) and perms in ("write-all", "read-all"):
                problems.append(f"{path}: job '{job_name}' permissions '{perms}' is too broad")
            for step in job.get("steps") or []:
                if not isinstance(step, dict):
                    continue
                uses = step.get("uses")
                if not isinstance(uses, str):
                    continue
                if uses.startswith("./") or uses.startswith("docker://"):
                    continue
                owner = uses.split("/", 1)[0]
                ref = uses.rsplit("@", 1)[-1] if "@" in uses else ""
                pinned = bool(re.fullmatch(r"[0-9a-f]{40}", ref))
                if pinned:
                    continue
                if owner in ("actions", "github"):
                    warnings.append(
                        f"{path}: '{uses}' uses a tag, not a commit SHA "
                        "(acceptable for first-party actions; pin before production use)"
                    )
                else:
                    problems.append(
                        f"{path}: third-party action '{uses}' is not pinned to a commit SHA"
                    )
    for warning in warnings:
        print(f"warn {warning}", file=sys.stderr)
    if problems:
        for problem in problems:
            print(f"FAIL {problem}", file=sys.stderr)
        return 1
    if not args.quiet:
        print(f"ok   audited {len(args.paths)} workflow file(s)")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="agentkit",
        description="Structured-data helpers for the repository scripts.",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p = sub.add_parser("yaml", help="parse YAML files, reporting syntax errors")
    p.add_argument("paths", nargs="+")
    p.add_argument("--print-json", action="store_true")
    p.add_argument("--quiet", action="store_true")
    p.set_defaults(func=cmd_yaml)

    p = sub.add_parser("json", help="parse JSON files, reporting syntax errors")
    p.add_argument("paths", nargs="+")
    p.add_argument("--quiet", action="store_true")
    p.set_defaults(func=cmd_json)

    p = sub.add_parser("frontmatter", help="print Markdown frontmatter as JSON")
    p.add_argument("path")
    p.set_defaults(func=cmd_frontmatter)

    p = sub.add_parser("get", help="print one value from a YAML/JSON/frontmatter file")
    p.add_argument("path")
    p.add_argument("key", help="dotted key path, e.g. roles.planner.access")
    p.add_argument("--kind", choices=["yaml", "json", "frontmatter"])
    p.add_argument("--default")
    p.set_defaults(func=cmd_get)

    p = sub.add_parser("keys", help="list keys of a mapping (or names of a list)")
    p.add_argument("path")
    p.add_argument("key", nargs="?", default="")
    p.add_argument("--kind", choices=["yaml", "json", "frontmatter"])
    p.set_defaults(func=cmd_keys)

    p = sub.add_parser("validate", help="validate a file against a JSON Schema")
    p.add_argument("--schema", required=True)
    p.add_argument("--data", required=True)
    p.add_argument("--kind", choices=["yaml", "json", "frontmatter"])
    p.add_argument("--label", default="")
    p.add_argument("--quiet", action="store_true")
    p.set_defaults(func=cmd_validate)

    p = sub.add_parser("sections", help="assert that Markdown headings exist")
    p.add_argument("path")
    p.add_argument("--section", action="append", required=True)
    p.add_argument("--quiet", action="store_true")
    p.set_defaults(func=cmd_sections)

    p = sub.add_parser("placeholders", help="detect unresolved template placeholders")
    p.add_argument("path")
    p.add_argument("--allow", action="append")
    p.add_argument("--quiet", action="store_true")
    p.set_defaults(func=cmd_placeholders)

    p = sub.add_parser("workflow-audit", help="audit workflow permissions and pinning")
    p.add_argument("paths", nargs="+")
    p.add_argument("--allow-write", action="append", default=[])
    p.add_argument("--quiet", action="store_true")
    p.set_defaults(func=cmd_workflow_audit)

    return parser


def main(argv: list[str]) -> int:
    args = build_parser().parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
