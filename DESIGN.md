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
    shadow: "{materials.popover-shadow}"
    textColor: "{colors.ink}"
    rounded: "{rounded.panel}"
    width: 360px
  panel-dark:
    material: "{materials.panel}"
    shadow: "{materials.popover-shadow}"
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
  meter-card:
    backgroundColor: "{colors.inset}"
    wash: "{colors.meter-wash-top} -> {colors.meter-wash-mid} -> transparent"
    wash-dark: "{colors.meter-wash-top-dark} -> {colors.meter-wash-mid-dark} -> transparent"
    border: "{colors.meter-border-top} -> {colors.separator}"
    border-dark: "{colors.meter-border-top-dark} -> {colors.separator}"
    borderWidth: "{materials.panel-border-width}"
    rounded: "{rounded.panel}"
    padding: "{spacing.inset}"
    readout: "{typography.popover-readout}"
    readoutColumn: 82px
    trackHeight: 8px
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

<!-- impeccable:design-map -->
Name: GoScope
Colors: primary: signal-amber #FF9500; secondary: meter-blue #0A84FF; tertiary: fresh-green #34C759; neutral: ink #1D1D1F; primary: signal-amber-dark #FF9F0A; secondary: meter-fill #0066CC (+25 more in the sidecar)
Chart accents: requests meter-blue; tokens chart-teal #009E96; peak fresh-green; selection chart-violet #6B4FD8; models blue/teal/violet/grey
Fonts: -apple-system (display, headline, title, body, label, micro, metric, metric-hero, meter-readout)
Spacing: gap 2px, micro 4px, tight 7px, base 9px, inset 14px, frame 16px, section 22px
Radius: panel 12px, control 7px, icon-target 5px, cell 1px, pill 999px
Elevation:
- Window shadow — system-provided, outside the content, for app windows. The popover takes none: its contact edge reads as a hard dark line over the glass, so the shell draws a soft shadow instead.
- Popover shadow — drawn behind the glass shape only: 12 pt blur, 12 pt down, 20 % black, with the filled shape masked out so the translucent glass never sits on a dark backing.
- Hairline — 0.5 pt at 13 % ink; separates sections inside the panel, never the panel edge.
- Inset — a tonal fill, not an elevation; used for help and disclosures.
- One plane.
- Shadow belongs to the window, not the content; the popover window takes none, so the shell draws one soft shadow behind the glass.
- Hierarchy is ink and size, not elevation.
Don't:
- Don't put a percentage in the menu bar label.
- Don't add a dot, badge, or percentage to the menu bar mark; the counter is its only coloured part.
- Don't merge meter percentages with export dollars into one claimed number.
- Don't show a time-to-limit date; show a range and a confidence word.
- Don't add a status accent beyond Signal Amber and Fresh Green, an illustration, or a gradient outside the Meter Blue allowance wash and cell sheen on the Overview allowance and popover meter cards.
- Don't use a chart accent for status, or a semantic status colour for chart selection.
- Don't stack glass or elevation, add inner shadows, or lift content off the panel; tonal meter cards on the single popover plane are not a second surface.
- Don't put custom glass on meter tracks, notices, forecast insets, Settings data cards, or inside another custom glass surface.
- Don't animate layout, height, or the panel itself.
Do:
- Do present the three windows at equal weight; the reader compares, the design does not rank.
- Do keep the allowance wash single-hue Meter Blue, on the Overview allowance and popover meter cards only, and keep every filled cell's sheen within its own tone.
- Do keep the compact meter band off Overview and unchanged on Usage history, Models, and Forecasts.
- Do keep meters that sit side by side on one track baseline; let reset text wrap without moving a track.
- Do show freshness in every data state, and date the last reading when it is not today.
- Do draw the forecast on the same 5 % scale as the value, as amber cells with a translucent fill and a 1 pt outline.
- Do keep Signal Amber for attention and the monthly window only.
- Do pair every colour with a word; no state is colour-only.
- Do draw the menu bar mark as the OpenCode-family O (4:5, quarter-width stroke): its counter carries the warning tone, or the 24 % faint counter when there is none, and its ink is the system label colour.
- Do use system materials, system type, SF Symbols, and stock control shapes.
- Do use `panelSurface()` for the single popover glass plane; let standard macOS 26 controls adopt Liquid Glass on their own.
- Do use `PrimaryActionButton` for primary actions; it applies prominent system glass with the meter tint.
- Do keep every animation to transform and opacity, and honour Reduce Motion.
- Do keep text at 11 pt or larger.
- Do keep the chart accents inside Usage history: requests Meter Blue, tokens Chart Teal, peak Fresh Green, selection Chart Violet, model rows blue/teal/violet/grey.
- Do keep the selected bar purple with an ink halo, and say "selected" in accessibility, so selection never depends on colour alone.
Full: .impeccable/design-full.md (read a section when you need its detail)

## Liquid Glass

The popover shell is the one Liquid Glass plane. Apply it with `panelSurface()`
on the 360 pt shell; the shell draws no border, and the window no shadow. The
shell draws one soft shadow behind the glass shape instead, and its interior is
masked out of that shadow. Glass is a surface, not an elevation: it does not
lift content, rank windows, or add a second plane.

Standard macOS 26 controls adopt Liquid Glass automatically. Settings uses the
standard sidebar and grouped system Form sections; its section surfaces stay
tonal, and the popover shell and primary actions are the only custom glass.
Primary actions use `PrimaryActionButton`, which applies the prominent glass
style with the meter fill as its tint. Meter cards, tracks, notices, and the
forecast strip stay tonal on the plane.

Glass must stay legible under Reduce Transparency, Increase Contrast, and both
appearances. State is always carried by ink and words, never by translucency
alone. Never nest custom glass surfaces or use glass to separate rows; system
glass controls may sit on the popover plane.

## Popover

The menu bar popover is one 360 pt Liquid Glass plane with no drawn border; the
window takes no shadow and the shell draws a soft one behind the glass. It uses
`Spacing.frame` (16 pt) side padding. Its height follows content; it never
scrolls and never nests a second glass surface. Anatomy, in order:

1. Header: "GoScope", the live status dot and word, and the 28 pt Refresh button.
2. An optional notice above the cards: refresh failure, rejected key, no usage
   access, offline, or the at-limit notice.
3. Three equal meter cards.
4. The monthly forecast strip, when a forecast exists.
5. Footer: a hairline, the Dashboard link, and icon-only Settings and Quit
   buttons.

### Meter cards

Three equal, full-width cards stack with `Spacing.base` (9 pt) between them.
Each card is content-ordered so the tracks share one left edge:

- A left column 82 pt wide holds the window label and a 30 pt tabular
  `popover-readout` percent with a smaller `%`.
- One full 20-cell track sits to the right, 8 pt tall on the existing 5 % scale
  with a partial final cell. It uses the card's attention tone, or Meter Blue.
- A reset line sits beneath the card content and wraps rather than shrinking
  below 11 pt. When the monthly window has an attention word, the word leads the
  line separated by `·`.

The window labels stay `5-hour`, `Weekly`, and `Monthly`, and every reset string
is unchanged. The track is hidden from accessibility and the card is one element
using the existing row label. All three windows keep equal weight; attention
colours belong to Monthly only, and a rate-limited rolling or weekly window is
named by the at-limit notice.

The card surface is `Palette.inset` with the same single-hue Meter Blue wash,
hairline border, panel radius, and filled-cell sheen as the Overview allowance
cards, with `Spacing.inset` padding. It has no shadow, custom glass, or nested
surface; it is a tonal group on the popover plane, not a second elevation. This
is the same exact gradient exception described under Allowance cards, extended
to the popover meter cards. Nothing else may add a gradient.

### Forecast strip

The strip is a hairline, then a row with the 11 pt secondary title and the
11 pt secondary confidence annotation, then the 12 pt ink headline. When the
detail differs from the annotation, it wraps beneath at 11 pt. The strip has no
inset background or border of its own.

### Footer

The hairline stays. The Dashboard link leads with a `rectangle.grid.2x2` icon in
Link Blue. Settings is an icon-only `gearshape` button immediately beside the
`power` Quit button; both are 28 pt targets with accessibility labels and
tooltips, and Command-comma still opens Settings. There is no text Settings link.

### States

Notices sit above the cards. Key rejected and no usage access keep all three
cards and their recovery actions; offline keeps the last reading with Try Again.
No key and checking replace the card stack with their message and action. At
limit names the blocked window in a red notice above the cards and hides the
forecast. Near limit keeps the forecast. Monthly uses amber near the limit and
red at the limit for the number, track, and attention word; the header and menu
bar dot follow the same semantic tones, and no state relies on colour alone.

## Overview

Overview is the dashboard's landing page and, like Usage history, uses the full
detail width; it has no content cap. It is one flat column with
`Spacing.section` (22 pt) between groups and `Spacing.base` (9 pt) between
allowance cards.

Anatomy, in order:

1. Page header: "Overview" and the meter subtitle, with the live status at the
   trailing edge. The dot and text come from `MeterBandPresentation` — the same
   derivation the compact band uses — so Overview has no second status source.
2. Connection and at-limit notices, above the cards.
3. "Live allowance" section heading.
4. Three equal allowance cards.
5. The monthly forecast card and the "Go deeper" destination ledger. At 640 pt
   of content width and above they sit side by side with the ledger at 300 pt;
   below that the forecast stacks above the full-width ledger. When the forecast
   is absent, the ledger takes the full width instead of reserving an empty
   column.

The compact meter band is hidden on Overview only, because the cards carry the
readings. Usage history, Models, and Forecasts keep the band, its separator, and
all of its behavior unchanged. The separate Overview history-freshness line is
gone; history freshness stays inside the band on the destinations that show it.
Live status and meter freshness appear once, in the Overview header.

### Allowance cards

Three equal cards share the row and each is at least 158 pt tall. Every card
uses the same content order and a single-line label, so the tracks hold one
baseline and reset text can wrap without moving a track. Each card contains, in
order: the window label, an optional monthly attention word, a 44 pt tabular
percent with a 13 pt `%`, one full 20-cell track 14 pt tall, and the reset text.
The track is the existing `MeterRowDisplay.cells` scale: twenty cells worth five
percent each, with a partial last cell. Filled cells use Meter Blue, or the row's
attention tone for monthly near-limit and at-limit states. The track is hidden
from accessibility; the card reads as one element with the row's accessibility
label.

The card surface is `Palette.inset` with a single-hue Meter Blue wash from the
top-leading corner and a hairline border in the same hue. It uses panel radius,
`Spacing.inset` padding, and no shadow, glass, or nested surface.

The gradient exception is exact and narrow:

- Wash: Meter Blue at 9 % light / 20 % dark, then Meter Fill at 2.5 % light /
  6 % dark, then clear.
- Border: Meter Blue at 22 % light / 34 % dark, then the separator.
- Filled cell sheen, top to bottom: the cell tone at 68 %, then the flat tone.

Nothing else may add a gradient. No second hue, rainbow, glow, illustration,
shadow, or custom glass joins the wash or the sheen.

### States

When `showsWindows` is false, Overview renders the existing full-width
unavailable panel rather than an empty card row, and the header keeps the live
status. When it is true, connection and at-limit notices stay above the cards,
and rejected or no-usage-access keys still show the calculated cards. Monthly
attention keeps its amber near-limit and red at-limit treatment; rolling and
weekly at-limit states remain named by the existing notices. Copy and recovery
actions are unchanged, and an absent forecast never leaves an empty column.

### Live meter band

The band appears on Usage history, Models, and Forecasts. Meters that sit side by
side share one track baseline. Keep the label, percentage, and reset text in a
row above the track, then draw all tracks in a single row so a wrapped reset
cannot pull one window out of line. Check the alignment at the minimum window
width, where the longest reset is most likely to wrap.

## Usage history

Usage history is one flat, full-width column, like Overview. It does not nest
cards inside cards. Groups are separated by
`Spacing.section` (22 pt); everything inside a card uses `Spacing.base` or
`Spacing.inset`.

Anatomy, in order:

1. Page header: "Usage history", the export subtitle, the status-toned freshness
   dot and text, and the manual refresh icon button.
2. Four equal-width metric cards.
3. Activity card, full content width.
4. Selected-day card.
5. Gaps note; the Days card carries recorded-day coverage.
6. Local-day note.
7. "Show as table" and "What am I looking at?" disclosures.

### Metric cards

Four cards share the row and split it equally: Requests, Tokens, List price, and
Days with records. Each card uses the inset surface, a hairline border, panel
radius, and `Spacing.inset` padding. The card holds a 22 pt tinted icon tile
(10 pt semibold symbol), an 11 pt label, a 24 pt tabular value, and an 11 pt
caption. Values recount for 7 and 30 days.

- Requests: `arrow.up.arrow.down`, chart requests blue, caption "in this range".
- Tokens: `circle.hexagongrid`, chart tokens teal, caption "all token types".
- List price: `dollarsign`, neutral ink, caption "estimated at list". Never call
  it actual spend.
- Days with records: `calendar`, neutral ink, caption "of N days" for the
  selected range.

Accessibility reads label, value, and caption as one element. Number and money
values use tabular figures so 7-day and 30-day cards do not shift.

### Activity card

The activity card is the widest object on the page and keeps a fixed 196 pt
chart. Its header is "Usage activity" in headline, "local days" in tertiary
label, a native Requests/Tokens segmented picker, and a green range pill. The
range pill is the only range control on History; it opens the existing 7-day and
30-day ranges, reads green ink on a 14 % green capsule, and never replaces the
native menu semantics. It stays visible in the empty state, where the activity
card has nothing to draw.

Below the header is one peak line: the large tabular peak value, a 6 pt green
dot, and "Peak requests · Nov 28" (or "Peak tokens · …"). The date is the day the
range peaked, not today.

The chart has no y-axis and no grid. It draws one baseline hairline, capsule
bars, a green peak bar, and sparse date ticks: every day for 7 days, first,
middle, and last for 30 days, with the last reading "Today". Bars use 38 % of the
slot, capped at 56 pt for 7 days and 18 pt for 30 days, with a 2 pt minimum so a
small day still exists. Requests bars use Meter Blue; Tokens bars use Chart
Teal.

Selection is the one violet thing in the product. The selected bar takes
`ChartPalette.selection` with a 1 pt ink halo set 3 pt off the bar, always ahead
of the peak green. The halo and the accessibility `.isSelected` trait mean
selection is never carried by colour alone.

Gaps are drawn, not smoothed over. A day before the export window gets a dashed
capsule at the baseline; a missing recorded day gets a hollow dot. Hovering
shows a native material tooltip with the local day and value or gap word, and
clicking selects that day. The tooltip never captures the pointer.

The gap legend appears only when the range has gaps. It names "No records" with
a hollow dot and "Before export window" with a dashed mark, matching the chart.
The gap sentence stays next to it; neither replaces the other.

### Selected day

The selected-day card keeps the existing selected-day default of Today and the
existing presentation data. It shows the date, "Today so far" when the day is
partial, and then requests, input, output, cache, and list price. A hairline
separates a "Top models" block headed "by tokens" and the day's token total.

Model rows are ranked by tokens and show the top three, then Other only when it
has a share. Each row is a 6 pt tinted marker, the model name, an optional
"Free" tag, a 3 pt share track, the percent, and a compact token count. Model
tints come from `ChartPalette.model`: blue, teal, violet, then grey. Gaps keep
the date and the honest note instead of zero metrics.

### Chart tokens and copy

The chart palette is chart-only. `ChartPalette.requests` is Meter Blue;
`ChartPalette.tokens` is Chart Teal; `ChartPalette.peak` is Fresh Green;
`ChartPalette.selection` is Chart Violet; model tints are blue, teal, violet,
grey. These never stand in for `.recorded`, `.noRecords`, `.notCovered`,
`.notExported`, freshness, or notices. Semantic colours keep their meanings.

Use these words exactly:

- "local days" and the local-day note, because exports are local-day buckets.
- "Peak requests · Nov 28" / "Peak tokens · Nov 28", with the day it happened.
- "in this range", "all token types", "estimated at list", "of 30 days".
- "Today so far" for a partial today.
- "No records" for a missing recorded day; "Before export window" for a day
  older than the export covers.
- "Show as table" and "What am I looking at?" for the disclosures.

Empty, waiting-for-export, notice, paused, and rate-limited states keep their
existing copy and keep the page honest: a missing record is never rendered as
zero usage.

## Models

Models is a ledger page, not a second dashboard. It keeps the compact meter band
and its separator above the page, then splits into a full-width ranked ledger on
the left and a persistent 288 pt detail rail on the right. The ledger and rail
scroll independently; the page itself does not nest one scroll inside another.
At the minimum window width the rail keeps its 288 pt width and the ledger takes
the remainder, so the share track and list price stay legible.

Anatomy, in order:

1. Page header: "Models", the ranking subtitle, and a 160 pt 7-day / 30-day
   segmented range control.
2. One control row: a 250 pt search field, a family menu, a "Free only" checkbox,
   and a grouping menu pushed to the trailing edge.
3. A meta line: visible model count, tokens, list price, the top-three share or
   the filtered-share note, and the missing-day count when there is one.
4. The ranked ledger, full remaining width.
5. The detail rail, 288 pt, separated by a full-height hairline.

Search, family, free-only, and grouping are combinable. Search matches model id,
display name, and family. The family menu lists only families present in the
selected range, plus "All families". Grouping changes presentation order only:
rank stays global by tokens, so a grouped row keeps the number it would have had
ungrouped. "No grouping" is the default.

### Model ledger

The ledger header names rank, model, requests, tokens, share, and list price. The
rank column is 26 pt trailing; requests 72 pt, tokens 70 pt, share 110 pt, and
list price 88 pt. The model column takes the remainder. Every numeric cell is
trailing-aligned and tabular. At the 980 pt minimum window the numeric columns
compress (rank 20, requests 58, tokens 56, share 66 with a 26 pt track, list
price 60, and 7 pt gaps) so the model name keeps a readable width; the full
geometry returns once the ledger itself passes 560 pt wide.

A row carries three lines of information at most: rank; the model name with an
optional Free tag and a secondary family line; then requests, tokens, a share
track with percent, and list price. Rows use `Spacing.base` horizontal and
`Spacing.tight` vertical padding, separated by a hairline. The selected row takes
Meter Blue at 9 % light / 18 % dark plus a 2 pt Meter Blue leading bar; selection
is also carried by the `.isSelected` accessibility trait, never by colour alone.

Group headers appear only when grouping is not "No grouping". A header is a micro
title with an "N models" label on a 5 % / 8 % neutral wash, above a hairline.
Family groups take the catalog family; models without one collect under "Other
models". Free / paid grouping uses "Free models" and "Paid models".

Share is always share of all recorded tokens in the selected range. It never
uses filtered totals, never uses allowance, and never changes denominator when
grouped. The share track is a 48 pt Meter Blue bar on the neutral share track;
the percent sits in 38 pt beside it. List price is the published token price
summed from the export, never the amount charged and never allowance. A free
model shows `$0.00` and the Free tag.

### Detail rail

The rail header names the selected model, its Free tag when applicable, and a
"family · OpenCode usage export" line, with "Not in catalog" when no family is
known. Below it, a 2 × 2 stat grid on inset cells with 7 pt control radius and a
hairline: Requests ("in this range"), Tokens ("all token types"), Share of tokens
("of recorded tokens"), and List price ("estimated at list").

The rail then shows, in order:

1. "Daily tokens / last 14 days": a 76 pt axis-free capsule chart. Bars use Chart
   Teal in equal slots, cap at 22 pt wide, and scale against the model's own
   peak, with a 2 pt minimum. A day with records but no model tokens is a 2 pt
   zero bar; a day with no record at all is a hollow 3 pt capsule, so a gap stays
   a gap. A hairline closes the chart, with the first date and "Today so far"
   beneath it.
2. Token mix: one split capsule with input, output, and cache only when cache is
   non-zero. Input is Meter Blue, output Chart Teal, cache neutral grey. Each
   part shows its compact token count and percent of the row's tokens.
3. Catalog facts: Active ("N of M days" for the selected range), Context, Input,
   and Output per 1M tokens. Values come from the public catalog. When the
   catalog is unavailable, the block says so and shows an em dash for context
   and unit prices rather than estimating. When the model is not in the catalog,
   it says "Not in catalog", shows em dashes for the missing facts, and keeps
   the export-derived requests and tokens.
4. Footnotes: the free note when the model is free, then the share note, exactly
   "Share is of recorded tokens in the selected range, never allowance. List
   price is the published token price, not the amount charged."

Selection defaults to the first visible row. If a filter removes it, the first
visible row becomes selected. A search or filter with no matches keeps the
ledger and rail in place, shows "No models match" in the ledger with a "Clear
filters" action, and repeats the no-match note in the rail. With no records at
all, the ledger shows "No model usage yet" and the rail asks for a selection
without inventing a row. A no-match state is never an empty white pane.

### Catalog and states

The catalog is fetched at launch and about once a day from the public models
endpoint, without a key, and kept in memory. A failed refresh keeps the previous
catalog; with no catalog at all the page degrades to export-only data. Missing
metadata and missing trend days never blank the ledger: the row always keeps its
requests, tokens, share, and list price.

The page keeps the standard export freshness, retry, waiting, unauthorized, and
unavailable states in the ledger and rail rather than replacing them with
placeholders. Numbers use the same compact and money formatting as Usage history.

## Forecasts

Forecasts is one full-width scrolling column under the unchanged compact meter
band. It renders `ForecastPagePresentation`, which is built from the same
`MonthlyForecastState` and stored readings as the popover, the band, and the
Overview card; the page never recalculates the forecast. Groups are separated by
`Spacing.section` (22 pt).

Anatomy, in order:

1. Page header: "Forecasts" and the method subtitle.
2. A state notice for warm-up, a same-day range that is not ready, waiting after
   reset, monthly at-limit, blocked meter, or a stale last forecast.
3. Hero card: the eyebrow, a confidence chip, the range at 26 pt, the plain
   verdict, and the reset with days remaining. A stale forecast reads "Last
   forecast" and carries its "As of" time in the card and the notice.
4. "Monthly usage" chart card with the observed, projection, and range legend.
5. "This month" meta: readings in the segment, the observed span, last-read
   freshness, and the pace since reset or first reading beside the last 24 h.
6. "How to read it": what the forecast uses, why it has a range, and what it is
   not.

### Forecast chart

The chart is a single 220 pt chart area inside an inset card. The observed line is
Meter Blue at 2 pt with 4 pt points. The projection is a dashed amber line from
the latest reading to the reset, with the projected percent written at its
endpoint. The range band is the same translucent amber as a forecast cell, drawn
between the slow and fast edges. Today is a dashed neutral vertical marker; Reset
is a solid ink marker at the right edge. The
vertical axis labels 0 %, 50 %, 100 %, and the rounded step top when the
projection passes 100 %. The start date sits under the left edge and "Reset"
under the right.

The chart draws the same five-percent scale as the meter: the projection is not
capped, so a value above 100 % raises the axis and lets the reader see it. It has
no entrance animation, so Reduce Motion needs no separate path. The whole card
is one accessibility element with a sentence naming the reading count, the
observed span, and the projected range. Stale charts are labelled "Last monthly
usage chart" and never read as current.

### Forecast states

Warm-up keeps the observed line, with no projection or band, and says what the
forecast needs. A same-day forecast before the first complete day says the range
is not ready and draws no band. Waiting after a reset shows no chart and never
carries the old segment forward. At limit replaces the hero with the red at-limit notice and
keeps the observed line only. A blocked meter pauses the page with the reason
instead of reusing an old range. A stale forecast keeps its last range, labels
it "Last forecast", forces Low confidence, and puts the as-of time in an amber
notice.

When a projection reaches 100 %, the verdict says usage would run out before
the monthly reset. It never names a date for reaching the limit, and the method
block repeats that the forecast cannot predict one.

