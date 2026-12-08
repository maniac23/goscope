#!/usr/bin/env python3
"""Keep the forecast rules and colours aligned across the design docs.

`DESIGN.md`, `.impeccable/design-full.md`, and `.impeccable/design.json` mirror
the same product design. Most prose differs by audience, so this check is
deliberately narrow: the forecast projection rules and every `forecast-*`
colour must agree in all three files.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DESIGN_MARKDOWN = (ROOT / "DESIGN.md", ROOT / ".impeccable/design-full.md")
DESIGN_JSON = ROOT / ".impeccable/design.json"

# Each prefix identifies one normative forecast sentence. The sentence itself
# is compared after removing the Markdown bullet and collapsing whitespace.
FORECAST_RULES = (
    "do draw the forecast on the same",
    "don't show a time-to-limit date",
)

COLORS_SECTION = re.compile(r"^colors:\n(.*?)^materials:", re.M | re.S)
COLOR_LINE = re.compile(r"^\s+([a-z0-9-]+):\s+\"?([^\"\n]+)\"?\s*$", re.M)
RGBA = re.compile(
    r"rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([0-9.]+)\s*)?\)"
)


def normalize(line: str) -> str:
    return re.sub(r"\s+", " ", line.strip()).casefold()


def bullet_text(line: str) -> str:
    stripped = line.strip()
    if stripped.startswith("- "):
        return stripped[2:].strip()
    return stripped


def rule_line(text: str, prefix: str, source: str) -> str:
    matches = []
    for line in text.splitlines():
        candidate = bullet_text(line)
        if normalize(candidate).startswith(prefix):
            matches.append(candidate)
    if len(matches) != 1:
        print(
            f"lint-design-docs: {source} must contain exactly one rule starting "
            f"{prefix!r} (found {len(matches)})",
            file=sys.stderr,
        )
        sys.exit(1)
    return matches[0]


def color_key(value: str) -> tuple[int, int, int, float] | None:
    match = RGBA.fullmatch(value.strip())
    if match is None:
        return None
    return (
        int(match.group(1)),
        int(match.group(2)),
        int(match.group(3)),
        round(float(match.group(4) or 1), 3),
    )


def markdown_forecast_colors(path: Path) -> dict[str, str]:
    section = COLORS_SECTION.search(path.read_text())
    if section is None:
        print(
            f"lint-design-docs: no colors section in {path.relative_to(ROOT)}",
            file=sys.stderr,
        )
        sys.exit(1)

    colors: dict[str, str] = {}
    for name, value in COLOR_LINE.findall(section.group(1)):
        if name.startswith("forecast-"):
            colors[name] = value.strip()
    return colors


def main() -> int:
    failures: list[str] = []

    markdown_text = {path: path.read_text() for path in DESIGN_MARKDOWN}
    design = json.loads(DESIGN_JSON.read_text())
    narrative = design.get("narrative", {})
    json_rules = narrative.get("dos", []) + narrative.get("donts", [])

    for prefix in FORECAST_RULES:
        lines = {
            path: rule_line(text, prefix, str(path.relative_to(ROOT)))
            for path, text in markdown_text.items()
        }
        lines[DESIGN_JSON] = rule_line(
            "\n".join(json_rules), prefix, str(DESIGN_JSON.relative_to(ROOT))
        )

        normalized = {normalize(line) for line in lines.values()}
        if len(normalized) != 1:
            failures.append(
                f"forecast rule starting {prefix!r} differs across the design docs:\n"
                + "\n".join(
                    f"  {path.relative_to(ROOT) if path in markdown_text else '.impeccable/design.json'}: {line}"
                    for path, line in lines.items()
                )
            )

    markdown_colors = {
        path: markdown_forecast_colors(path) for path in DESIGN_MARKDOWN
    }
    expected_colors = next(iter(markdown_colors.values()))
    for path, colors in markdown_colors.items():
        if colors != expected_colors:
            failures.append(
                f"forecast colours differ between {DESIGN_MARKDOWN[0].relative_to(ROOT)} "
                f"and {path.relative_to(ROOT)}"
            )

    color_meta = design.get("extensions", {}).get("colorMeta", {})
    for name, value in sorted(expected_colors.items()):
        key = color_key(value)
        meta = color_meta.get(name)
        if key is None:
            failures.append(f"cannot parse {name} value {value!r}")
            continue
        if meta is None:
            failures.append(f".impeccable/design.json is missing colorMeta.{name}")
            continue
        canonical = color_key(meta.get("canonical", ""))
        if canonical != key:
            failures.append(
                f".impeccable/design.json colorMeta.{name} is {meta.get('canonical')!r}, "
                f"expected {value!r}"
            )

    if failures:
        print("lint-design-docs: forecast design docs are out of sync", file=sys.stderr)
        for failure in failures:
            print(f"  {failure}", file=sys.stderr)
        return 1

    print(
        "lint-design-docs passed: forecast rules and colours agree across "
        "DESIGN.md, .impeccable/design-full.md, and .impeccable/design.json"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
