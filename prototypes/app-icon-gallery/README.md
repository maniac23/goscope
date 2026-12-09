# App icon gallery

Throwaway prototype, filed with the other `prototypes/` spikes. It answers one
question:

> What should the GoScope app icon look like, and what should change between the
> light and the dark system appearance?

No decision yet. This directory is the primary source for the comparison; no
production code was touched.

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

This is a derivative of the OpenCode mark only where it says O. See the
trademark caveat below.

## Candidates

| | Variant | Structure | Theme reaction |
| --- | --- | --- | --- |
| A | Shade O | The OpenCode O; the counter's lower two-thirds are the meter | Tile and ink invert; meter blue stays |
| B | Dial | A 270° gauge with track, filled arc and knob; no O | Tile flips; the translucent track flips with it |
| C | Contrast O | The O punched out of a solid tile; figure and ground swap | Deliberately inverted: black icon in light mode, paper icon in dark |
| D | Pixel O | The brand's pixel O enlarged: 4 × 5 cells, clipped corners, accent base | Tile and ink invert; accent base stays |
| E | Mini Window | A tiny window with traffic lights, prompt and meter | Tile flips; the window stays dark in both |

The **Dial** is the only candidate that is a meter first and a logo second. The
**Contrast O** is the most distinctive object in a Dock and the only one whose
theme reaction is an idea rather than an inversion. The **Shade O** is the
coherent choice if the icon should match #47's menu-bar mark. The **Pixel O** is
the typographic brand statement. The **Mini Window** is the plainest "utility
app".

## What the first pass showed

- **At 16 pt, A and D both reduce to a heavy frame with a blue bar.** They stay
  distinguishable only because D's silhouette has stepped corners. A is more
  legible at 16 pt because the counter, not the frame, carries the tone.
- **B survives every size.** The ring is the only structure that does not need
  the O to be recognizable; the trade is that it stops looking like OpenCode.
- **C's inversion is the boldest thing in the Dock**, but it reads as a black
  app in light mode and a white app in dark mode. Whether that is a feature or a
  bug is the question to settle.
- **E loses all detail below 32 pt.** At 16 pt it is a dark rounded rectangle
  with a blue line, and it is easy to confuse with any other dark utility icon.
- **The rectangular O is a strong mark at icon scale.** It is more legible at
  128 pt than in the 20 × 18 pt menu bar, which is why A/D look better here than
  the menu-bar prototype suggested.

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
3. **Tinted** is a separate decision. A and D have enough solid area to survive a
   monochrome tint; B's two-tone arc and E's chrome do not. If tinted is in scope,
   the candidate needs a monochrome variant, not just a desaturation.

The swap must key off `effectiveAppearance` (or the theme-changed notification),
not `NSApp.appearance`, which only reflects a forced app-level appearance.

## What to look for

1. **Flip the Dock to dark** in System Settings with `Adopt in the Dock` on. Does
   the icon still read at 56 pt, and does the switch feel intentional or like a
   filter?
2. **C in particular:** do you want the icon to invert, or should dark mode keep
   a dark tile? The answer decides whether C is a candidate or a novelty.
3. **At 16 pt**, next to the stock icons in the ladder. A and D are the extremes
   for frame weight; B is the only one that is still fully itself.
4. **A vs D.** They are the two O tiles. A reads as the menu-bar mark enlarged;
   D reads as the brand's pixel grid. Which one belongs at app scale?
5. **Brand distance.** B and E avoid the OpenCode mark entirely. A, C and D use
   it. That is a licensing and identity decision, not only a visual one.

## Captures

`captures/` is generated by `./build.sh --export`:

- `app-icon-gallery.png` — the gallery window.
- `app-icon-sheet.png` — a one-page contact sheet at 2× with 128 pt previews and
  a true-size ladder.
- `icons/A-light.png`, `icons/A-dark.png`, … — 1024 px exports of every
  candidate in both appearances.

![Gallery](captures/app-icon-gallery.png)

## Trademark caveat

A, C and D are derivatives of the trademarked OpenCode mark. The brand page
forbids recolouring the logo and implying endorsement. This is fine for a
personal prototype; before distributing, either get permission, keep the
official mark out of the app icon, or use the sanctioned integration badge in
About/README and let the app icon be a GoScope mark (B and E do this by not
using the O at all).
