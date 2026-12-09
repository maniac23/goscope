# App icon gallery

Throwaway prototype, filed with the other `prototypes/` spikes. It answers one
question:

> What should the GoScope app icon look like, what should change between the
> light and the dark system appearance, and how do we keep it from reading as
> the OpenCode app icon?

No decision yet. This directory is the primary source for the comparison; no
production code was touched.

## Revision 2

Revision 1's A, C and D — Shade O, Contrast O and Pixel O — were set aside after
review: all three are built on the OpenCode O, and at Dock size they read as the
OpenCode app icon. Two apps with the same mark is a support problem, not a
branding one.

Revision 2 replaces them with **Wave**, **Split** and **Pixel Bars**, and retires
**Mini Window** (it collapsed below 32 pt). **Dial** stays as the control that
was never confusable. **Reticle** is the new fifth candidate: the app's name
drawn as a scope, with no letterform.

Every revision-2 candidate avoids the OpenCode mark. That is the constraint the
next round is judged against.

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

| | Variant | Structure | Theme reaction |
| --- | --- | --- | --- |
| A | Wave | An oscilloscope trace over a three-line grid, with the latest reading dotted. No letterform | Tile and grid invert; trace and fill stay blue |
| B | Dial | A 270° gauge with track, filled arc and knob | Tile flips; translucent track flips with it |
| C | Split | A diagonal channel cut through a solid tile, the channel in the opposite theme, its lower half filled with the meter | Deliberately inverted: ink tile in light, paper tile in dark |
| D | Pixel Bars | A five-column bar chart in the brand's pixel grid, every crest in accent | Tile and bar ink invert; accent crests stay |
| E | Reticle | Four corner brackets framing one meter: a scope and an allowance bar | Tile flips; brackets and track flip, fill stays blue |

The **Wave** is the only candidate that says "usage over time" at 16 pt. The
**Split** is the boldest object in the Dock and the only reaction that is a real
figure/ground swap. The **Pixel Bars** is the most literal reading of a usage
monitor. The **Dial** is the control: the most legible at 16 pt and the most
generic. The **Reticle** is the most on-name, and the one with the smallest-size
risk.

## What the first pass showed

- **Wave holds at 16 pt.** The trace reads as a series even when the grid and
  the fill disappear; the blue line plus one accent dot is enough.
- **Split is the strongest silhouette.** At 16 pt it is an ink tile with a blue
  diagonal, and the inversion is obvious when the theme flips. The risk is
  semantic: a diagonal channel can read as "blocked" before it reads as
  progress.
- **Pixel Bars survives 16 pt** as an ascending block. The crest cells merge
  into a blue top edge, but the chart shape is still there.
- **Reticle is the weak one at true size.** At 32 pt and above it is clearly a
  scope; at 16 pt the four brackets close up toward a frame and the meter is a
  dash. It is not an O, but it loses the idea at the size that matters most.
- **Dial is still the most legible** and still the most generic gauge. It is
  useful as the "does it need to say GoScope at all?" control.
- **No revision-2 icon shares the OpenCode app icon's tall rectangular O.**
  Reticle comes closest at 16 pt, where the brackets blur into a frame; that is
  the one to check in the Dock.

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
3. **Tinted** is a separate decision. Wave and Pixel Bars have enough solid area
   to survive a monochrome tint; Split's channel and Reticle's brackets do not.
   If tinted is in scope, the candidate needs a monochrome variant, not just a
   desaturation.

The swap must key off `effectiveAppearance` (or the theme-changed notification),
not `NSApp.appearance`, which only reflects a forced app-level appearance.

## What to look for

1. **Wave vs Pixel Bars.** Both say "usage", one as a signal and one as a chart.
   Which one is GoScope at a glance?
2. **Split's slash.** Is it a bold progress cut, or does it read as "blocked"?
   Charging it with the blue meter is the fix if it reads as the latter.
3. **Reticle at 16 pt**, in the ladder and in the Dock. If it disappears, drop
   it rather than defend it.
4. **The dark Dock.** Flip the system appearance with `Adopt in the Dock` on.
   Wave, Pixel Bars and Reticle invert the tile; Split inverts the figure and
   ground. Does the reaction feel intentional?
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

Revision 2 deliberately does not use the OpenCode mark. The app icon can
therefore be a GoScope mark, while the menu-bar icon tracked in #47 keeps the O.
If a family resemblance is still wanted, that is now a deliberate choice rather
than an accidental collision. The OpenCode brand page forbids recolouring the
official logo and implying endorsement; none of the revision-2 candidates do
either.
