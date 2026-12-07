# Overview — Midnight Instrument prototype

A throwaway, isolated SwiftUI prototype of the **Overview** screen, exploring
three structures in the visual direction established by the Usage history
prototype.

This is not production code. It does not touch `Package.swift`, the app target,
the store, the meter, navigation, or any other screen. All values are mock data.

The question it answers: **what should Overview look like when the three live
allowance windows are the page's primary instrument, presented as equal cards,
with the forecast and destination links supporting them?**

## Run

```sh
./build.sh
```

The script builds and opens **GoScope Overview Prototype.app**. It compiles
standalone with `swiftc -parse-as-library`, targets macOS 26, ad-hoc signs the
bundle, and is ignored by git.

Use the toolbar to switch variations:

- **A · Meterboard**
- **B · Console**
- **C · Horizon**

The appearance menu offers System, Light, and Dark. The sidebar and window
chrome are shared by all three variations. The three non-Overview destinations
show a placeholder so the navigation is visibly preserved.

To reset the restored window and state:

```sh
pkill -f OverviewPrototype
rm -rf "$HOME/Library/Saved Application State/dev.goscope.overview-prototype.savedState"
./build.sh
```

## Screenshots

| Variation | Dark | Light |
| --- | --- | --- |
| A · Meterboard | `screenshots/A-meterboard-dark.png` | `screenshots/A-meterboard-light.png` |
| B · Console | `screenshots/B-console-dark.png` | `screenshots/B-console-light.png` |
| C · Horizon | `screenshots/C-horizon-dark.png` | `screenshots/C-horizon-light.png` |

Captured at 1240 × 863 points on a 2× display.

## Design changes from production

- The compact meter band is **hidden on Overview** because it repeats the three
  cards. It remains available on the other destinations, which do not carry
  their own meter reading.
- Live status and update time move into the **Overview page header**, so hiding
  the band does not remove freshness information.
- The three allowance windows are **cards** on every variation.
- The separate **history freshness line is removed** from Overview. History
  freshness remains a Usage history concern.
- Page content uses **100% of the available detail width**. The former 780 pt
  cap is removed.
- Cards use a **prototype-only meter-blue gradient wash**, and filled meter
  cells have a subtle top-to-bottom sheen.

## Colour and gradients

`DESIGN.md` currently says: “Don’t add a status accent beyond Signal Amber and
Fresh Green, a gradient, or an illustration.” The gradient treatment here is a
deliberate prototype exploration, not a ship-safe default.

The wash uses only Meter Blue and Meter Fill. It introduces no new hue, no
rainbow, no glow, and no elevation. The 20-cell scale remains the only progress
encoding. If the direction is approved, the no-gradient rule must be amended
narrowly; otherwise the flat card surface remains the conservative fallback.

## What is preserved

Every variation keeps:

- the existing sidebar, window title, refresh control, and GoScope palette;
- all three allowance windows at equal weight;
- the window label, percent used, full 20-cell meter, and reset text;
- live status and update time, now in the page header on Overview;
- the monthly forecast placeholder and its action;
- the Usage history, Models, and Forecasts entry points;
- the 5-hour, Weekly, and Monthly hierarchy and reset-time wording;
- meter blue for tracks, green for status, and amber reserved for monthly
  attention. No new semantic colour is introduced.

The prototype intentionally does not draw not-connected, no-reading, unavailable,
near-limit, rate-limited, loading, or accessibility variants. Those states should
be designed against the real `OverviewSummary` and `MeterBandPresentation`
contracts after a direction is chosen.

## Variations

All three share the blue-tinted card surface and gradient meter cells.

### A · Meterboard

Three equal cards: label, 44 pt tabular percent, 14 pt 20-cell track, and reset
text. The forecast sits in a card beside a 300 pt “Go deeper” ledger.

- **Strengths:** the clearest comparison of the three windows; the cards give
  each reading a stable target without adding navigation; closest to the current
  information architecture and the lowest implementation risk. The lower split
  fills the page without competing with the numbers.
- **Risks:** the page still ends early on a tall display; the lower-left forecast
  card can feel light beside the three-row ledger.
- **Best for:** shipping the card treatment without changing the page contract.

### B · Console

Three full-width stacked cards: label, 34 pt percent, and a wide 12 pt track on
one line, reset text underneath. A 300 pt right rail carries the forecast card
and destination ledger, separated by a hairline.

- **Strengths:** the strongest scanning rhythm and the widest tracks; small
  differences between windows are easiest to see; the rail makes the forecast
  and destinations a stable secondary column.
- **Risks:** it reads as an operational console rather than a summary; the
  stacked cards spend vertical space; the left column and rail do not always end
  on the same baseline.
- **Best for:** a denser dashboard or a future wide-window layout.

### C · Horizon

Three equal cards with 52 pt numbers and 10 pt tracks, followed by a full-width
forecast shelf and three destination cards.

- **Strengths:** the most distinctive and the most immediate headline reading;
  the full-width forecast shelf and destination cards give the lower page a clear
  hierarchy and a faster route into the three destinations.
- **Risks:** the larger cards plus six cards on one page can feel card-heavy;
  the 52 pt numbers are harder to compare across the row than A's 44 pt numbers;
  it is the furthest from the current screen.
- **Best for:** a bolder editorial direction, or a future version that removes
  the persistent band from Overview.

## Comparison

| | A · Meterboard | B · Console | C · Horizon |
| --- | --- | --- | --- |
| Structure | Three equal cards + split lower section | Three stacked cards + right rail | Three larger cards + shelf + destination cards |
| Fastest to scan | Strongest for comparison | Strongest per reading | Strongest headline |
| Closest to today | Yes | No | No |
| Implementation risk | Lowest | Medium | Highest |
| Best use of wide windows | Good | Good | Good |
| Repetition with the band | None on Overview | None on Overview | None on Overview |
| Production recommendation | **Yes** | Later alternative | Directional only |

## Recommendation

**Keep A · Meterboard as the layout direction.**

It gives Overview the same confident instrument quality as the approved Usage
history work while keeping the three-window comparison and the existing page
contract intact. Removing the band is the right call: the cards are now the
instrument, and the page has one status line instead of two.

Borrow two ideas only if they earn their place after implementation:

- B’s wide stacked cards are a better fit than A if Overview later becomes a
  dedicated wide-window dashboard.
- C’s destination cards are a possible replacement for A’s text ledger if the
  page needs more colour and a faster route into the three destinations. They
  should not be combined with C’s six-card page.

The gradient is the open decision. It looks richer in both appearances, but it
contradicts the current design rule. Choose one:

1. **Amend the rule** to allow a single-hue meter-blue wash and cell sheen on
   Overview cards, with no other gradients in the app.
2. **Keep the rule** and ship the same cards with a flat blue tint and solid
   meter cells.

Do not add multi-hue gradients, decorative glows, or a second accent colour to
Overview without revisiting the semantic-colour system.

## Files

Created in `prototypes/overview-midnight/`:

- `OverviewPrototypeApp.swift` — app shell, sidebar, toolbar, appearance menu,
  conditional band.
- `PrototypeTheme.swift` — local copy of the GoScope palette, type, spacing,
  radius, and hairline tokens.
- `PrototypeData.swift` — deterministic meter and destination data.
- `PrototypeComponents.swift` — page header, card surface, meter cards, stacked
  channel cards, cell track, forecast panel, destination ledger/cards, compact
  band.
- `Variations.swift` — A · Meterboard, B · Console, C · Horizon.
- `build.sh` — standalone build and ad-hoc signing.
- `.gitignore` — ignores the generated app bundle.
- `screenshots/` — six light/dark captures.
- `README.md`.

No production files were modified.

## Proposed design-doc changes

If A is adopted, record the shipped structure in `DESIGN.md` and its
`.impeccable` sidecar:

1. **Overview anatomy:** full-width page header with live status at the right;
   one “Live allowance” section with three equal cards; forecast and destination
   ledger below. The persistent band is omitted on Overview and remains on
   destinations that do not carry their own meter reading.
2. **Meter card component:** label with optional attention word, 44 pt tabular
   percent with a 13 pt `%`, 14 pt 20-cell track, and reset text. Inset surface,
   12 pt radius, 0.5 pt hairline border, 14 pt padding. Cards share one row with
   a 9 pt gap. Do not separate them with vertical hairlines.
3. **Scale:** keep 20 cells at 5% each, a 2 pt gap, and the existing 1 pt cell
   radius. The track is meter blue; only monthly attention may change it to
   amber or red.
4. **Typography:** add a `meter-readout` role at 44 pt semibold tabular for
   Overview cards. Keep the existing 26 pt compact readout and 34 pt stacked-card
   variant for other contexts; reserve 52 pt for a future editorial layout.
5. **Spacing:** add `section: 22px` between the page header, the live allowance
   section, and the lower supporting section. The current scale stops at 16.
6. **Width:** Overview fills the available detail width. Keep the existing 16 pt
   outer padding; remove the 780 pt content cap for this destination.
7. **Status and freshness:** Overview shows live status and update time in the
   page header. Do not repeat a separate “History updated …” line; history
   freshness belongs to Usage history. The compact band does not appear on
   Overview.
8. **Forecast panel:** inset surface, 12 pt radius, hairline border, title row
   with a meter-blue glyph, 15 pt headline, 11 pt supporting copy, and a plain
   link. Do not use glass or a second card inside it.
9. **Destination ledger:** a “Go deeper” label, icon, title, one-sentence
   summary, chevron, and hairline separators. Keep it vertical beside the
   forecast in A; do not duplicate the navigation in both a list and cards.
10. **Gradient rule:** if the wash is approved, replace the blanket ban with a
    narrow permit for a single meter-blue gradient on Overview meter cards and a
    top-to-bottom sheen on filled cells. Keep decorative glows, multi-hue
    gradients, and gradients that carry meaning prohibited.
11. **Do:** let the three numbers lead; keep the forecast and links visually
    quieter; use green only for status and amber only for attention; preserve
    the exact reset strings and the “live meter lives on Overview” division of
    labour with Usage history. Do not add time-to-limit language or a projected
    percentage while the projection is absent.

B and C should be documented only if their structures are adopted later.
