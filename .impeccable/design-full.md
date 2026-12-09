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
  green-ink: "#1D7A38"
  green-ink-dark: "#30D158"
  chart-teal: "#009E96"
  chart-teal-dark: "#3BD1C4"
  chart-violet: "#6B4FD8"
  chart-violet-dark: "#B7A1FF"
  range-pill-bg: "rgba(52, 199, 89, 0.14)"
  range-pill-bg-dark: "rgba(48, 209, 88, 0.14)"
  stopped-red: "#FF3B30"
  stopped-red-dark: "#FF453A"
  ink: "#1D1D1F"
  ink-dark: "#F5F5F7"
  ink-secondary: "#6E6E73"
  ink-secondary-dark: "rgba(235, 235, 245, 0.6)"
  ink-tertiary: "rgba(60, 60, 67, 0.42)"
  separator: "rgba(60, 60, 67, 0.13)"
  cell-empty: "rgba(60, 60, 67, 0.14)"
  cell-empty-dark: "rgba(235, 235, 245, 0.14)"
  forecast-cell-fill: "rgba(255, 149, 0, 0.20)"
  forecast-cell-fill-dark: "rgba(255, 159, 10, 0.24)"
  inset: "rgba(120, 120, 128, 0.10)"
  meter-wash-top: "rgba(10, 132, 255, 0.09)"
  meter-wash-top-dark: "rgba(10, 132, 255, 0.20)"
  meter-wash-mid: "rgba(0, 102, 204, 0.025)"
  meter-wash-mid-dark: "rgba(10, 106, 214, 0.06)"
  meter-border-top: "rgba(10, 132, 255, 0.22)"
  meter-border-top-dark: "rgba(10, 132, 255, 0.34)"
  selected-row: "rgba(10, 132, 255, 0.09)"
  selected-row-dark: "rgba(10, 132, 255, 0.18)"
  share-track: "rgba(60, 60, 67, 0.12)"
  share-track-dark: "rgba(235, 235, 245, 0.20)"
  group-header: "rgba(60, 60, 67, 0.05)"
  group-header-dark: "rgba(235, 235, 245, 0.08)"
  free-tag-fill: "rgba(29, 122, 56, 0.08)"
  free-tag-fill-dark: "rgba(48, 209, 88, 0.14)"
  free-tag-stroke: "rgba(29, 122, 56, 0.35)"
  free-tag-stroke-dark: "rgba(48, 209, 88, 0.50)"
  notice-amber-bg: "rgba(255, 149, 0, 0.12)"
  notice-amber-ink: "#8A5300"
  notice-red-bg: "rgba(255, 59, 48, 0.10)"
  notice-red-ink: "#B3261E"
materials:
  panel: "regular Liquid Glass"
  panel-border-width: 0.5px
  popover-shadow: "0 12 12 rgba(0, 0, 0, 0.20), drawn behind the shell and masked out of its interior"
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
  metric:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 1.1
    letterSpacing: -0.02em
    fontFeature: "tnum"
  metric-hero:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 36px
    fontWeight: 600
    lineHeight: 1.05
    letterSpacing: -0.02em
    fontFeature: "tnum"
  meter-readout:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 44px
    fontWeight: 600
    lineHeight: 1.1
    letterSpacing: -0.02em
    fontFeature: "tnum"
  popover-readout:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Helvetica Neue', sans-serif"
    fontSize: 30px
    fontWeight: 600
    lineHeight: 1.1
    letterSpacing: -0.02em
    fontFeature: "tnum"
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
  section: 22px
components:
  panel:
    material: "{materials.panel}"
    textColor: "{colors.ink}"
    rounded: "{rounded.panel}"
    width: 360px
  panel-dark:
    material: "{materials.panel}"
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
  metric-card:
    backgroundColor: "{colors.inset}"
    border: "{colors.separator}"
    borderWidth: "{materials.panel-border-width}"
    rounded: "{rounded.panel}"
    padding: "{spacing.inset}"
    label: "{typography.label}"
    value: "{typography.metric}"
    caption: "{typography.label}"
    icon-tile: 22px
  activity-card:
    backgroundColor: "{colors.inset}"
    border: "{colors.separator}"
    borderWidth: "{materials.panel-border-width}"
    rounded: "{rounded.panel}"
    padding: "{spacing.inset}"
    chart-height: 196px
    peak-value: "{typography.metric-hero}"
  range-pill:
    backgroundColor: "{colors.range-pill-bg}"
    textColor: "{colors.green-ink}"
    typography: "{typography.micro}"
    rounded: "{rounded.pill}"
    height: 24px
  day-card:
    backgroundColor: "{colors.inset}"
    rounded: "{rounded.control}"
    padding: "{spacing.inset}"
  model-share-row:
    marker: 6px
    track-height: 3px
    percent-width: 34px
    tokens-width: 44px
    typography: "{typography.label}"
  allowance-card:
    backgroundColor: "{colors.inset}"
    wash: "{colors.meter-wash-top} -> {colors.meter-wash-mid} -> transparent"
    wash-dark: "{colors.meter-wash-top-dark} -> {colors.meter-wash-mid-dark} -> transparent"
    border: "{colors.meter-border-top} -> {colors.separator}"
    border-dark: "{colors.meter-border-top-dark} -> {colors.separator}"
    borderWidth: "{materials.panel-border-width}"
    rounded: "{rounded.panel}"
    padding: "{spacing.inset}"
    minHeight: 158px
    readout: "{typography.meter-readout}"
    trackHeight: 14px
    trackSheen: "cell tone at 68% to the flat tone, top to bottom"
    cellSheenTop: 0.68
  destination-ledger:
    width: 300px
    rowPadding: "{spacing.base}"
    typography: "{typography.label}"
  chart-tooltip:
    material: "regularMaterial"
    border: "{colors.separator}"
    borderWidth: "{materials.panel-border-width}"
    rounded: "{rounded.control}"
    padding: "4px 7px"
    typography: "{typography.micro}"
---

# GoScope Design System

## Overview

"The Calibrated Meter."

GoScope is a meter, not a dashboard. The popover presents three usage windows at
equal weight, each as a percentage and a track of twenty cells worth five percent
each. The number is the subject; the track is its calibration. Nothing else in the
panel competes for that role.

The voice is precise, quiet, and plain-spoken. Sentences state what a thing is and
stop. State is named rather than implied: refreshing, stale, offline, at the limit,
rejected key, no Go access. The system prefers one honest number over a composed
impression, and a range with a confidence word over a fabricated date.

Density is deliberate but low. A data state is content-sized at 360 pt wide,
from the no-key message to the tallest notice state with three meter cards, rather
than padded to a fixed frame. Surfaces are translucent, borders are hairlines, and
motion is limited to a reading arriving.

**Confirmed anti-references:** the SaaS usage dashboard (rounded metric cards, a
gradient headline, three progress bars with no history); the terminal or hacker
readout (monospace, green-on-black, ASCII bars); any gauge that turns the number
into ornament.

**Key Characteristics:**
- Three windows at equal weight, never one promoted over the others.
- Twenty cells of five percent as the only repeated geometry.
- One amber, reserved for attention and the monthly window.
- System type, system controls, system materials.
- Every state named, dated, and given a next action.

### Dashboard Overview

The dashboard's Overview is a full-width Meterboard, not the 360 pt popover. It
has no content cap, uses `Spacing.section` (22 pt) between groups and
`Spacing.base` (9 pt) between cards, and presents, in order: a page header with
the live status at the trailing edge, connection and at-limit notices above the
cards, the "Live allowance" heading, three equal allowance cards, and a lower
section with the monthly forecast and the "Go deeper" destination ledger.

The compact meter band is hidden on Overview only; Usage history, Models, and
Forecasts keep it unchanged. Live status and meter freshness come from the
existing `MeterBandPresentation` derivation and appear once, in the header. The
separate Overview history-freshness line is gone.

Three equal cards share the row and each is at least 158 pt tall. Every card
uses the same content order and a single-line label, so the tracks hold one
baseline even when reset text wraps. Each holds the window label, an optional
monthly attention word, a 44 pt tabular percent with a 13 pt `%`, a full 20-cell
track 14 pt tall, and the reset text. The surface is `Palette.inset` with a
single-hue Meter Blue wash from the top-leading corner and a matching hairline
border, panel radius, no shadow, glass, or nested surface. Filled cells take a
top-to-bottom sheen from 68 % of their tone to the flat tone.

At 640 pt of content width and above the forecast and a 300 pt ledger sit side
by side; below that the forecast stacks above the full-width ledger, and an
absent forecast lets the ledger use the full width. Connection and at-limit
notices stay above the cards; when `showsWindows` is false the page renders the
existing full-width unavailable panel instead of an empty card row, while the
header keeps live status.

## Colors

**Frosted Graphite** — a translucent near-white ground, graphite ink, and one
Signal Amber that never appears by accident.

### Primary — Signal Amber

**Signal Amber** (`#FF9500`, `#FF9F0A` in dark). The system's only owned accent. It
marks the monthly window's approach, its projected range at reset, and states that
need attention without being failures: stale readings and a key that cannot read Go
usage. It is fill and outline, never text on the panel ground.

### Secondary — Meter Blue

**Meter Blue** (`#0A84FF`). The system accent used for filled cells and the focus
ring. Text-link and button fills use darker variants for contrast: **Link Blue**
(`#0066CC`, `#4DA3FF` dark) and **Fill Blue** (`#0066CC`, `#0A6AD6` dark, always with
white text).

**The one gradient exception.** The dashboard Overview allowance cards and the
popover meter cards may carry a single-hue Meter Blue wash from the top-leading
corner and their filled cells may carry a matching sheen; nothing else uses a
gradient. The wash runs Meter Blue at 9 % light / 20 % dark, then Meter Fill at
2.5 % / 6 %, then clear. The card border runs Meter Blue at 22 % / 34 % to the
separator. The cell sheen runs from 68 % of the cell tone to the flat tone, top to
bottom. No second hue, glow, illustration, shadow, or custom glass joins them.

### Tertiary — Status

**Fresh Green** (`#34C759`, `#30D158` dark) is the freshness dot and nothing else.
**Stopped Red** (`#FF3B30`, `#FF453A` dark) means a window is exhausted or a key was
rejected. It is never decorative.

### Chart — Usage history

Usage history adds accents that exist only inside its chart and cards. **Chart
Teal** (`#009E96`, `#3BD1C4` dark) is the Tokens series; **Chart Violet**
(`#6B4FD8`, `#B7A1FF` dark) is the selected bar and the third model tint. The
activity chart reuses Meter Blue for Requests, Fresh Green for the peak bar, and
Grey for the Other models. Green ink (`#1D7A38`, `#30D158` dark) is the range pill
label on a 14 % green capsule. None of these replace a semantic status colour:
selection is violet because violet means "chosen here", not because anything is
wrong.

### Neutral — Frosted Graphite

The ground is a regular Liquid Glass plane: the desktop shows through with the
system's blur, saturation, and edge treatment. Ink is `#1D1D1F` (dark `#F5F5F7`);
secondary ink is `#6E6E73` (dark 60 % white). Separators sit at 13 % ink, empty
cells at 14 %, and inset fields at a 10 % neutral fill.

### Named Rules

- **Amber is attention, not failure.** Failure is red; amber says "look here".
- **One amber per state.** Never amber and red in the same row.
- **Blue is the meter.** Filled cells are blue in every window; only the projection
  and the near-limit monthly cells carry amber.
- **Colour never carries a meaning alone.** Every coloured state also has a word.

## Typography

**Display and body:** SF Pro Text via the system stack, falling back to
`-apple-system`, `BlinkMacSystemFont`, `Helvetica Neue`, sans-serif. There is one
family; hierarchy is size, weight, and ink.

**Character:** numbers first. The percentage is the largest thing in the panel and
never moves horizontally as it changes, because every figure is tabular.

### Hierarchy

| Role | Size | Weight | Notes |
|---|---|---|---|
| Display | 26 px | 600 | Percentage value, −0.02 em, tabular figures |
| Headline | 15 px | 600 | Empty and error state titles |
| Title | 13 px | 600 | Product wordmark |
| Body | 12 px | 400 | Buttons, percent sign, inline copy |
| Label | 11 px | 400 | Window names, reset times, freshness, help |
| Metric | 24 px | 600 | History metric-card values, tabular |
| Metric hero | 36 px | 600 | History peak value, tabular |
| Meter readout | 44 px | 600 | Overview allowance card percentage, tabular |
| Popover readout | 30 px | 600 | Popover meter card percentage, tabular |

The percent sign is secondary ink, set beside the figure with a 1 px gap — the
number is the message, the unit is a whisper. In the popover the figure is 30 pt
(`popover-readout`) and the sign is 11 pt; on the dashboard Overview the figure is
44 pt (`meter-readout`) and the sign is 13 pt.

### Named Rules

- **Tabular always.** Any figure that can change uses `font-variant-numeric: tabular-nums`.
- **Nothing below 11 pt.** 11 px is the panel floor, matching the macOS small-text size.
- **Weight carries state, not size.** A changed value does not grow; it counts.

## Layout

The popover is a single 360 pt column with 16 pt side padding and a 0.5 pt hairline
above the footer. Height is content-driven, so a calm state is short and a warning
state is taller; the footer always sits directly under the last section. Its
anatomy, in order: header, an optional notice above the cards, three equal meter
cards, the monthly forecast strip, and the footer.

Three cards stack at equal weight with 9 pt between them. Each card keeps a left
column 82 pt wide for the window name and the 30 pt percentage, with the readout's
11 pt `%` beside it. The twenty-cell track sits to the right of that column and
starts at the same x in all three cards. The reset line sits beneath the card
content and wraps rather than shrinking below 11 pt; a monthly attention word
leads it, separated by `·`. The window names and reset strings are unchanged.

The card surface is the Overview allowance surface on the popover plane:
`Palette.inset` with the single-hue Meter Blue wash, hairline border, panel radius,
`Spacing.inset` padding, and filled-cell sheen, with no shadow, glass, or nested
surface. It is a tonal group, not a second elevation.

The track is always twenty cells, 8 pt tall with 2 pt gaps and 1 pt corners. The
same scale serves the live value and the projection, so a forecast cell sits exactly
where that percentage would sit. The forecast strip is a hairline, then a row with
the 11 pt secondary title and the 11 pt confidence annotation, then the 12 pt ink
headline; a detail that differs from the annotation wraps beneath.

Spacing runs 2 / 4 / 7 / 9 / 14 / 16 pt in the popover. There is no responsive
reflow: the popover has one width, and its height follows content.

**Overview and Usage history** use the full detail-pane content width; Overview has
no cap and separates its groups with 22 pt (`Spacing.section`). Usage history is the
same width and separates its top-level groups with 22 pt (`Spacing.section`). The
column stays flat: header, metric cards, activity card, selected-day card, notes,
disclosures. Cards are inset surfaces with hairlines, never stacked or raised.
**Models** uses the same content width but splits it: a full-width ranked ledger
and a fixed 288 pt detail rail, each scrolling independently.

## Elevation & Depth

The panel is one plane. Depth comes from the Liquid Glass material and its
system blur and saturation; the shell draws no border. Glass is surface, not
elevation.
The window's shadow is the system's — the window server draws it for app windows,
and the content itself casts nothing. The popover takes no window shadow: its
contact edge reads as a hard dark line over the glass, so the shell draws a soft
one behind the glass shape instead, with that shape's interior masked out.

Inset regions (the help panel) use a 10 % neutral fill, never a border and never an
inner shadow. There is no stacked glass or elevation: tonal meter cards on the
single popover plane are a group, not a second surface. There are no raised chips
and no hover lift.

**Shadow Vocabulary**
- **Window shadow** — system-provided, outside the content, for app windows. The popover takes none: its contact edge reads as a hard dark line over the glass, so the shell draws a soft shadow instead.
- **Popover shadow** — 12 pt blur, 12 pt down, 20 % black, drawn behind the glass shape only; the filled shape is masked out so the translucent glass never sits on a dark backing.
- **Hairline** — 0.5 pt at 13 % ink; separates sections inside the panel, never the panel edge.
- **Inset** — a tonal fill, not an elevation; used for help and disclosures.

**Named Rules**
- **One plane.** Content never rises off the panel.
- **Glass is surface, not elevation.** One glass plane; never nest it.
- **Shadow belongs to the window.** Never draw a shadow inside the popover, and give the popover window none; the shell draws one soft shadow behind the glass.
- **Hierarchy is ink and size, not elevation.**

## Liquid Glass

The popover shell is the one Liquid Glass plane. Apply it with `panelSurface()`
on the 360 pt shell; the shell draws no border, and the window no shadow. The
shell draws one soft shadow behind the glass shape instead, and its interior is
masked out of that shadow. Glass is a surface, not an elevation: it does not
lift content, rank windows, or add a second plane.

Standard macOS 26 controls adopt Liquid Glass automatically. Settings keeps its
inset data cards tonal; the popover shell and primary actions are the only
custom glass. Primary actions use `PrimaryActionButton`, which applies the
prominent glass style with the meter fill as its tint. Meter cards, tracks,
notices, and the forecast strip stay tonal on the plane.

Glass must stay legible under Reduce Transparency, Increase Contrast, and both
appearances. State is always carried by ink and words, never by translucency
alone. Never nest custom glass surfaces or use glass to separate rows; system
glass controls may sit on the popover plane.

## Shapes

Rounded rectangles, with radius scaled to the thing being rounded: 12 pt for the
panel, 7 pt for buttons, notices, and the help inset, 5 pt for icon hit areas, 1 pt
for meter cells, and a full pill for prototype chrome only.

The cell track is the only repeated geometry and the only element that reads as a
scale. Status dots are 6 pt circles; the refreshing spinner is 9 pt. Nothing else is
circular or bevelled.

## Components

**Popover panel.** A 360 pt regular Liquid Glass surface, 12 pt continuous corners,
no drawn border, a soft shadow behind the glass with its interior masked out,
content-sized height. Dark and light are equal citizens. Its
order is header, optional notice above the cards, three equal meter cards, the
monthly forecast strip, and the footer. It never scrolls and never nests glass; if
the content does not fit, the content is wrong.

**Meter card.** One of three equal popover cards on the inset surface with the
Meter Blue wash and hairline border, panel radius, and `Spacing.inset` padding. A
left column 82 pt wide holds the 11 pt window name and the 30 pt tabular
`popover-readout` percent with an 11 pt `%`; the twenty-cell track sits to the
right; the reset line sits beneath the card content. Monthly near limit and at
limit use the amber and red attention tones for the number, track, and attention
word; all other windows stay Meter Blue. The track is hidden from accessibility
and the card reads as one element with the row label. States: normal, near limit
(amber, forecast remains), at limit (100 % red, forecast hidden), insufficient
history ("Not enough history yet").

**Cell track** — the signature component. Twenty cells on a 2 pt gap, 14 pt tall
on Overview and 8 pt tall in the popover. Filled cells are Meter Blue; the last
cells turn Signal Amber as the monthly window approaches its limit. Projection
cells are a 20 % amber fill with a 1 pt amber inset ring, so they read as outline,
not as solid usage. Newly filled cells rise 180 ms with a 9 ms stagger after a
refresh.

**Projection line.** Sits under the monthly track: a bold range in ink, a
confidence disclosure opposite in 11 pt secondary. The disclosure is a real button
with an info glyph and an inline help panel; stale and offline carry their own
"Low confidence" variant with the reason stated first.

**Allowance card.** One of three equal dashboard Overview cards on the inset
surface with the Meter Blue wash and hairline border, panel radius, `Spacing.inset`
padding, and a 158 pt minimum height. The card holds the window label, an optional
monthly attention word, a 44 pt tabular percent with a 13 pt `%`, a full 20-cell
track 14 pt tall, and the reset text. The track is hidden from accessibility and
the card reads as one element. Monthly near limit and at limit use the amber and
red attention tones for the number and track; all other windows stay Meter Blue.

**Destination ledger.** The "Go deeper" block beside the Overview forecast, 300 pt
wide. Each row is a 14 pt Meter Blue icon, a 12 pt destination title, a 3-line
11 pt summary, and an 11 pt chevron, separated by hairlines with 9 pt vertical
padding. The three entries keep their existing copy and navigation.

**Primary button.** Prominent Liquid Glass tinted with Blue, white 12 pt text,
7 pt corners, system control padding. Used for one action per state only:
Refresh when empty, Open Settings on a key error. Apply it through
`PrimaryActionButton`; do not hand-roll a solid fill or a nested glass surface.

**Icon button.** A 28 pt hit target with a 13 pt SF Symbol, secondary ink, 5 pt
corners, an accessibility label, and a tooltip. Refresh in the header; Settings
`gearshape` immediately beside Quit `power` in the footer. No filled or bordered
variants.

**Notice.** An 11 pt line on a tinted 7 pt inset — amber for stale or permission,
red for a reached limit. Holds one sentence and, when useful, one inline button.
Notices sit above the popover's meter cards; no-key and checking replace the cards
with their message and action.

**Footer.** A hairline, then the Dashboard link with a leading
`rectangle.grid.2x2` icon in Link Blue, and the icon-only Settings and Quit
buttons pushed right. Both icon buttons match the 28 pt target. The only
navigation in the popover.

**Metric card.** One of four equal cards on Usage history. Inset surface, 12 pt
panel radius, hairline border, 14 pt padding. A 22 pt tinted icon tile with a 10 pt
semibold symbol, an 11 pt label, a 24 pt tabular value, and an 11 pt caption.
Requests is blue, Tokens is teal, List price and Days are neutral ink. The row is
about comparison, so all four cards stay the same size.

**Activity card.** The widest card on Usage history: 196 pt chart, inset surface,
hairline border. Header carries "Usage activity", "local days", the native
Requests/Tokens picker, and the green range pill. One peak line, then an axis-free
capsule chart with a single baseline, sparse date ticks, hollow no-record dots, and
dashed before-window marks. Hover uses a native material tooltip; click selects.

**Range pill.** A 24 pt green-ink pill on a 14 % green capsule with a chevron. It
wraps a real `Menu` so the 7-day and 30-day ranges keep native menu behaviour,
keyboard access, and a visible focus ring. It never becomes a second picker.

**Day card.** The selected-day card on Usage history. Inset surface, 7 pt control
radius, 14 pt padding. Date in headline with "Today so far" when partial; five
metric columns; a hairline; "Top models" ranked by tokens; and share rows. Gaps
keep the date and the honest note rather than showing zeros.

**Model share row.** A 6 pt tinted marker, model name, optional "Free", a 3 pt
share track on the empty-cell fill, a 34 pt percent, and a 44 pt compact token
count. Tints run blue, teal, violet, grey from `ChartPalette.model(index)`. Other
appears only when it has a share.

**Chart tooltip.** A native `.regularMaterial` tooltip with a hairline and 7 pt
corners. Day in secondary ink, value in 12 pt tabular semibold, or the gap word.
It is not hit-testable and is hidden from accessibility, because the bar itself
carries the label.

**Model ledger.** The ranked half of Models: a column header, then rows or group
headers in a scroll view that owns its own height. Hairlines separate rows. It
fills the width left after the 288 pt rail and never nests a second card. At the
980 pt minimum window its numeric columns compress (rank 20, requests 58, tokens
56, share 66 with a 26 pt track, list price 60, 7 pt gaps) until the ledger
itself passes 560 pt wide, then the full 26 / 72 / 70 / 110 / 88 geometry
returns.

**Model row.** Rank, model name with optional Free tag and a secondary family
line, requests, tokens, share track with percent, and list price. `Spacing.base`
horizontal and `Spacing.tight` vertical padding. The selected row is a 9 % / 18 %
Meter Blue wash with a 2 pt leading bar, backed by the `.isSelected` trait.

**Share track.** A 48 pt Meter Blue fill on the neutral share track with the
percent in 38 pt beside it; 26 pt at the minimum window. It always measures
recorded tokens for the selected range, not filtered totals and not allowance.

**Detail rail.** A persistent 288 pt column separated by a full-height hairline.
Header, 2 × 2 stat grid, 14-day token trend, token mix, catalog facts, and
footnotes; it scrolls independently of the ledger.

**Detail stat grid.** Four inset cells in two columns: Requests, Tokens, Share of
tokens, and List price, each with a label, 16 pt tabular value, and caption.

**Token trend.** A 76 pt axis-free capsule chart of the selected model's last 14
days, Chart Teal on its own peak in equal slots capped at 22 pt wide, 2 pt
minimum, zero bars at 2 pt, hollow 3 pt capsules for days with no records, a
closing hairline, then the first date and "Today so far".

**Token mix.** One split capsule for input (Meter Blue), output (Chart Teal), and
cache (neutral grey, only when present), followed by compact count and percent
for each part.

**Catalog facts.** Active ("N of M days"), Context, Input, and Output per 1M,
from the public catalog. Unavailable metadata is named and shown as an em dash,
never estimated; a model missing from the catalog says "Not in catalog" and
keeps export-derived requests and tokens.

**Free tag.** An 11 pt green-ink capsule on an 8 % / 14 % green fill with a
hairline green stroke, 5 pt horizontal and 1 pt vertical padding. It never
replaces `$0.00` as the list price.

**No models match.** The in-place empty state for a filter with no rows: a
symbol, "No models match", the clear-filters note, and a "Clear filters" action.
It sits where the rows would be and never collapses the rail.

## Usage history

Usage history is one flat, full-width column. Its anatomy is: page header; four
equal metric cards; the activity card; the selected-day card; the gaps note,
with recorded-day coverage in the Days card; the local-day note; then the table
and explainer disclosures. The default selected day is Today, and the existing
7-day and 30-day ranges, manual refresh, freshness, notice, empty, and paused
states all stay. In the empty state the range pill remains, because the activity
card has nothing to draw.

The four cards are Requests (caption "in this range"), Tokens ("all token types"),
List price ("estimated at list"), and Days with records ("of N days"). Values and
captions recompute for each range. List price is always an estimate at list, never
claimed spend.

The activity card keeps both metrics behind a native segmented picker and the
range behind the green pill. The peak line names the metric and the day:
"Peak requests · Nov 28". Bars take 38 % of the slot, capped at 56 pt for 7 days
and 18 pt for 30 days, with a 2 pt minimum. There is no y-axis and no grid: one
baseline rule, capsule bars, a green peak, and sparse ticks (every day for 7 days;
first, middle, last for 30, with the last reading "Today"). Hover shows the
tooltip; click selects.

Selection is violet with a 1 pt ink halo 3 pt off the bar, and it outranks the
peak green. Violet is chart-only, and the accessibility trait `.isSelected`
carries the same fact for VoiceOver and Increase Contrast.

Gaps stay honest. A day before the export window gets a dashed capsule; a missing
recorded day gets a hollow dot. The legend appears only when there are gaps,
naming "No records" and "Before export window" beside the gap sentence. Empty,
partial-today, paused, and notice states keep their existing words; a missing
record never becomes a zero.

The selected-day card shows requests, input, output, cache, and list price, then
the top three models by tokens with name, optional "Free", share, and token count.
Other follows only when it has a share. The table and explainer remain
disclosures at the bottom of the page.

## Models

Models is a ledger page under the same compact meter band. Its anatomy is: page
header with a 160 pt 7/30-day segmented range; one control row with a 250 pt
search field, family menu, "Free only" checkbox, and trailing grouping menu; a
meta line; the full-width ranked ledger; and a persistent 288 pt detail rail
separated by a full-height hairline. The ledger and rail scroll independently.

Search, family, free-only, and grouping combine. Rank is always global by tokens;
grouping only changes order and headers, so a row keeps its ungrouped number.
Family groups use the catalog family and collect unknown families under "Other
models"; free / paid grouping uses "Free models" and "Paid models".

Share is of all recorded tokens in the range, never allowance and never filtered
totals. List price is published token price, never an amount charged. A free
model is tagged Free and shows `$0.00`. The selected row uses the Meter Blue wash
and leading bar, with the `.isSelected` trait.

The rail shows the selected model's header, a 2 × 2 stat grid, a 76 pt 14-day
token trend, token mix, catalog facts, and the share footnote. The trend keeps
missing days as hollow 3 pt capsules, zero days as 2 pt bars, and bars in equal
slots capped at 22 pt wide; it scales against the model's own peak and has no
axis. The catalog supplies context and unit prices only. When the catalog is
unavailable it says so and shows an em dash rather than estimating; a model
outside the catalog says "Not in catalog" while keeping its export numbers.

Selection falls back to the first visible row. No matches keeps the ledger and
rail in place with "No models match" and "Clear filters"; no records shows "No
model usage yet". Neither state invents a row or blanks the page. The catalog is
fetched at launch and about daily without a key and kept in memory; a failed
refresh keeps the previous copy.

## Forecasts

Forecasts is one full-width scrolling column under the unchanged compact meter
band. It renders the same monthly forecast state as the popover, band, and
Overview card; the chart scale and every label are derived in Core. Groups are
separated by 22 pt.

Anatomy: page header; a state notice when no current range exists; a hero card
with the eyebrow, confidence chip, range at 26 pt, plain verdict, reset, and days
remaining; a 220 pt "Monthly usage" chart card with its legend; a "This month"
meta grid for readings, observed span, last read, and pace; and a "How to read
it" block covering the method, the range, and what the forecast is not.

The chart draws the observed line in Meter Blue at 2 pt with 4 pt points, a
dashed amber projection to the reset with the projected percent at its endpoint,
and a translucent amber band between the slow and fast edges. Today is a dashed
neutral marker; Reset is a solid ink marker at the right edge. The axis labels 0 %, 50 %, 100 %, and the rounded step
top when the projection passes 100 %. The start date sits under the left edge.
The chart has no entrance animation, so Reduce Motion needs no separate path,
and the whole card is one accessibility element describing the readings and the
projected range.

Warm-up keeps the observed line with no projection or band. A same-day forecast
before the first complete day explains that the range is not ready and draws no
band. Waiting after a reset shows no chart and never carries the old segment
forward. At limit replaces the hero with the red notice and keeps only the
observed line. A blocked meter pauses the page with the reason instead of
reusing a range. A stale forecast keeps its last range, reads "Last forecast",
forces Low confidence, and puts the as-of time in an amber notice. A projection
at 100 % says usage would run out before the monthly reset and never names a
date.

## Do's and Don'ts

- Do present the three windows at equal weight; the reader compares, the design does not rank.
- Do keep the Meter Blue wash single-hue and limited to the Overview allowance and popover meter cards, and keep every filled cell's sheen within its own tone.
- Do keep the compact meter band off Overview and unchanged on Usage history, Models, and Forecasts.
- Do show freshness in every data state, and date the last reading when it is not today.
- Do draw the forecast on the same 5 % scale as the value, as amber cells with a translucent fill and a 1 pt outline.
- Do keep Signal Amber for attention and the monthly window only.
- Do pair every colour with a word; no state is colour-only.
- Do draw the menu bar mark as the OpenCode-family O (4:5, quarter-width stroke): its counter carries the warning tone, and its ink is the system label colour.
- Do use Liquid Glass for the popover shell, system type, SF Symbols, and stock control shapes.
- Do keep meter cards, tracks, notices, forecast strips, and Settings data cards on tonal fills.
- Do keep every animation to transform and opacity, and honour Reduce Motion.
- Do keep text at 11 pt or larger.
- Do keep the chart accents inside Usage history: requests Meter Blue, tokens Chart Teal, peak Fresh Green, selection Chart Violet, model rows blue/teal/violet/grey.
- Do keep Models' share track Meter Blue and its token trend Chart Teal; reserve selection violet for Usage history.
- Do keep the selected bar violet with an ink halo, and say "selected" in accessibility, so selection never depends on colour alone.
- Don't apply custom glass to meter cards, tracks, notices, forecast strips, Settings data cards, or nest custom glass surfaces.
- Don't put a percentage in the menu bar label.
- Don't add a dot, badge, or percentage to the menu bar mark; the counter is its only coloured part.
- Don't merge meter percentages with export dollars into one claimed number.
- Don't show a time-to-limit date; show a range and a confidence word.
- Don't add a status accent beyond Signal Amber and Fresh Green, an illustration, or a gradient outside the Meter Blue wash and cell sheen on the Overview allowance and popover meter cards.
- Don't use a chart accent for status, or a semantic status colour for chart selection.
- Don't stack glass or elevation, add inner shadows, or lift content off the panel; tonal meter cards on the one popover plane are groups, not a second surface.
- Don't animate layout, height, or the panel itself.
