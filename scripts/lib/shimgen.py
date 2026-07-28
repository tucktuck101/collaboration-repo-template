#!/usr/bin/env python3
"""Generate the thin vendor instruction shims from `.agents/adapters/`.

One canonical instruction file (`AGENTS.md`) plus one shared shim body
(`.agents/adapters/_shim-core.md`) plus a small vendor-specific block per
adapter produces every vendor file. That way a vendor shim cannot quietly
acquire its own policy: the only hand-written part is the block between
`<!-- shim:begin -->` and `<!-- shim:end -->` in the adapter.

Used by `scripts/sync-agent-instructions` (write) and
`scripts/check-agent-instructions` (drift check).
"""

from __future__ import annotations

import difflib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import miniyaml  # noqa: E402

BEGIN = "<!-- shim:begin -->"
END = "<!-- shim:end -->"

BANNER = """<!--
  GENERATED FILE — DO NOT EDIT BY HAND.

  Source:      {source}
  Shared body: .agents/adapters/_shim-core.md
  Regenerate:  ./scripts/sync-agent-instructions
  Drift check: ./scripts/check-agent-instructions

  Canonical instructions live in AGENTS.md. This shim must never redefine
  project architecture or collaboration policy.
-->"""


class ShimError(Exception):
    pass


def _read(path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8") as handle:
            return handle.read()
    except OSError as exc:
        raise ShimError(f"cannot read {path}: {exc}") from exc


def _frontmatter(text: str, path: str) -> tuple[dict, str]:
    lines = text.split("\n")
    if not lines or lines[0].strip() != "---":
        raise ShimError(f"{path}: adapter must start with YAML frontmatter")
    for index in range(1, len(lines)):
        # Only an unindented '---' closes the block. An indented one belongs to
        # a block scalar — the Cursor adapter's `preamble` contains exactly that.
        if lines[index].rstrip() == "---":
            try:
                data = miniyaml.loads("\n".join(lines[1:index])) or {}
            except miniyaml.YAMLError as exc:
                raise ShimError(f"{path}: invalid frontmatter: {exc}") from exc
            return data, "\n".join(lines[index + 1 :])
    raise ShimError(f"{path}: unterminated frontmatter")


def adapters(root: str) -> list[str]:
    adapter_dir = os.path.join(root, ".agents", "adapters")
    if not os.path.isdir(adapter_dir):
        raise ShimError(f"missing adapter directory: {adapter_dir}")
    names = [
        name
        for name in sorted(os.listdir(adapter_dir))
        if name.endswith(".md") and not name.startswith("_") and name != "README.md"
    ]
    return [os.path.join(adapter_dir, name) for name in names]


def render(root: str, adapter_path: str) -> tuple[str, str]:
    """Return (output_path, rendered_text) for one adapter."""
    text = _read(adapter_path)
    meta, body = _frontmatter(text, adapter_path)
    rel_source = os.path.relpath(adapter_path, root)
    for field in ("vendor", "title", "generates"):
        if not meta.get(field):
            raise ShimError(f"{rel_source}: frontmatter is missing '{field}'")
    if BEGIN not in body or END not in body:
        raise ShimError(f"{rel_source}: missing {BEGIN} ... {END} block")
    block = body.split(BEGIN, 1)[1].split(END, 1)[0].strip("\n")
    core = _read(os.path.join(root, ".agents", "adapters", "_shim-core.md")).strip("\n")

    preamble = (meta.get("preamble") or "").strip("\n")
    parts = []
    if preamble:
        parts.append(preamble)
    parts.append(BANNER.format(source=rel_source))
    parts.append(f"# {meta['title']}")
    parts.append(core)
    parts.append(block)
    rendered = "\n\n".join(parts).rstrip("\n") + "\n"
    return os.path.join(root, str(meta["generates"])), rendered


def write_all(root: str) -> list[str]:
    """Write every shim. Returns the list of files that changed."""
    changed = []
    for adapter in adapters(root):
        target, rendered = render(root, adapter)
        existing = None
        if os.path.exists(target):
            existing = _read(target)
        if existing != rendered:
            os.makedirs(os.path.dirname(target) or ".", exist_ok=True)
            with open(target, "w", encoding="utf-8") as handle:
                handle.write(rendered)
            changed.append(os.path.relpath(target, root))
    return changed


def check_all(root: str) -> list[str]:
    """Return a list of human-readable drift reports (empty means in sync)."""
    problems = []
    for adapter in adapters(root):
        target, rendered = render(root, adapter)
        rel_target = os.path.relpath(target, root)
        if not os.path.exists(target):
            problems.append(f"{rel_target}: missing (run ./scripts/sync-agent-instructions)")
            continue
        existing = _read(target)
        if existing != rendered:
            diff = "\n".join(
                list(
                    difflib.unified_diff(
                        existing.split("\n"),
                        rendered.split("\n"),
                        fromfile=f"{rel_target} (committed)",
                        tofile=f"{rel_target} (regenerated)",
                        lineterm="",
                    )
                )[:40]
            )
            problems.append(f"{rel_target}: drifted from its adapter\n{diff}")
    return problems


def main(argv: list[str]) -> int:
    root = os.environ.get("REPO_ROOT") or os.getcwd()
    mode = argv[0] if argv else "--check"
    try:
        if mode == "--write":
            changed = write_all(root)
            for path in changed:
                print(f"updated {path}")
            if not changed:
                print("all vendor shims already up to date")
            return 0
        if mode == "--check":
            problems = check_all(root)
            for problem in problems:
                print(problem, file=sys.stderr)
            return 1 if problems else 0
        if mode == "--list":
            for adapter in adapters(root):
                target, _ = render(root, adapter)
                print(f"{os.path.relpath(adapter, root)} -> {os.path.relpath(target, root)}")
            return 0
    except ShimError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 2
    print("usage: shimgen.py [--write|--check|--list]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
