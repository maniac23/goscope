# GoScope

Read-only OpenCode Go allowance meter for the macOS menu bar. GoScope keeps a
quiet status item, reads the live meter with a Read only key, and never sends
inference requests or changes the OpenCode setup. It requires macOS 26 or later;
the popover shell uses Liquid Glass.

This repository is at the walking-skeleton slice: menu bar shell, read-only key
connection, meter parsing, and Settings. The dashboard, usage history, and
forecast arrive in later slices.

## Development

```sh
swift test                    # deterministic core + SwiftData tests
./scripts/check.sh            # tests, build, signature, entitlements, LSUIElement, macOS 26
./scripts/build-app.sh        # build, ad-hoc sign, and open GoScope.app
./scripts/build-app.sh --no-open
./scripts/qa-ui.sh            # build, relaunch, and drive the AppKit shell
```

`qa-ui.sh` needs Accessibility permission for your terminal or OpenCode in
System Settings > Privacy & Security > Accessibility.

The app is a local Swift package plus a thin AppKit shell. `swift test` never
touches the network, Keychain, or SwiftData on disk:

- `GoScopeCore` — domain types, the meter parser, the API client and HTTP
  boundary, status derivation, and the single observable store.
- `GoScopeData` — SwiftData schema v1 and the meter-history adapter.
- `GoScopeTestSupport` — fixtures and hand-written fakes, linked only by tests.
- `GoScopeApp` — status item, popover panel, Settings window, and the system
  adapters for Keychain, preferences, clock, and URLSession.

Captured API fixtures live in `Fixtures/` and are copied into
`GoScopeTestSupport/Resources` for tests.

## Manual QA

`./scripts/check.sh` covers tests, build, signing, entitlements, and
`LSUIElement`. `./scripts/qa-ui.sh` covers the status item, popover, Settings,
focus, paste, and activation policy. See
[`docs/manual-qa.md`](./docs/manual-qa.md) for the remaining human-only checks:
real OpenCode Go responses, Keychain prompts, and privacy inspection.

## Identity

Bundle identifier `io.github.maniac23.goscope`; Keychain service
`io.github.maniac23.goscope`, account `opencode-go-api-key`; SwiftData
configuration `GoScope`, store `GoScope.store`. The build is sandboxed with the
network-client entitlement and ad-hoc signed, per ADR 0003.

## License

TBD.
