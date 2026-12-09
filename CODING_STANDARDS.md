# Coding standards

These are the judgement calls a reviewer should enforce. Mechanical rules belong
in `scripts/check.sh`, `scripts/qa-ui.sh`, or the compiler. `DESIGN.md` is
normative for visual tokens; this file does not repeat it.

## Layers

- `GoScopeCore` holds the domain, ports, parsing, API boundary, status
  derivation, and the observable store. It does not import AppKit, SwiftUI,
  SwiftData, Keychain, UserDefaults, or URLSession.
- `GoScopeData` owns the SwiftData schema and persistence adapters. It may depend
  on Core; it does not contain UI.
- `GoScopeApp` holds the AppKit/SwiftUI shell and the system adapters for
  Keychain, preferences, clock, and networking.
- `GoScopeTestSupport` holds fixtures and fakes and is linked only by tests.

Dependencies point inward. Core never imports Data or App.

Views render presentation derived by Core or the store. Refresh eligibility,
status copy, retry timing, and clock-dependent labels are not re-derived with
local switches or `Date()` in the view.

## Tests and seams

- The app target carries no test-only code. Test seams are ports and fakes in
  `GoScopeTestSupport`.
- Deterministic tests use `ManualClock` and stub transports; they do not touch
  the network, Keychain, or SwiftData on disk.
- Time-based tests advance `ManualClock` across the request, not only between
  ticks. A schedule measured from a completion timestamp must budget for
  request latency; assert just inside and just outside the boundary.
- Reuse `StoreFactory` and `Builders` from `GoScopeTestSupport`; put shared
  setup there instead of copying it between suites.
- Every bug fix gets a regression test at the lowest layer that can express it.

## AppKit shell

- GoScope is a menu bar accessory by default. The dashboard is the one window
  that switches to `.regular` so it can be focused. Settings opened on its own
  stays on `.accessory`; opening Settings from a regular dashboard keeps the app
  regular. When the last open app window closes, return to `.accessory` with the
  status item still present. The popover never changes the activation policy;
  do not add a Dock icon for it.
- Any custom main menu includes the standard Edit menu (Undo, Redo, Cut, Copy,
  Paste, Select All) so system key equivalents reach the first responder.
- Controls driven by `scripts/qa-ui.sh` keep stable accessibility identifiers.
- Panels and Settings do not steal focus from another app unless the user acted.

## UI

- `DESIGN.md` frontmatter tokens are normative. Views use the tokens in
  `Theme.swift`; do not introduce raw colour, font, spacing, or radius literals
  when a token exists.
- A raw `.frame` size is fine for one-off alignment. When a value is part of a
  reusable component's anatomy or appears in more than one place — a rail,
  column, control, icon, chart, or track — name it in the matching `*Metrics`
  enum in `Theme.swift` and use the token. Do not repeat the same geometry
  literal across sibling rows or views.
- The popover shell uses `panelSurface()`, the one custom Liquid Glass plane.
  Primary actions use `PrimaryActionButton` (`.glassProminent` with the meter
  tint). Keep data surfaces (meter tracks, notices, forecast inset, Settings
  cards) tonal; do not nest custom glass surfaces.
- User-facing copy follows `GLOSSARY.md`.

## Privacy and state

- The API key never enters logs, preferences, files, error messages, or test
  fixtures. Log status codes and state names only.
- Thresholds, cadence, retention, and endpoint URLs have one source of truth in
  Core.
- A failed local-data deletion surfaces a retryable error and does not reset the
  app to the deleted state. Delete the Keychain item only after both histories
  succeed, and cover the failure with a throwing fake.

## Review

- A documented standard overrides a style preference.
- If a rule can be checked mechanically, add the check instead of a paragraph
  here.
