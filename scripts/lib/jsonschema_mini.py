"""Minimal JSON Schema validator (pure Python standard library).

Why this exists
---------------
The contracts in `.agents/contracts/` are ordinary JSON Schema documents. This
module validates data against the subset of keywords those contracts use, so
the template can be validated with no npm/pip install step. When a project
already depends on a full validator (for example `ajv` or `check-jsonschema`),
prefer it — this module is the dependency-free fallback, not a replacement.

Supported keywords
------------------
$ref (local "#/$defs/..." only), $defs, type, enum, const, required,
properties, patternProperties, additionalProperties, items, prefixItems,
minItems, maxItems, uniqueItems, minLength, maxLength, pattern, minimum,
maximum, allOf, anyOf, oneOf, not, format (date, date-time, uri only).

Anything else is ignored rather than silently failing, which keeps the
fallback honest: it can report violations, it never claims completeness.
"""

from __future__ import annotations

import json
import re
from datetime import date, datetime

__all__ = ["validate", "validate_file", "SchemaError"]


class SchemaError(Exception):
    """Raised when the schema document itself cannot be used."""


_TYPES = {
    "object": dict,
    "array": list,
    "string": str,
    "number": (int, float),
    "integer": int,
    "boolean": bool,
    "null": type(None),
}


def _type_ok(value, expected: str) -> bool:
    if expected == "integer":
        return isinstance(value, int) and not isinstance(value, bool)
    if expected == "number":
        return isinstance(value, (int, float)) and not isinstance(value, bool)
    if expected == "boolean":
        return isinstance(value, bool)
    py = _TYPES.get(expected)
    if py is None:
        raise SchemaError(f"unknown type {expected!r} in schema")
    return isinstance(value, py)


def _resolve(root: dict, ref: str) -> dict:
    if not ref.startswith("#"):
        raise SchemaError(f"only local $ref is supported, got {ref!r}")
    node = root
    for part in ref.lstrip("#/").split("/"):
        if part == "":
            continue
        part = part.replace("~1", "/").replace("~0", "~")
        if not isinstance(node, dict) or part not in node:
            raise SchemaError(f"cannot resolve $ref {ref!r}")
        node = node[part]
    return node


def _check_format(value: str, fmt: str) -> bool:
    try:
        if fmt == "date":
            date.fromisoformat(value)
        elif fmt == "date-time":
            datetime.fromisoformat(value.replace("Z", "+00:00"))
        elif fmt == "uri":
            return bool(re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*:", value))
        return True
    except ValueError:
        return False


def _validate(value, schema, root, path: str, errors: list[str]) -> None:
    if schema is True or schema == {}:
        return
    if schema is False:
        errors.append(f"{path}: value is not allowed here")
        return
    if not isinstance(schema, dict):
        raise SchemaError(f"invalid schema node at {path}")

    if "$ref" in schema:
        _validate(value, _resolve(root, schema["$ref"]), root, path, errors)
        return

    if "type" in schema:
        expected = schema["type"]
        options = expected if isinstance(expected, list) else [expected]
        if not any(_type_ok(value, option) for option in options):
            errors.append(f"{path}: expected type {'|'.join(options)}, got {_name(value)}")
            return

    if "enum" in schema and value not in schema["enum"]:
        allowed = ", ".join(json.dumps(item) for item in schema["enum"])
        errors.append(f"{path}: {json.dumps(value)} is not one of [{allowed}]")
    if "const" in schema and value != schema["const"]:
        errors.append(f"{path}: expected constant {json.dumps(schema['const'])}")

    for key, combinator in (("allOf", all), ("anyOf", any), ("oneOf", None)):
        if key not in schema:
            continue
        results = []
        for index, sub in enumerate(schema[key]):
            sub_errors: list[str] = []
            _validate(value, sub, root, path, sub_errors)
            results.append(sub_errors)
        passed = [r for r in results if not r]
        if key == "allOf":
            for sub_errors in results:
                errors.extend(sub_errors)
        elif key == "anyOf" and not passed:
            errors.append(f"{path}: does not match any allowed variant")
        elif key == "oneOf" and len(passed) != 1:
            errors.append(f"{path}: must match exactly one variant (matched {len(passed)})")

    if "not" in schema:
        sub_errors: list[str] = []
        _validate(value, schema["not"], root, path, sub_errors)
        if not sub_errors:
            errors.append(f"{path}: value is explicitly disallowed")

    if isinstance(value, str):
        if "minLength" in schema and len(value) < schema["minLength"]:
            errors.append(f"{path}: shorter than minLength {schema['minLength']}")
        if "maxLength" in schema and len(value) > schema["maxLength"]:
            errors.append(f"{path}: longer than maxLength {schema['maxLength']}")
        if "pattern" in schema and not re.search(schema["pattern"], value):
            errors.append(f"{path}: {value!r} does not match pattern {schema['pattern']}")
        if "format" in schema and not _check_format(value, schema["format"]):
            errors.append(f"{path}: {value!r} is not a valid {schema['format']}")

    if isinstance(value, (int, float)) and not isinstance(value, bool):
        if "minimum" in schema and value < schema["minimum"]:
            errors.append(f"{path}: less than minimum {schema['minimum']}")
        if "maximum" in schema and value > schema["maximum"]:
            errors.append(f"{path}: greater than maximum {schema['maximum']}")

    if isinstance(value, list):
        if "minItems" in schema and len(value) < schema["minItems"]:
            errors.append(f"{path}: fewer than minItems {schema['minItems']}")
        if "maxItems" in schema and len(value) > schema["maxItems"]:
            errors.append(f"{path}: more than maxItems {schema['maxItems']}")
        if schema.get("uniqueItems"):
            seen = [json.dumps(item, sort_keys=True) for item in value]
            if len(set(seen)) != len(seen):
                errors.append(f"{path}: items must be unique")
        prefix = schema.get("prefixItems", [])
        for index, item in enumerate(value):
            if index < len(prefix):
                _validate(item, prefix[index], root, f"{path}[{index}]", errors)
            elif "items" in schema:
                _validate(item, schema["items"], root, f"{path}[{index}]", errors)

    if isinstance(value, dict):
        for key in schema.get("required", []):
            if key not in value:
                errors.append(f"{path}: missing required property {key!r}")
        properties = schema.get("properties", {})
        patterns = schema.get("patternProperties", {})
        additional = schema.get("additionalProperties", True)
        for key, item in value.items():
            child = f"{path}.{key}" if path else key
            matched = False
            if key in properties:
                _validate(item, properties[key], root, child, errors)
                matched = True
            for pattern, sub in patterns.items():
                if re.search(pattern, key):
                    _validate(item, sub, root, child, errors)
                    matched = True
            if not matched:
                if additional is False:
                    errors.append(f"{path}: unexpected property {key!r}")
                elif isinstance(additional, dict):
                    _validate(item, additional, root, child, errors)


def _name(value) -> str:
    if value is None:
        return "null"
    if isinstance(value, bool):
        return "boolean"
    if isinstance(value, dict):
        return "object"
    if isinstance(value, list):
        return "array"
    if isinstance(value, str):
        return "string"
    if isinstance(value, int):
        return "integer"
    return "number"


def validate(instance, schema: dict, root_path: str = "") -> list[str]:
    """Return a list of human-readable validation errors (empty means valid)."""
    errors: list[str] = []
    _validate(instance, schema, schema, root_path, errors)
    return errors


def validate_file(instance, schema_path: str, root_path: str = "") -> list[str]:
    with open(schema_path, "r", encoding="utf-8") as handle:
        schema = json.load(handle)
    return validate(instance, schema, root_path)
