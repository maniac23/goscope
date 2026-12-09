# Status icon gallery

Throwaway prototype, filed with the other `prototypes/` spikes. It answers one
question:

> Which OpenCode-family mark should represent GoScope in the menu bar, and how
> should that mark carry the warning state — a shaded window, one coloured
> stroke, a level bar, or a separate prompt glyph?

The decision (2026-12-09): **A — Shade O**. It is tracked for production in
#47; this directory stays as the primary source for the comparison. No
production code was touched.

## Run

```sh
./build.sh            # build and open the gallery
./build.sh --export   # write captures/ and quit
```

The window:

- Two simulated menu bars, light and dark, with all five candidates at true size
  (20 × 18 pt) among stock status items.
- A matrix of every state × both appearances at true size and 4×.
- A 5× light/dark preview of the current state.
- `←` `→` flip variants, `1`–`7` pick a state.
- An optional real `NSStatusItem` that mirrors the current variant and state, so
  the candidate can be judged against the actual desktop.

## The OpenCode mark

Official brand page: <https://opencode.ai/brand>. The logo is a pixel-grid,
square-cornered **O**:

- 4:5 proportions, minimum 16 × 20 px.
- The stroke is a quarter of the width.
- The counter's lower two-thirds carry a 20% ink shade; the upper third is open.
- Light ink `#1F1F1F` at 70% for the lighter tone, dark `#EEEEEE` at 72%.
- Do not recolour, gradient, squash, or add effects; do not imply endorsement.
  OpenCode and the logo are trademarks of Anomaly.

Every candidate below is a **derivative**, not the official asset, drawn at
13.12 × 16.4 pt in a 20 × 18 pt box (4:5 with a quarter-width stroke).

## Candidates

| | Variant | State lives in | Concept |
| --- | --- | --- | --- |
| A | Shade O | the counter shade's lower two-thirds | The official two-tone structure, tone replacing the grey |
| B | Base O | the O's bottom stroke | The frame stays whole; the base line lights up |
| C | Corner O | the top-right stroke corner | Smallest colour area, the O otherwise untouched |
| D | Meter O | a level bar inside the counter | The O is the window, the bar is the allowance |
| E | Prompt | the block cursor | `>` chevron and cursor; the only non-O mark |

State → tone mirrors `StatusItemState.warningTone`: red for rejected/at limit,
amber for near limit/no usage access/stale, grey for offline. With no tone, A and
D fall back to the brand's 20% counter shade; the rest stay all-ink.

## Decision

A wins. It is the only O whose tone reads at true size, and its counter is the
same meter the popover draws. The cost is accepted consciously: the mark reads
as OpenCode more than as GoScope, and it recolours the logo's counter (see the
trademark caveat below).

## What the first pass showed

- **A is the only O whose state reads at true size.** The tone fills the lower
  two-thirds of the counter, so it survives the heavy frame. It is also the most
  literal use of the mark, which is exactly its problem: it reads as OpenCode,
  not as GoScope.
- **B works**, but at 1× the base line can read as an underline. It is the best
  option that leaves the official counter alone.
- **C is a speck.** A 3.3 pt corner square disappears next to wifi and battery.
- **D is the best meter metaphor** but the 2.2 pt bar is small; it needs a
  different level treatment if it wins.
- **E is the most legible at 1×** and the least OpenCode-specific; it reads as
  "another terminal app".

## What to look for

1. **At 18 pt**, next to wifi/battery: does the mark read, or is it a black
   square? A and E are the extremes.
2. **The fine state**: A and D fall back to the brand's 20% counter shade; B, C
   and E are all ink. Do A/D look broken without colour?
3. **Colour carrying state**: DESIGN.md says no state is colour-only. The
   accessibility label always carries the word, but a sighted user only sees the
   icon. A/B/D keep ink in the frame; E keeps ink in the chevron; C barely
   changes at all.
4. **Translucency**: the simulated bars sit on a light and a dark wallpaper with
   colour blobs, because the real bar is translucent and the system does not
   manage contrast for a non-template image.

## Trademark caveat

A–D are derivatives of a trademarked mark, and the brand page explicitly forbids
recolouring the logo and implying endorsement. That is fine for a personal
prototype; before distributing, either get permission, keep the official logo
out of the mark, or use the sanctioned integration badge in About/README and let
the menu bar carry a GoScope mark instead. E avoids the issue but loses the
OpenCode association.

## Production caveats (not solved here)

- With any tone the image cannot be `isTemplate`; the ink must be a dynamic
  colour (`labelColor`) and the image must be rebuilt when the effective
  appearance changes. `StatusItemImageFactory.make` currently returns a cached
  non-template image, so shipping a coloured variant needs a rebuild path.
- With no tone, A and D can stay template images (the counter shade is alpha),
  which is the cheapest state to ship.
- Coloured pixels opt out of the menu bar's vibrancy and its automatic contrast
  against the wallpaper. A's large counter area is the most exposed; B and C
  have the least colour.
- `NSStatusItem.variableLength` gives back the 20 × 18 pt box here; the 4:5 mark
  is 13.12 × 16.4 pt so it aligns optically with stock glyphs.

## Captures

`captures/` is generated by `./build.sh --export`:

- `status-icon-gallery.png` — the gallery window.
- `status-icons-light-8x.png`, `status-icons-dark-8x.png` — 8× contact sheets,
  every variant × state.

![Gallery](captures/status-icon-gallery.png)
