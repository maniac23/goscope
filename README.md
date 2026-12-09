# GoScope

![GoScope — Know your usage. Stay in control.](./assets/social-preview.webp)

Read-only OpenCode Go allowance meter for the macOS menu bar. GoScope keeps a
quiet status item, reads the live meter with a Read only key, and never sends
inference requests or changes the OpenCode setup. It requires macOS 26 or later;
the popover shell uses Liquid Glass.

This repository has the menu bar shell, read-only key connection, meter parsing,
Settings, the rolling five-hour, weekly, and monthly allowance meter, and a
dashboard with Overview, Usage history, Models, and a persistent live band. The
forecast page arrives in a later slice and currently shows an honest
placeholder.

## Development

```sh
swift test                    # deterministic core + SwiftData tests
./scripts/test-core.sh --filter MonthlyForecastTests  # fast loop without the App
./scripts/check.sh            # tests, design/test/UI lints, build, signature, entitlements, LSUIElement, macOS 26, app icon
./scripts/build-app.sh        # build, ad-hoc sign, and open GoScope.app
./scripts/build-app.sh --no-open
./scripts/qa-ui.sh            # build, relaunch, and drive the AppKit shell
./scripts/qa-screenshot.sh --menu-bar  # small capture for visual checks
./scripts/qa-popover.sh --keep-open    # capture just the popover
./scripts/qa-window.sh --keep-open     # capture just the dashboard window
./scripts/qa-window.sh --destination models --size 1200x800 --position 80,80 --keep-open
./scripts/qa-history.sh        # export timestamps, stored rows, and recent export logs
```

`qa-ui.sh` needs Accessibility permission for your terminal or OpenCode in
System Settings > Privacy & Security > Accessibility, an unlocked interactive
desktop, and an approved Keychain item. It exits 2 with a skip message when a
security prompt is in front or the LSUIElement status item is not reachable
through System Events; use [`docs/manual-qa.md`](./docs/manual-qa.md) then. Set
`GOSCOPE_QA_SCREENSHOT=path` to capture the dashboard after a passing run.

The app is a local Swift package plus a thin AppKit shell. `swift test` never
touches the network, Keychain, or SwiftData on disk:

- `GoScopeCore` — domain types, the meter parser, the API client and HTTP
  boundary, status derivation, and the single observable store.
- `GoScopeData` — SwiftData schema v1 and the meter-history adapter.
- `GoScopeTestSupport` — fixtures and hand-written fakes, linked only by tests.
- `GoScopeApp` — status item, popover panel, dashboard window, Settings window,
  and the system adapters for Keychain, preferences, clock, and URLSession.

Captured API fixtures live in `Fixtures/` and are copied into
`GoScopeTestSupport/Resources` for tests.

## Manual QA

`./scripts/check.sh` covers tests, build, signing, entitlements, and
`LSUIElement`. `./scripts/qa-ui.sh` covers the status item, popover, Settings,
dashboard sidebar and activation round trip, focus, paste, and activation
policy. See
[`docs/manual-qa.md`](./docs/manual-qa.md) for the remaining human-only checks:
real OpenCode Go responses, Keychain prompts, and privacy inspection.

The live API cannot produce a 403, a near-limit or at-limit reading, or a
rate-limited window on demand. Stage those with
[`scripts/qa-mock-addon.py`](./scripts/qa-mock-addon.py): run it under
mitmdump, trust the mitmproxy CA for the session, and point the active network
service at 127.0.0.1:8080. `docs/manual-qa.md` has the state file shape and the
clean-up steps.

## Identity

Bundle identifier `io.github.maniac23.goscope`; Keychain service
`io.github.maniac23.goscope`, account `opencode-go-api-key`; SwiftData
configuration `GoScope`, store `GoScope.store`. The build is sandboxed with the
network-client entitlement and ad-hoc signed, per ADR 0003. Author:
Mikhail Tukai.

## License

TBD.
