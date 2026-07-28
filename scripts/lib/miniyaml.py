"""Minimal YAML-subset parser (pure Python standard library).

Why this exists
---------------
This template must be validatable on a laptop or in CI without installing
PyYAML, `yq`, or any other runtime dependency. It only ever needs to read the
YAML that this repository itself authors: manifests, role definitions, task
contracts, Markdown frontmatter, GitHub Issue Forms and GitHub Actions
workflows.

Supported subset
----------------
* block mappings and block sequences, nested by indentation
* sequences of mappings (``- key: value``)
* plain, single-quoted and double-quoted scalars
* block scalars (``|``, ``|-``, ``|+``, ``>``, ``>-``, ``>+``)
* simple flow collections (``[a, b]``, ``{a: b}``)
* comments, blank lines and a leading ``---`` document marker
* duplicate-key detection (reported as an error, which is the point)

Deliberately NOT supported: anchors/aliases, tags, multiple documents,
complex keys, nested flow collections more than one level deep.

If a project needs full YAML, install `yq` or PyYAML; `scripts/doctor` reports
their availability and the validation scripts prefer them when present.
"""

from __future__ import annotations

import re

__all__ = ["YAMLError", "load", "loads"]


class YAMLError(Exception):
    """Raised for malformed input, with a line number where known."""

    def __init__(self, message: str, lineno: int | None = None) -> None:
        self.lineno = lineno
        if lineno is not None:
            message = f"line {lineno}: {message}"
        super().__init__(message)


# A colon only ends a key when it is followed by whitespace or end of line, so
# keys may themselves contain colons (`area:agent-system:` is one key).
_KEY_RE = re.compile(
    r"^(?P<key>(?:\"[^\"]*\")|(?:'[^']*')|(?:[^#]+?))\s*:(?P<rest>[ \t].*|)$"
)
_BLOCK_RE = re.compile(r"^(?P<style>[|>])(?P<chomp>[+-]?)(?P<indent>[0-9]*)$")


def _indent_of(line: str) -> int:
    return len(line) - len(line.lstrip(" "))


def _is_blank(line: str) -> bool:
    stripped = line.strip()
    return stripped == "" or stripped.startswith("#")


class _Parser:
    def __init__(self, text: str) -> None:
        # Keep a mutable copy: sequence parsing blanks out the "-" marker so the
        # remainder of the line can be re-parsed as a mapping or scalar.
        self.lines = text.replace("\r\n", "\n").replace("\r", "\n").split("\n")
        for n, line in enumerate(self.lines, start=1):
            if "\t" in line[: _indent_of(line) + 1]:
                raise YAMLError("tab character used for indentation", n)
        self.i = 0

    # -- line helpers -----------------------------------------------------
    def _skip_blanks(self) -> None:
        while self.i < len(self.lines) and _is_blank(self.lines[self.i]):
            self.i += 1

    def _eof(self) -> bool:
        self._skip_blanks()
        return self.i >= len(self.lines)

    # -- entry point ------------------------------------------------------
    def parse(self):
        self._skip_blanks()
        if self.i < len(self.lines) and self.lines[self.i].strip() == "---":
            self.i += 1
        if self._eof():
            return None
        value = self._parse_node(_indent_of(self.lines[self.i]))
        self._skip_blanks()
        if self.i < len(self.lines):
            stripped = self.lines[self.i].strip()
            if stripped not in ("---", "..."):
                raise YAMLError(f"unexpected content: {stripped!r}", self.i + 1)
        return value

    def _parse_node(self, indent: int):
        self._skip_blanks()
        if self.i >= len(self.lines):
            return None
        line = self.lines[self.i]
        stripped = line.strip()
        if stripped == "-" or stripped.startswith("- "):
            return self._parse_sequence(indent)
        return self._parse_mapping(indent)

    # -- sequences --------------------------------------------------------
    def _parse_sequence(self, indent: int) -> list:
        items: list = []
        while True:
            self._skip_blanks()
            if self.i >= len(self.lines):
                break
            line = self.lines[self.i]
            cur = _indent_of(line)
            if cur < indent:
                break
            if cur > indent:
                raise YAMLError("unexpected indentation in sequence", self.i + 1)
            stripped = line.strip()
            if not (stripped == "-" or stripped.startswith("- ")):
                break
            dash_col = cur
            content_col = dash_col + 1
            while content_col < len(line) and line[content_col] == " ":
                content_col += 1
            remainder = line[content_col:].strip()
            if remainder == "" or remainder.startswith("#"):
                # Value lives on the following, more-indented lines.
                self.i += 1
                self._skip_blanks()
                if self.i < len(self.lines) and _indent_of(self.lines[self.i]) > dash_col:
                    items.append(self._parse_node(_indent_of(self.lines[self.i])))
                else:
                    items.append(None)
                continue
            # Blank out "- " so the rest of the line parses as a normal node.
            self.lines[self.i] = " " * content_col + line[content_col:]
            if _KEY_RE.match(remainder) and not _looks_like_scalar_with_colon(remainder):
                items.append(self._parse_mapping(content_col))
            else:
                lineno = self.i + 1
                self.i += 1
                items.append(self._parse_inline_value(remainder, dash_col, lineno))
        return items

    # -- mappings ---------------------------------------------------------
    def _parse_mapping(self, indent: int) -> dict:
        result: dict = {}
        while True:
            self._skip_blanks()
            if self.i >= len(self.lines):
                break
            line = self.lines[self.i]
            cur = _indent_of(line)
            if cur < indent:
                break
            if cur > indent:
                raise YAMLError("unexpected indentation in mapping", self.i + 1)
            stripped = line.strip()
            if stripped in ("---", "..."):
                break
            if stripped.startswith("- "):
                break
            match = _KEY_RE.match(stripped)
            if not match:
                raise YAMLError(f"expected 'key: value', found {stripped!r}", self.i + 1)
            key = _unquote(match.group("key").strip())
            if key in result:
                raise YAMLError(f"duplicate key {key!r}", self.i + 1)
            rest = match.group("rest").strip()
            lineno = self.i + 1
            self.i += 1
            block = _BLOCK_RE.match(rest) if rest else None
            if block:
                result[key] = self._parse_block_scalar(indent, block)
            elif rest == "" or rest.startswith("#"):
                self._skip_blanks()
                if self.i < len(self.lines) and _indent_of(self.lines[self.i]) > indent:
                    result[key] = self._parse_node(_indent_of(self.lines[self.i]))
                else:
                    result[key] = None
            else:
                result[key] = self._parse_inline_value(rest, indent, lineno)
        return result

    def _parse_inline_value(self, rest: str, indent: int, lineno: int):
        """Scalar on the same line, possibly continued by folded plain lines."""
        value = _parse_scalar(_strip_comment(rest), lineno)
        if not isinstance(value, str):
            return value
        parts = [value]
        while self.i < len(self.lines):
            nxt = self.lines[self.i]
            if _is_blank(nxt):
                break
            if _indent_of(nxt) <= indent:
                break
            candidate = nxt.strip()
            if candidate.startswith("- ") or _KEY_RE.match(candidate):
                raise YAMLError(
                    "unexpected indentation after scalar value "
                    "(multi-line values must use a block scalar: | or >)",
                    self.i + 1,
                )
            parts.append(candidate)
            self.i += 1
        return " ".join(parts)

    def _parse_block_scalar(self, indent: int, match: re.Match) -> str:
        style = match.group("style")
        chomp = match.group("chomp")
        explicit = match.group("indent")
        raw: list[str] = []
        block_indent = int(explicit) + indent if explicit else None
        while self.i < len(self.lines):
            line = self.lines[self.i]
            if line.strip() == "":
                raw.append("")
                self.i += 1
                continue
            cur = _indent_of(line)
            if cur <= indent:
                break
            if block_indent is None:
                block_indent = cur
            if cur < block_indent:
                break
            raw.append(line[block_indent:])
            self.i += 1
        while raw and raw[-1] == "":
            raw.pop()
        if style == "|":
            text = "\n".join(raw)
        else:
            folded: list[str] = []
            for piece in raw:
                if piece == "":
                    folded.append("\n")
                elif folded and folded[-1] not in ("", "\n"):
                    folded[-1] = folded[-1] + " " + piece
                else:
                    folded.append(piece)
            text = "".join(_join_folded(folded))
        if chomp == "-":
            return text
        return text + "\n" if text else text


def _join_folded(parts: list[str]) -> list[str]:
    out: list[str] = []
    for part in parts:
        if part == "\n":
            out.append("\n")
        else:
            if out and out[-1] != "\n":
                out.append(" ")
            out.append(part)
    return out


def _looks_like_scalar_with_colon(text: str) -> bool:
    """Distinguish ``- http://x`` (scalar) from ``- key: value`` (mapping)."""
    if text.startswith(("'", '"')):
        return True
    head = text.split(":", 1)[0]
    return "://" in text and " " not in head


def _strip_comment(text: str) -> str:
    if text.startswith(("'", '"')):
        quote = text[0]
        end = text.find(quote, 1)
        while end != -1 and text[end - 1] == "\\":
            end = text.find(quote, end + 1)
        if end != -1:
            tail = text[end + 1 :]
            hash_pos = tail.find("#")
            if hash_pos != -1:
                return text[: end + 1] + tail[:hash_pos].rstrip()
            return text
    out = []
    for idx, char in enumerate(text):
        if char == "#" and (idx == 0 or text[idx - 1] == " "):
            break
        out.append(char)
    return "".join(out).rstrip()


def _unquote(text: str) -> str:
    if len(text) >= 2 and text[0] == text[-1] and text[0] in "\"'":
        inner = text[1:-1]
        if text[0] == '"':
            return inner.replace('\\"', '"').replace("\\n", "\n").replace("\\\\", "\\")
        return inner.replace("''", "'")
    return text


_INT_RE = re.compile(r"^[-+]?[0-9]+$")
_FLOAT_RE = re.compile(r"^[-+]?(?:[0-9]*\.[0-9]+|[0-9]+\.[0-9]*)(?:[eE][-+]?[0-9]+)?$")


def _parse_scalar(text: str, lineno: int):
    text = text.strip()
    if text == "":
        return None
    if text[0] in "\"'":
        if len(text) < 2 or text[-1] != text[0]:
            raise YAMLError("unterminated quoted scalar", lineno)
        return _unquote(text)
    if text.startswith("[") and text.endswith("]"):
        body = text[1:-1].strip()
        if body == "":
            return []
        return [_parse_scalar(item, lineno) for item in _split_flow(body)]
    if text.startswith("{") and text.endswith("}"):
        body = text[1:-1].strip()
        result: dict = {}
        if body == "":
            return result
        for item in _split_flow(body):
            if ":" not in item:
                raise YAMLError(f"invalid flow mapping entry {item!r}", lineno)
            key, _, value = item.partition(":")
            result[_unquote(key.strip())] = _parse_scalar(value.strip(), lineno)
        return result
    lowered = text.lower()
    if lowered in ("null", "~"):
        return None
    if lowered in ("true", "yes", "on"):
        return True
    if lowered in ("false", "no", "off"):
        return False
    if _INT_RE.match(text):
        return int(text)
    if _FLOAT_RE.match(text):
        return float(text)
    return text


def _split_flow(body: str) -> list[str]:
    items: list[str] = []
    depth = 0
    quote = ""
    current: list[str] = []
    for char in body:
        if quote:
            current.append(char)
            if char == quote:
                quote = ""
            continue
        if char in "\"'":
            quote = char
            current.append(char)
        elif char in "[{":
            depth += 1
            current.append(char)
        elif char in "]}":
            depth -= 1
            current.append(char)
        elif char == "," and depth == 0:
            items.append("".join(current).strip())
            current = []
        else:
            current.append(char)
    tail = "".join(current).strip()
    if tail:
        items.append(tail)
    return items


def loads(text: str):
    """Parse a YAML string into Python data. Raises YAMLError."""
    return _Parser(text).parse()


def load(path: str):
    """Parse a YAML file into Python data. Raises YAMLError."""
    with open(path, "r", encoding="utf-8") as handle:
        return loads(handle.read())
