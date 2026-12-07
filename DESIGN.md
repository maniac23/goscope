---
name: GoScope
description: Read-only OpenCode Go allowance meter for the macOS menu bar.
colors:
  signal-amber: "#FF9500"
  signal-amber-dark: "#FF9F0A"
  meter-blue: "#0A84FF"
  meter-fill: "#0066CC"
  meter-fill-dark: "#0A6AD6"
  link: "#0066CC"
  link-dark: "#4DA3FF"
  fresh-green: "#34C759"
  fresh-green-dark: "#30D158"
  stopped-red: "#FF3B30"
  stopped-red-dark: "#FF453A"
  ink: "#1D1D1F"
  ink-dark: "#F5F5F7"
  ink-secondary: "#6E6E73"
  ink-secondary-dark: "rgba(235, 235, 245, 0.6)"
  ink-tertiary: "rgba(60, 60, 67, 0.42)"
  separator: "rgba(60, 60, 67, 0.13)"
  cell-empty: "rgba(60, 60, 67, 0.14)"
  inset: "rgba(120, 120, 128, 0.10)"
  notice-amber-bg: "rgba(255, 149, 0, 0.12)"
  notice-amber-ink: "#8A5300"
  notice-red-bg: "rgba(255, 59, 48, 0.10)"
  notice-red-ink: "#B3261E"
materials:
  panel: "regular Liquid Glass"
  panel-border: "{colors.separator}"
  panel-border-width: 0.5px
typography:
  display:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 26px
    fontWeight: 600
    lineHeight: 1.1
    letterSpacing: -0.02em
    fontFeature: "tnum"
  headline:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: -0.01em
  title:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 13px
    fontWeight: 600
    lineHeight: 1.3
    letterSpacing: -0.01em
  body:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 1.35
  label:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 11px
    fontWeight: 400
    lineHeight: 1.4
    fontFeature: "tnum"
  micro:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 11px
    fontWeight: 500
    lineHeight: 1.3
rounded:
  panel: 12px
  control: 7px
  icon-target: 5px
  cell: 1px
  pill: 999px
spacing:
  gap: 2px
  micro: 4px
  tight: 7px
  base: 9px
  inset: 14px
  frame: 16px
components:
  panel:
    material: "{materials.panel}"
    border: "{materials.panel-border}"
    borderWidth: "{materials.panel-border-width}"
    textColor: "{colors.ink}"
    rounded: "{rounded.panel}"
    width: 360px
  panel-dark:
    material: "{materials.panel}"
    border: "{materials.panel-border}"
    borderWidth: "{materials.panel-border-width}"
    textColor: "{colors.ink-dark}"
    rounded: "{rounded.panel}"
    width: 360px
  meter-cell:
    backgroundColor: "{colors.cell-empty}"
    rounded: "{rounded.cell}"
    height: 4px
  meter-cell-projection:
    backgroundColor: "rgba(255, 149, 0, 0.2)"
    rounded: "{rounded.cell}"
    height: 4px
  button-primary:
    material: "prominent Liquid Glass"
    tint: "{colors.meter-fill}"
    textColor: "#FFFFFF"
    typography: "{typography.body}"
    rounded: "{rounded.control}"
  button-primary-dark:
    material: "prominent Liquid Glass"
    tint: "{colors.meter-fill-dark}"
    textColor: "#FFFFFF"
    typography: "{typography.body}"
    rounded: "{rounded.control}"
  button-icon:
    textColor: "{colors.ink-secondary}"
    rounded: "{rounded.icon-target}"
    size: 28px
  footer-link:
    textColor: "{colors.link}"
    typography: "{typography.body}"
    rounded: "{rounded.control}"
    padding: "7px 0"
  notice-amber:
    backgroundColor: "{colors.notice-amber-bg}"
    textColor: "{colors.notice-amber-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "6px 9px"
  notice-red:
    backgroundColor: "{colors.notice-red-bg}"
    textColor: "{colors.notice-red-ink}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "6px 9px"
---

# GoScope Design System

<!-- impeccable:design-map -->
Name: GoScope
Colors: primary: signal-amber #FF9500; secondary: meter-blue #0A84FF; tertiary: fresh-green #34C759; neutral: ink #1D1D1F; primary: signal-amber-dark #FF9F0A; secondary: meter-fill #0066CC (+19 more in the sidecar)
Fonts: -apple-system (display, headline, title, body, label, micro)
Spacing: gap 2px, micro 4px, tight 7px, base 9px, inset 14px, frame 16px
Radius: panel 12px, control 7px, icon-target 5px, cell 1px, pill 999px
Elevation:
- Window shadow — system-provided, outside the content, the only shadow in the system.
- Hairline — 0.5 pt at 13 % ink; separates the footer and the panel edge.
- Inset — a tonal fill, not an elevation; used for help and disclosures.
- One plane.
- Shadow belongs to the window.
- Hierarchy is ink and size, not elevation.
Don't:
- Don't put a percentage in the menu bar label.
- Don't merge meter percentages with export dollars into one claimed number.
- Don't show a time-to-limit date; show a range and a confidence word.
- Don't add a third accent, a gradient, or an illustration.
- Don't stack cards, add inner shadows, or lift content off the panel.
- Don't put custom glass on meter tracks, notices, forecast insets, Settings data cards, or inside another custom glass surface.
- Don't animate layout, height, or the panel itself.
Do:
- Do present the three windows at equal weight; the reader compares, the design does not rank.
- Do keep meters that sit side by side on one track baseline; let reset text wrap without moving a track.
- Do show freshness in every data state, and date the last reading when it is not today.
- Do draw the forecast on the same 5 % scale as the value, as outlined cells.
- Do keep Signal Amber for attention and the monthly window only.
- Do pair every colour with a word; no state is colour-only.
- Do use system materials, system type, SF Symbols, and stock control shapes.
- Do use `panelSurface()` for the single popover glass plane; let standard macOS 26 controls adopt Liquid Glass on their own.
- Do use `PrimaryActionButton` for primary actions; it applies prominent system glass with the meter tint.
- Do keep every animation to transform and opacity, and honour Reduce Motion.
- Do keep text at 11 pt or larger.
Full: .impeccable/design-full.md (read a section when you need its detail)

## Liquid Glass

The popover shell is the one Liquid Glass plane. Apply it with `panelSurface()`
on the 360 pt shell; the hairline border and window shadow stay. Glass is a
surface, not an elevation: it does not lift content, rank windows, or add a
second plane.

Standard macOS 26 controls adopt Liquid Glass automatically. Settings uses the
standard sidebar and grouped system Form sections; its section surfaces stay
tonal, and the popover shell and primary actions are the only custom glass.
Primary actions use `PrimaryActionButton`, which applies the prominent glass
style with the meter fill as its tint. Meter tracks, notices, and the forecast
inset stay on the plane.

Glass must stay legible under Reduce Transparency, Increase Contrast, and both
appearances. State is always carried by ink and words, never by translucency
alone. Never nest custom glass surfaces or use glass to separate rows; system
glass controls may sit on the popover plane.

## Meters

Meters that sit side by side share one track baseline. Keep the label,
percentage, and reset text in a row above the track, then draw all tracks in a
single row so a wrapped reset cannot pull one window out of line. Check the
alignment at the minimum window width, where the longest reset is most likely to
wrap.
