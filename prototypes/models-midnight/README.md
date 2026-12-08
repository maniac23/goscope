# Models prototype — Midnight Instrument

Throwaway native SwiftUI exploration of the Models screen described in
[issue #36](https://github.com/maniac23/goscope/issues/36). It is isolated from
production: `Package.swift`, the app target, data models, navigation, and every
other screen are untouched.

The question: **how should a model-centric ledger look and behave inside
GoScope?** The prototype answers layout and hierarchy only. Catalog fetching,
aggregation, persistence, and tests remain production work.

## Run

```sh
cd prototypes/models-midnight
./build.sh
```

`./build.sh --no-open` builds without launching. The result is
`GoScope Models Prototype.app`.

The app opens at 1240 × 920 (screen-limited to 1240 × 863 here), with a native
sidebar, the compact allowance band, and the Models destination selected.
Switch layouts with the toolbar control:

- `A · Ledger`
- `B · Console`
- `C · Atlas`

The appearance menu offers **System**, **Light**, and **Dark**. The number and
date formatting is fixed to `en-US` so screenshots do not inherit the host
locale.

## What the screen contains

All three variations use the same controls and mock state:

- 7-day and 30-day ranking by total tokens.
- Search, family filter, free-only toggle, and grouping by none, family, or
  free/paid. Filters combine; **Clear filters** resets search, family, and
  free-only, but deliberately leaves grouping alone.
- Requests, tokens, token share, and list price per model.
- Free models tagged **Free** and priced at `$0.00`.
- A persistent or inline detail view with requests, tokens, share, list price,
  a 14-day token trend, input/output token mix, active days, context, input
  price, and output price.
- Missing catalog metadata (`Unlisted Preview`) degrades to `—`,
  “Not in catalog”, and “Catalog metadata unavailable. Prices and context are
  omitted, not estimated.”
- Missing history days (two in the 30-day mock) do not blank the ledger.
- Empty-filter state with a clear recovery action.
- No-selection state when the filter removes every row.
- The meta line reports visible tokens and list price when filters are active;
  the share denominator stays the full recorded range.

Share is always **of recorded tokens in the selected range**, never allowance.
List price is **published list price**, not amount charged. The footnote repeats
both rules.

The compact meter band is kept because it is app chrome on non-Overview
destinations; it is not part of the Models content. It now copies the production
band: `5 hr`, `Week`, and `Month` labels in a 34 pt column, a 44 pt percent
column, an inline 20-cell track at 4 pt tall, and a readout line with live
status on the left and history freshness on the right. Hover, pin, arrow-key
focus, Return, and Escape behave as they do in production.

## Mock data

Deterministic, in `PrototypeData.swift`:

- 17 models across 30 local days ending today.
- Missing history days at indexes 8 and 16; today is partial.
- 30-day totals: **36.3M tokens**, **$68.44 list price**, top three models hold
  **47%** of recorded tokens.
- 7-day totals: **8.7M tokens**, **$16.44 list price**.
- Selected model: **GPT-5.6 Luna**, 6.0M tokens, 17% share, $2.42 list price.
- Free models: **Beam Contributor** and **Gemini 4 Flash**.
- Metadata fallback: **Unlisted Preview**.

## Variations

### A · Ledger

Full-width ranked table with four fixed numeric columns and a persistent
288 pt detail rail on the right. The table gets the remaining width, keeps a
pinned footnote, and uses a 2 pt Meter Blue leading bar plus a 9% blue wash for
the selected row. Group headers appear only when grouping is active.

Best for comparing many models: rank, requests, tokens, share, and price stay
in one column stack while the selected model’s profile remains visible.

### B · Console

A 340 pt model list on the left, controls stacked inside that column, and a
profile-style detail pane on the right. Each list row carries name, family,
tokens, share, and requests. The detail pane opens with a large token value,
then a two-column stat grid, a taller trend, token mix, catalog facts, and the
footnote.

Best when the selected model matters more than comparing every row at once.

### C · Atlas

A full-width token-share ribbon above the ranked lanes, with the selected
segment outlined. Rows are compact and the detail opens inline underneath the
selected model, so the ledger and the profile share one scroll surface.

Best as a bolder, share-first direction. It is the most distinctive layout, but
the least efficient for comparing prices down a column.

## Comparison

| | A · Ledger | B · Console | C · Atlas |
|---|---|---|---|
| Primary affordance | Compare rows | Read one model | See token share |
| Detail placement | Persistent rail | Persistent profile pane | Inline expansion |
| Scan requests/tokens/price | Strongest | Moderate | Good, but interrupted by the expanded detail |
| Search and filter space | One toolbar row | Stacked in the list | One toolbar row |
| Density at 1240 pt | High | Medium | Medium–high |
| Distinctiveness | Familiar, precise | Editorial, calm | Boldest |
| Production risk | Lowest | Medium | Highest |
| Main weakness | 288 pt rail limits the table at narrow widths | Less direct row-to-row comparison | Selecting a row shifts everything below it |

## Recommendation

**Ship A · Ledger.**

It fits issue #36 most directly: a complete ranked ledger with every required
field, reliable filtering, and a detail rail that never hides the list. It also
has the clearest production path: the existing table patterns, row selection,
and detail content can be implemented without inventing a new navigation model.

Borrow two things from the other variants:

- B’s larger daily-token trend and its stronger “selected model” header.
- C’s share ribbon only if the team later wants a share-first summary above the
  ledger. Do not replace the table with the ribbon.

Avoid B’s stacked controls at normal width; they spend too much vertical space
before the first row. Avoid C as the default because the inline detail interrupts
comparison and every selection reflows the remaining lanes.

## Files

Created in this directory:

- `ModelsPrototypeApp.swift` — app shell, sidebar, toolbar switcher, appearance
  menu, shared state.
- `PrototypeTheme.swift` — local copies of GoScope palette, type, spacing, and
  radius tokens plus the chart accents this screen uses.
- `PrototypeData.swift` — deterministic models, catalog, daily data, filtering,
  grouping, ranking, share, and price calculations.
- `PrototypeComponents.swift` — page header, controls, meter band, table pieces,
  free tag, share track, detail components, empty and no-selection states.
- `Variations.swift` — A, B, and C layouts.
- `build.sh` — standalone `swiftc` build with ad-hoc signing.
- `.gitignore` — ignores the local app bundle.
- `screenshots/` — six 1240 × 863 pt captures at 2×:
  `A-ledger-{light,dark}.png`, `B-console-{light,dark}.png`,
  `C-atlas-{light,dark}.png`.
- `README.md` — this file.

No production file was modified.

## Proposed docs changes

If A is adopted, add a **Models** section to `DESIGN.md` (and mirror it in
`.impeccable/design-full.md` and `.impeccable/design.json`):

- Page anatomy: header and range, one control row, ledger and 288 pt detail
  rail. Do not use generic metric cards for the table.
- Ledger: rank models by tokens; columns `#`, `Model`, `Requests`, `Tokens`,
  `Share`, `List price`; tabular numerals; tokens in ink, secondary numerals in
  secondary ink.
- Selection: 2 pt Meter Blue leading bar and 9% Meter Blue wash; selection is
  also exposed to accessibility.
- Share: 48 pt track, 4 pt height, Meter Blue; always labelled as share of
  recorded tokens in the range.
- Detail rail: Requests, Tokens, Share of tokens, List price, 14-day token
  trend, Input/output mix, Active days, Context, Input price, Output price, and
  the share/price footnote.
- Chart: Chart Teal for the token trend, Meter Blue for input, tertiary grey for
  output, no y-axis; missing days remain gaps rather than zeros. Trend bars use
  the Usage history capsule shape, sit in equal slots, cap at 22 pt wide, and
  keep a hollow three-point marker for a missing day.
- Missing metadata: em dash for price, “Not in catalog” for catalog fields, and
  an explanatory sentence. Never estimate a price.
- Free: green outline `Free` tag and `$0.00`; green is not used for paid models.
- Meter band: reuse the production `MeterBandView` anatomy rather than a page-
  specific variant; labels are `5 hr`, `Week`, and `Month`, with one readout line
  for status and history freshness.
- Empty and no-selection states: keep the header and filters, state what
  happened, and offer **Clear filters**.
- Controls: search, family, free-only, grouping; grouping choices are no
  grouping, family, free/paid.
- Proposed components: `model-ledger`, `model-row`, `share-track`,
  `detail-rail`, `detail-stat-grid`, `token-trend`, `token-mix`,
  `catalog-facts`, `free-tag`, `no-models-match`.
- Proposed copy rules: “Share of recorded tokens”, “List price, not amount
  charged”, “Not in catalog”, “Prices and context are omitted, not estimated.”

Add human-only checks to `docs/manual-qa.md`:

- 7- and 30-day ranking totals and ordering.
- Search, family, free-only, and all three groupings, including combinations.
- Empty-filter state and **Clear filters**.
- Free tags and `$0.00`; missing catalog row and detail fallback.
- Selected row, detail rail, 14-day trend missing days, and token mix.
- Light, dark, Increase Contrast, and Reduce Transparency; minimum 980 × 700.

## Prototype limits

- Catalog data is local and static; there is no launch fetch or daily refresh.
- Aggregation is representative, not the production implementation.
- No persistence, tests, or error handling beyond what makes the prototype
  runnable.
- The meter band is copied chrome, not a Models behavior.
- These are layout explorations, not a final accessibility or localization pass.
