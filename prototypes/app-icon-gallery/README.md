# App icon gallery

Throwaway prototype, filed with the other `prototypes/` spikes. It answers one
question:

> What should the GoScope app icon look like, what should change between the
> light and the dark system appearance, and how do we make the mark say GoScope
> rather than "a monitor"?

No decision yet. This directory is the primary source for the comparison; no
production code was touched.

## Revision history

**Revision 1** proposed three icons built on the OpenCode O — Shade O, Contrast
O and Pixel O. They were set aside: at Dock size they read as the OpenCode app
icon, and two apps with the same mark is a support problem.

**Revision 2** replaced them with Wave, Split and Pixel Bars, retired Mini
Window, and added Reticle.

**Revision 3** makes the three abstract candidates say what GoScope actually
does:

- Wave became **Forecast**: an amber cap line and a dashed projection ending in
  an arrow, not just a signal.
- Pixel Bars became **Two Windows**: a five-cell 5-hour meter and a seven-cell
  weekly meter, right-aligned on their shared cap.
- **Reticle** now frames two meters of different lengths instead of one.
- **Dial** gained an amber cap tick at the end of its sweep. **Split** is
  unchanged.

**Revision 4** labels Two Windows: `5H` and `7D` sit in a left-hand axis column,
and the two rows now share a left start instead of a right cap. The labels carry
the window names; the five- and seven-cell lengths still carry their duration.

All five avoid the OpenCode mark.

## Run

```sh
./build.sh            # build and open the gallery
./build.sh --export   # write captures/ and quit
```

The window:

- Two simulated Docks, light and dark, with the current candidate at 56 pt next
  to stock apps drawn at the same icon margin.
- A 5 × 2 matrix of every candidate in both appearances at 76 pt.
- The current candidate at true size: 16, 32, 64 and 128 pt, in both
  appearances.
- 128 pt light and dark previews of the current candidate.
- `←` `→` flip candidates, `1`–`5` jump to one.
- `Adopt in the Dock (live)` sets the running gallery's Dock icon to the current
  candidate and re-renders it when the system appearance changes. That is the
  theme reaction, live.

The gallery app is a normal Dock app; GoScope itself is `LSUIElement`, so in
production this icon is seen in Finder, About, Settings, notifications and
spotlight, not in the Dock. The Dock here is a judging surface.

## The art

Every candidate is drawn in a 1024 × 1024 box as an 824 pt squircle, the macOS
app-icon proportion, on a transparent canvas with a shadow. The same drawing code
renders at 16 pt and at 1024 px, so the size ladder is the real thing rather than
a scaled-down 1024 export.

## Candidates

| | Variant | GoScope cue | Theme reaction |
| --- | --- | --- | --- |
| A | Forecast | Amber cap line; dashed projection crossing it; latest reading dotted | Tile and grid invert; trace stays blue, cap stays amber |
| B | Dial | 270° gauge with the cap ticked in amber | Tile flips; track flips with it; arc and cap stay |
| C | Split | Diagonal channel cut through the tile, meter filling it | Deliberately inverted: ink tile in light, paper tile in dark |
| D | Two Windows | Labelled five-cell `5H` row over a seven-cell `7D` row, sharing a left start | Tile flips; empty cells flip; fills stay blue |
| E | Reticle | Scope brackets around a short 5-hour meter and a longer weekly meter | Tile flips; brackets and tracks flip; fills stay blue |

**Forecast** is the only candidate that shows a limit and a future at the same
time. **Two Windows** is the most literal: the two rolling windows are the
product, and the labels plus the 5/7 cell counts say it without a legend.
**Reticle** is the most on-name and puts the two windows inside the scope.
**Split** remains the boldest object, and **Dial** remains the legibility
control.

## What the first pass showed

- **Forecast holds at 16 pt** as a blue trace under an orange rule. The arrowhead
  merges into the line end below 32 pt, so the "forecast" reading depends on the
  cap line there.
- **Two Windows** now reads as a labelled chart: `5H` over `7D`, with three blue
  cells in each row and the five/seven cell lengths showing the window sizes.
  The labels are crisp at 128 and 64 pt, a smudge at 32, and gone at 16; the
  cell counts are what survive at true size.
- **Reticle** now shows two unequal meters at 32 pt and above. At 16 pt the
  brackets carry the mark and the readout becomes a single dash; it is the
  weakest of the five at true size.
- **Dial's amber cap tick** is a nice detail at 128 pt and invisible at 16, which
  is acceptable for a control.
- **Split** still has the strongest silhouette; the diagonal is the first thing
  you see in the Dock.
- **No candidate shares the OpenCode app icon's tall rectangular O.**

## Theme reaction

The prototype runs the fallback production mechanism: `NSApp.applicationIconImage`
is rebuilt from the same vector code for `NSApp.effectiveAppearance`, and the
gallery listens for `AppleInterfaceThemeChangedNotification` to redraw and to
refresh the Dock tile. That is what the live toggle demonstrates.

Production should prefer a real bundle icon so Finder, About, notifications and
the Dock all agree:

1. **Best (macOS 26):** build an Icon Composer `.icon` with Any / Dark / Tinted
   appearances, compile it with `actool` into `Assets.car`, and set
   `CFBundleIconName`. The system chooses the appearance; no runtime swap, and
   the Finder icon follows the theme. This requires `build-app.sh` to copy the
   compiled resources and the `Info.plist` keys, which it does not do today.
2. **Fallback:** ship a light `.icns` as the bundle icon and swap
   `applicationIconImage` for dark. The Dock tile reacts live, but Finder keeps
   the light icon until relaunch, and the About panel can disagree with the Dock.
3. **Tinted** is a separate decision. Forecast and Two Windows have enough solid
   area to survive a monochrome tint; Split's channel and Reticle's brackets do
   not. If tinted is in scope, the candidate needs a monochrome variant, not just
   a desaturation.

The swap must key off `effectiveAppearance` (or the theme-changed notification),
not `NSApp.appearance`, which only reflects a forced app-level appearance.

## What to look for

1. **Forecast:** does the amber line read as a cap, or as a highlight? Would an
   arrowhead at 16 pt make the forecast clearer, or is the trace enough?
2. **Two Windows:** do the `5H` / `7D` labels read in the Dock at 56 pt, or do
   they look like dirt on the left edge? If they read, the icon explains itself;
   if not, the cell counts have to do all the work.
3. **Reticle at 16 pt**, in the ladder and the Dock. If the two meters disappear,
   drop it rather than defend it.
4. **The dark Dock.** Flip the system appearance with `Adopt in the Dock` on.
   Forecast and Two Windows invert the tile; Split inverts figure and ground.
   Does the reaction feel intentional?
5. **Distance from OpenCode.** Stand the Dock next to the OpenCode app icon.
   None of these should be mistaken for it at 56 pt. If one is, it is out.

## Captures

`captures/` is generated by `./build.sh --export`:

- `app-icon-gallery.png` — the gallery window.
- `app-icon-sheet.png` — a one-page contact sheet at 2× with 128 pt previews and
  a true-size ladder.
- `icons/A-light.png`, `icons/A-dark.png`, … — 1024 px exports of every
  candidate in both appearances.

![Gallery](captures/app-icon-gallery.png)

## Trademark note

None of the revision-3 icons use the OpenCode mark. The app icon can therefore be
a GoScope mark, while the menu-bar icon tracked in #47 keeps the O. If a family
resemblance is still wanted, that is now a deliberate choice rather than an
accidental collision. The OpenCode brand page forbids recolouring the official
logo and implying endorsement; none of these candidates do either.
