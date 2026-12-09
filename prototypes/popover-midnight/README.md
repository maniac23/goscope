# Menu bar popover — C · Console prototype

A throwaway, isolated SwiftUI prototype of the **menu bar popover** using the
selected **C · Console** layout. The A · Stack and B · Tiles explorations were
removed after C was chosen.

This is not production code. It does not touch `Package.swift`, the app target,
the store, the meter, navigation, settings, or any other screen. All values are
mock data.

The question it answers: **what does the popover look like when the three
allowance windows are horizontal cards, and how do those cards behave in every
connection, setup, and limit state?**

## Run

```sh
./build.sh
```

The script builds and opens **GoScope Popover Prototype.app**. It compiles
standalone with `swiftc -parse-as-library`, targets macOS 26, ad-hoc signs the
bundle, and is ignored by git.

The prototype window is a **stage**, not the real popover: it draws a faux macOS
menu bar and an active status item, then places the 360 pt popover beneath it so
height and density can be judged in context. The real popover has no title bar
or traffic lights.

Use the capsule at the bottom of the stage to switch states:

- Live
- Key rejected
- No access
- No key
- Checking
- Offline
- Near limit
- At limit

The sun/moon menu offers System, Light, and Dark. The faux menu bar dot follows
the selected state: green live, amber near-limit or no-access, red key-rejected
or at-limit, grey offline, and no dot for no-key or checking.

To reset the restored window and state:

```sh
pkill -f PopoverPrototype
rm -rf "$HOME/Library/Saved Application State/dev.goscope.popover-prototype.savedState"
./build.sh
```

## Screenshots

Captured at 560 × 760 points on a 2× display. The popover itself is fixed at
360 pt wide and sizes to its content.

| State | Light | Dark |
| --- | --- | --- |
| Live | `screenshots/C-live-light.png` | `screenshots/C-live-dark.png` |
| Key rejected | `screenshots/C-key-rejected-light.png` | `screenshots/C-key-rejected-dark.png` |
| No access | `screenshots/C-no-access-light.png` | `screenshots/C-no-access-dark.png` |
| No key | `screenshots/C-no-key-light.png` | `screenshots/C-no-key-dark.png` |
| Checking | `screenshots/C-checking-light.png` | `screenshots/C-checking-dark.png` |
| Offline | `screenshots/C-offline-light.png` | `screenshots/C-offline-dark.png` |
| Near limit | `screenshots/C-near-limit-light.png` | `screenshots/C-near-limit-dark.png` |
| At limit | `screenshots/C-at-limit-light.png` | `screenshots/C-at-limit-dark.png` |

## What changed from production

- The three meter rows are **horizontal cards**: label and 30 pt tabular percent
  on the left, one full 20-cell track on the right, reset text below.
- The footer now has an **icon beside “Dashboard”** and moves **Settings to an
  icon next to Quit**.
- The selected C structure replaces the A/B switcher with a **state switcher**.
- Notices, empty states, checking, offline, near-limit, and at-limit states are
  now drawn in the card layout.
- Cards keep the prototype-only Meter Blue wash and cell sheen approved for the
  Overview cards. The popover remains one glass plane; cards are tonal groups on
  it, not additional glass or elevation.

## States

| State | Header | Content |
| --- | --- | --- |
| Live | Green dot, “Updated just now” | Three cards and the forecast strip |
| Key rejected | Red dot, “Key rejected · Updated 12 min ago” | Red notice above the last reading, with Open Settings and Open Console |
| No access | Amber dot, “No usage access · Updated just now” | Amber notice above the last reading, with Open Settings and Open Console |
| No key | Grey dot, “Not connected” | “No key” message and Add Key |
| Checking | Spinner, “Checking…” | Progress indicator, “Trying OpenCode Go.”, and Open Settings |
| Offline | Grey dot, “Offline · Updated 12 min ago” | Grey notice above the last reading, with Try Again |
| Near limit | Amber dot, “Near limit · Updated just now” | Three cards; monthly is amber at 92%, plus the forecast |
| At limit | Red dot, “At limit · Updated just now” | Red at-limit notice above the cards; monthly is red at 100%; forecast hidden |

### Limit treatment

Near limit and at limit are intentionally different:

- **Near limit** uses Signal Amber on the monthly card only. The percent, the
  full track, and the word “Near limit” all switch together, and the header and
  menu bar dot turn amber. The forecast stays visible with a 97–100% projected
  range.
- **At limit** uses Signal Red on the monthly card only. The percent, track, and
  word “At limit” all switch together, the header and menu bar dot turn red, and
  a red at-limit notice names the blocking window above the cards. The forecast
  disappears, matching production.
- The 5-hour and Weekly cards stay Meter Blue in both states. Only the Monthly
  window uses attention colours; a rate-limited rolling or weekly window is named
  by the at-limit notice instead of changing its card colour.
- The card word, header word, notice, and accessibility label all carry the
  state. Colour is never the only signal.

## What is preserved

Every state keeps:

- the GoScope header, refresh control, and footer;
- the exact window labels, percentages, full 20-cell 5% scale, and reset strings;
- all three windows at equal weight;
- the monthly forecast content when a reading is present;
- Dashboard, Settings…, and Quit, now with Dashboard’s icon and Settings as an
  icon button beside Quit;
- Meter Blue for normal tracks, green for freshness, amber for near-limit and
  no-access, red for key-rejected and at-limit, grey for offline;
- a 360 pt popover width and content-driven height.

## Prototype limits

- Buttons are visual only. Add Key, Open Settings, Open Console, and Dashboard do
  not open anything. Try Again switches the prototype to the Checking state.
- The refresh control shows a short spinner but does not produce a new reading.
- The prototype does not draw no-readings, unavailable, stale, refresh-failure,
  hover, keyboard-focus, VoiceOver traversal, Reduce Transparency, or Increase
  Contrast variants. Those should be checked against the real contracts after the
  direction is adopted.
- The stage’s title bar and traffic lights are prototype chrome; the real popover
  has neither.
- Notices add height. Key-rejected and no-access with all three cards are the
  tallest states; confirm they fit the shortest supported display before
  shipping, or decide whether a notice should replace the cards instead of
  sitting above them.

## Files

Created or changed in `prototypes/popover-midnight/`:

- `PopoverPrototypeApp.swift` — stage, state model, state switcher, appearance
  menu, and the faux status item.
- `PrototypeTheme.swift` — local GoScope palette, type, spacing, radius, and
  hairline tokens.
- `PrototypeData.swift` — deterministic live, notice, setup, offline, near-limit,
  and at-limit scenarios.
- `PrototypeComponents.swift` — popover shell, C card, meter track, forecast,
  notice, message, footer, and stage menu bar.
- `ScenarioContent.swift` — content composition for every state.
- `build.sh` — standalone build and ad-hoc signing.
- `.gitignore` — ignores the generated app bundle.
- `screenshots/` — eight states in light and dark.
- `README.md`.

No production files were modified.

## Proposed design-doc changes

If C · Console is adopted, record the shipped structure in `DESIGN.md` and mirror
it in `.impeccable/design-full.md` and `.impeccable/design.json`:

1. **Popover anatomy:** header; optional notice; three meter cards; monthly
   forecast strip; footer. The shell stays one 360 pt glass plane with its
   hairline border and window shadow. Cards are tonal content groups, not a
   second plane.
2. **C meter card:** label and 30 pt tabular percent in an 82 pt left column, one
   full 20-cell track 8 pt tall on the right, and reset text beneath. Panel
   radius, `Spacing.inset` padding, `Spacing.base` between cards. In near-limit
   and at-limit states, the attention word sits on the reset line.
3. **Allow cards in the popover.** Replace “Don’t stack cards” with a rule that
   forbids stacked **glass** or elevation, and explicitly permits tonal meter
   cards on the single popover plane. Notices and the forecast remain flat.
4. **Extend the gradient exception:** the same single-hue Meter Blue wash,
   tinted border, and cell sheen approved for Overview may appear on popover
   meter cards. No other gradient is allowed.
5. **Typography:** add a `popover-readout` role at 30 pt semibold tabular. Keep
   the existing 26 pt row readout for any remaining row context.
6. **Footer:** Dashboard is a text link with a leading grid icon. Settings is an
   icon-only gear button beside the Quit power button, with tooltips and
   accessibility labels. Remove the separate text Settings link.
7. **Limit states:** only Monthly uses attention colours. Near limit is amber at
   85–99% with the word “Near limit”; at limit is red at 100% with “At limit.”
   Rolling and weekly limits keep Meter Blue and rely on the named notice. Hide
   the forecast at the monthly limit.
8. **Notice placement:** key-rejected, no-access, offline, and at-limit notices
   sit above the cards. No-key and checking replace the card stack with their
   message and action. Notices keep the tone ink, key ending, action row, and
   combined accessibility label.
9. **Status surfaces:** the header dot and the menu bar dot follow the same
   semantic tones as production. Do not use a dot for no-key or checking.
10. **Manual QA:** add popover checks at 360 pt in light and dark, near-limit and
    at-limit cards, forecast disappearance at the limit, every notice and empty
    state, the new icon-only Settings button, Dashboard’s leading icon, and
    Reduce Transparency, Increase Contrast, and VoiceOver traversal. Check the
    tallest notice states against the shortest supported display.
