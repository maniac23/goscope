# Usage History — Midnight Instrument

A throwaway native SwiftUI prototype of GoScope's **Usage history** screen. It
keeps the current palette, semantic colours, copy, data, and dashboard
navigation, and explores three structurally different ways to arrange the same
information.

The 5-hour, weekly, and monthly meters are intentionally **not** repeated here.
They stay on Overview exactly as they are in the app; this prototype only
changes the history page. The page subtitle says so.

Nothing here is wired into the app target. There are no changes to business
logic, data models, production navigation, or other screens.

## Run

```sh
./build.sh
```

The script compiles a standalone, ad-hoc-signed app and opens it. Use
`./build.sh --no-open` to build without launching. The window opens at
1240 × 920; on a smaller display macOS trims it to the available height.

- **Switch variations** with the toolbar control: `A · Ledger`,
  `B · Console`, `C · Signal`.
- **Switch appearance** with the toolbar appearance menu: System, Light, Dark.
- **Switch range** with the green `7 days` / `30 days` pill in the activity card.
- **Switch metric** with `Requests` / `Tokens` beside the card title.
- **Drill down** by hovering a bar for a tooltip or clicking it to select the
  day. `Today` starts selected.
- The sidebar and page header are static set dressing for context; the other
  destinations are not prototyped.

Mock data lives in `PrototypeData.swift`. It is deterministic: 30 local days
with one no-records gap and 29 recorded days, including a partial today. The
30-day totals are 46,648 requests, 333M tokens, $459.23 list price, with 2,588
requests on the Nov 28 peak. The 7-day range recomputes every total, peak, and
coverage line.

## Chart treatment

The activity card follows the supplied reference: a quiet card, no y-axis and
no grid, one baseline rule, rounded capsule bars, a green peak bar, and sparse
date ticks. Requests use GoScope blue; Tokens use an adaptive teal. The selected
day switches to a dedicated violet fill and gains a 1 pt ink halo, so selection
reads instantly against both data colours. Hover adds a tooltip and a slight
tint.

Colour is still doing semantic work: green marks the peak, the range pill, and
healthy history freshness; teal and violet are chart-only data accents, with
violet also naming the selected day. No status colour changes meaning.

## The three variations

### A · Ledger

[![A · Ledger, dark](screenshots/A-ledger-dark.png)](screenshots/A-ledger-dark.png)

A single flat editorial column. Four totals form a row of inset cards with
metric icons and captions; the activity card takes 100% of the available
content width; the selected day follows inline as a quiet inset card. Supporting
notes and disclosures stay at the foot of the page.

- **Strengths:** the clearest reading order; closest to the existing page and
  the lowest production risk; every comparison is left-to-right and top-down.
  Full-width charting gives the bars room to breathe at every window size.
- **Trade-offs:** the selected day is below the chart, so the chart and its
  detail cannot be read at the same time on a short window; the page is tall.
- **Best for:** shipping the redesign with minimal structural churn.

### B · Console

[![B · Console, light](screenshots/B-console-light.png)](screenshots/B-console-light.png)

A two-column workspace. The left column carries a 2 × 2 metric grid and the
activity card. A persistent day inspector on the right keeps the selected day,
its five metrics, and model shares visible while the chart is explored;
disclosures move into the rail.

- **Strengths:** drill-down and trend stay in view together; the inspector
  gives the page a useful working surface rather than a report to scroll.
- **Trade-offs:** the chart gives up width to the rail; at narrow widths the
  layout needs a breakpoint back to a single column; the rail runs out of
  content before the chart does at this window height.
- **Best for:** people who read one day against the shape of the month.

### C · Signal

[![C · Signal, dark](screenshots/C-signal-dark.png)](screenshots/C-signal-dark.png)

Chart-first. The range total becomes a large token figure with requests and
price as supporting text, and the activity card is the visual centre. The
selected day sits in a horizontal scope strip with a four-colour stacked
model-share bar.

- **Strengths:** the most distinctive and the fastest to scan; the total and
  chart carry the page; day detail stays compact.
- **Trade-offs:** the horizontal strip is dense and will not survive a narrow
  window without a second layout; the large hero can overstate tokens relative
  to the rest of the page.
- **Best for:** a bolder follow-up once the safer structure has shipped.

## What is preserved

- **Information:** both ranges; freshness and manual refresh; requests, tokens,
  list price, and days with records; coverage and gap copy; the requests/tokens
  chart with peak, today, and no-record states; selected-day requests, input,
  output, cache, list price, and top models with shares and tokens; local-day
  note; table and explainer disclosures.
- **No meter duplication:** 5-hour, weekly, and monthly remain on Overview.
- **Semantics:** gaps stay distinct from zero; the peak is green rather than a
  new status colour; selection is never colour-only; freshness and
  partial-today copy remain.
- **Palette and type:** the prototype copies `Palette`, `Spacing`, `Radius`,
  `SurfaceMetrics`, and the `gs*` fonts from `Sources/GoScopeApp/Theme.swift`.
  Teal and violet are chart-only categorical additions; ink and status colours
  keep their existing meaning.
- **Platform conventions:** navigation split view, sidebar, toolbar segmented
  control, `.regularMaterial` tooltip, system segmented pickers, monospaced
  digits, and keyboard-focusable bars.

## Comparison

| | A · Ledger | B · Console | C · Signal |
|---|---|---|---|
| Structure | One column | Two columns + rail | Chart-first column |
| Scan speed | High | Medium | Highest |
| Chart width | Full | Medium | Full |
| Day detail visibility | Below chart | Always beside chart | Below chart |
| Information density | Comfortable | High | High |
| Colour interest | Medium-high | Medium | High |
| Narrow-window risk | Low | High | High |
| Distinctiveness | Medium-high | Medium-high | High |
| Production risk | Lowest | Medium | Highest |

## Recommendation

**Ship A · Ledger.** It is recognisably GoScope, reads in one pass, and changes
the page's hierarchy without changing its contract. It also has the fewest
responsive unknowns: it is already one column, so the 840 pt minimum window and
a future narrower layout both degrade gracefully.

Keep two ideas from the others for later:

1. **B's persistent inspector** once the page has a wide-window breakpoint. It
   is the best answer to "compare this day with the month" and could become the
   selected-day treatment at ≥ 1000 pt.
2. **C's editorial total** as the page's single large number. The 333M token
   hero makes the range legible at a glance; A could adopt a quieter version
   without losing the totals row.

C's four-colour model bar is now distinguishable without opacity, but named
rows still carry shares and tokens more precisely. Treat the stacked bar as a
summary, not a replacement for the table.

## Files

Created in `prototypes/usage-history-midnight/`:

- `MidnightInstrumentApp.swift` — app entry, window, sidebar shell, toolbar
  switcher, appearance menu.
- `PrototypeTheme.swift` — copies of production colour, type, spacing, radius,
  and hairline tokens, plus chart-only accent colours.
- `PrototypeData.swift` — deterministic 30-day mock export, selection, ranges,
  and formatting.
- `PrototypeComponents.swift` — page header, range pill, metric cards/grid,
  stats hero, day heading, model rows/stack, supporting info.
- `PrototypeChart.swift` — shared activity card, axis-free chart, peak bar,
  selection halo, hover tooltip, and gap legend.
- `Variations.swift` — `VariationA`, `VariationB`, `VariationC` and their day
  detail/inspector/strip views.
- `build.sh` — standalone `swiftc` build, Info.plist, ad-hoc signing.
- `.gitignore` — ignores the built app bundle.
- `screenshots/` — the six final light/dark captures used above.

No production files were modified.

## Proposed design-doc changes

If A is adopted, add the following to `DESIGN.md` (and its `.impeccable`
sidecar) as documentation of the shipped structure, not as prototype-only
rules:

1. **Usage history anatomy:** page header with freshness; four metric cards;
   full-width activity card; selected-day card; coverage/gaps note;
   disclosures. Do not repeat the allowance meters here — they belong to
   Overview.
2. **Metric cards:** Requests, Tokens, List price, and Days with records use
   equal-width inset cards with a tinted icon tile, 24 pt value, and a short
   caption. Cards carry meaning with label and caption, never colour alone.
3. **Activity card:** title plus "local days", Requests/Tokens segmented picker,
   peak value with a green-dot caption, green range pill, axis-free chart, and
   conditional gap legend. The card takes the full content width; do not cap it
   at a reading measure.
4. **Chart tokens:** 38% slot-width bars capped at 18 pt for 30 days and 56 pt
   for 7 days, with capsule ends; one baseline rule; no y-axis or grid; sparse
   ticks (three for 30 days, all for 7); green peak bar; violet selected bar with
   a 1 pt ink halo and a 3 pt gap; hollow dot for no records.
5. **Chart colour:** `chart-requests` = meter blue; `chart-tokens` = adaptive
   teal; `chart-peak` = semantic green; `chart-selection` = violet; model
   categories = blue, teal, violet, grey. Keep status colours out of data
   marks.
6. **Spacing:** add a `section: 22px` step between `frame` and page-level
   groups. The prototype needed it consistently; the current scale stops at 16.
7. **New components:** `activity-card`, `range-pill`, `metric-card`,
   `day-card`, `model-share-row`, and `chart-tooltip`. Each pairs colour with a
   word or number, and none uses glass.
8. **Copy rules:** keep "Requests and tokens from the OpenCode usage export. The
   live meter lives on Overview." as the subtitle; keep "Today so far" on a
   partial day; keep "Before export window" and "No records" as distinct gap
   words.
9. **Do:** let the chart own the full content width; keep model shares ranked by
   tokens; use the peak bar as the only green mark in the plot and violet as the
   only selected mark.

A future Models/Forecasts pass can reuse `metric-card`, `model-share-row`, and
the chart tokens. B's inspector and C's stacked bar should be documented only if
they are adopted later.

## Prototype limits

- Mock data only; no store, export, persistence, or refresh.
- Meters are deliberately absent; use the real Overview to review them.
- The sidebar destinations other than Usage history are static.
- Motion is limited to native control feedback; no custom animation is
  specified.
- The date locale is forced to `en-US` so screenshots and copy are stable on
  this machine.
- SwiftUI restores window state between launches. For a clean 30-day state,
  quit the app and remove
  `~/Library/Saved Application State/dev.goscope.usage-history-prototype.savedState`.
