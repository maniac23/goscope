#!/usr/bin/env python3
"""Keep adaptive Theme colours in the normative DESIGN.md frontmatter."""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
THEME = ROOT / "Sources/GoScopeApp/Theme.swift"
DESIGN_DOCS = (ROOT / "DESIGN.md", ROOT / ".impeccable/design-full.md")

ADAPTIVE = re.compile(
    r"static let (\w+)\s*=\s*(?:Palette\.)?adaptive\(\s*"
    r"light:\s*(0x[0-9A-Fa-f]+)\s*,\s*"
    r"dark:\s*(0x[0-9A-Fa-f]+)"
    r"(?:\s*,\s*lightAlpha:\s*([0-9.]+))?"
    r"(?:\s*,\s*darkAlpha:\s*([0-9.]+))?"
    r"\s*\)",
    re.S,
)
COLORS_SECTION = re.compile(r"^colors:\n(.*?)^materials:", re.M | re.S)
COLOR_LINE = re.compile(r'^\s+[a-z0-9-]+:\s+"?([^"\n]+)"?\s*$', re.M)


def rgba(red: int, green: int, blue: int, alpha: float) -> tuple[int, int, int, float]:
    return red, green, blue, round(alpha, 3)


def parse_hex(value: str) -> tuple[int, int, int, float] | None:
    match = re.fullmatch(r"#([0-9A-Fa-f]{6})", value)
    if match is None:
        return None
    hex_value = int(match.group(1), 16)
    return rgba(
        red=(hex_value >> 16) & 0xFF,
        green=(hex_value >> 8) & 0xFF,
        blue=hex_value & 0xFF,
        alpha=1,
    )


def parse_rgba(value: str) -> tuple[int, int, int, float] | None:
    match = re.fullmatch(
        r"rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([0-9.]+)\s*)?\)",
        value,
    )
    if match is None:
        return None
    return rgba(
        red=int(match.group(1)),
        green=int(match.group(2)),
        blue=int(match.group(3)),
        alpha=float(match.group(4) or 1),
    )


def parse_color(value: str) -> tuple[int, int, int, float] | None:
    return parse_hex(value) or parse_rgba(value)


def frontmatter_colors(path: Path) -> set[tuple[int, int, int, float]]:
    text = path.read_text()
    section = COLORS_SECTION.search(text)
    if section is None:
        print(f"lint-design-tokens: no colors section in {path.relative_to(ROOT)}", file=sys.stderr)
        sys.exit(1)

    colors: set[tuple[int, int, int, float]] = set()
    for line in section.group(1).splitlines():
        match = COLOR_LINE.match(line)
        if match is None:
            continue
        color = parse_color(match.group(1).strip())
        if color is None:
            print(
                f"lint-design-tokens: cannot parse colour {match.group(1)!r} in "
                f"{path.relative_to(ROOT)}",
                file=sys.stderr,
            )
            sys.exit(1)
        colors.add(color)
    return colors


def theme_colors() -> list[tuple[str, tuple[int, int, int, float], tuple[int, int, int, float]]]:
    text = THEME.read_text()
    colors = []
    for match in ADAPTIVE.finditer(text):
        name, light_hex, dark_hex, light_alpha, dark_alpha = match.groups()
        light = int(light_hex, 16)
        dark = int(dark_hex, 16)
        colors.append(
            (
                name,
                rgba(
                    red=(light >> 16) & 0xFF,
                    green=(light >> 8) & 0xFF,
                    blue=light & 0xFF,
                    alpha=float(light_alpha or 1),
                ),
                rgba(
                    red=(dark >> 16) & 0xFF,
                    green=(dark >> 8) & 0xFF,
                    blue=dark & 0xFF,
                    alpha=float(dark_alpha or 1),
                ),
            )
        )
    return colors


def describe(color: tuple[int, int, int, float]) -> str:
    red, green, blue, alpha = color
    if alpha == 1:
        return f"#{red:02X}{green:02X}{blue:02X}"
    return f"rgba({red}, {green}, {blue}, {alpha:.2f})"


def main() -> int:
    design_colors = {path: frontmatter_colors(path) for path in DESIGN_DOCS}
    failures = []

    for name, light, dark in theme_colors():
        for path, colors in design_colors.items():
            for appearance, color in (("light", light), ("dark", dark)):
                if color not in colors:
                    failures.append(
                        f"{path.relative_to(ROOT)}: Palette.{name} {appearance} "
                        f"{describe(color)} is missing from colors:"
                    )

    if failures:
        print("lint-design-tokens: adaptive Theme colours must appear in DESIGN.md frontmatter", file=sys.stderr)
        for failure in failures:
            print(f"  {failure}", file=sys.stderr)
        return 1

    print(
        "lint-design-tokens passed: adaptive Theme colours are present in "
        "DESIGN.md and .impeccable/design-full.md"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
