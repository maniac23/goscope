# Manual QA — walking skeleton (#28)

Automated coverage lives in `swift test`, `./scripts/check.sh`, and
`./scripts/qa-ui.sh`. The scripts cover tests, build, signing, entitlements,
`LSUIElement`, the macOS 26 floor, the status item, popover, Settings, focus,
paste, and activation policy. This list records the manual run and the remaining
human-only checks: real OpenCode Go responses, Keychain prompts, privacy
inspection, and the Liquid Glass appearance checks.

## Build and identity

- [x] `swift test` passes.
- [x] `./scripts/check.sh` passes.
- [x] `./scripts/qa-ui.sh` passes with Accessibility permission.
- [x] `./scripts/build-app.sh --no-open` succeeds.
- [x] `codesign -dvv GoScope.app` reports `Identifier=io.github.maniac23.goscope` and `flags=0x2(adhoc)`.
- [x] `codesign -d --entitlements - GoScope.app` shows `com.apple.security.app-sandbox` and `com.apple.security.network.client`.
- [x] `lsappinfo info -app GoScope` reports `type="UIElement"` with GoScope running (no Dock icon).

## Liquid Glass

The popover shell is the single Liquid Glass plane. These checks need a human
eye on a macOS 26 display.

- [x] The popover shell samples the desktop and stays legible in light and dark appearance.
- [x] Meter tracks, notices, and the forecast inset stay tonal; no nested glass.
- [x] Reduce Transparency leaves the popover readable and the hairline border visible.
- [x] Increase Contrast strengthens text and borders without washing out the meter.
- [ ] Primary actions (Add Key, Open Settings, Try Again, Settings Add Key) read as prominent glass with the meter-blue tint and stay legible in light and dark.
- [x] Settings keeps standard macOS 26 controls and tonal inset cards.
- [x] The status item stays a template symbol and does not pick up a glass treatment.

## Status item and popover

- [x] Launch `GoScope.app`; a template gauge appears in the menu bar with no percentage or number.
- [x] Left-click opens a 360 pt popover under the item; clicking outside or pressing Escape closes it.
- [x] With no key the popover says **No key**, explains the read-only key, and offers **Add Key**.
- [x] **Add Key** opens Settings on the Connection tab.
- [x] Right-click (or Control-click) the status item shows Settings, Refresh Now, and Quit.
- [x] Command-, opens Settings; Command-R refreshes while the popover is open; Command-Q quits.

Verified in the implementation run: status item, 360 pt popover panel, Settings
window, Settings opened from the popover footer, accessory/UIElement process,
signed sandbox entitlements, and a real 401 against OpenCode Go with a
deliberately invalid key (field stayed open, plain message shown, no Keychain
item created).

## Key validation

Use a personal OpenCode Go Read only key.

- [x] 200: the key is accepted, the field closes, Settings shows **Connected** with `Key ending XXXX` and the last-check time, and the popover shows the three windows.
- [x] 403: the key is stored, the field closes, Settings shows **Can’t read Go usage** with an Open Console link, and the popover shows the same state.
- [x] 401: nothing is stored, the field stays open, and a plain inline message says the key was not accepted.
- [x] Wi-Fi off: nothing is stored, the field stays open, and the inline message says GoScope could not reach OpenCode Go.
- [x] A failed replacement leaves the old key and Connected state intact.
- [x] Quit and relaunch: the key is still present and only the last four characters are shown.
- [x] Replacing the key validates the new one before the old key is deleted.

## Key privacy

- [x] `defaults read io.github.maniac23.goscope` contains last-check time, outcome, and appearance, but no key.
- [x] `log stream --predicate 'subsystem == "io.github.maniac23.goscope"'` never shows the key or a request body.
- [x] No copy of the key exists under the app’s Application Support container or in `GoScope.store`.
- [x] `security find-generic-password -s io.github.maniac23.goscope -a opencode-go-api-key` finds the item (macOS may prompt).

## States and persistence

- [x] Settings shows **Checking…** while a launch or manual check is in flight.
- [x] **Offline** keeps the last reading, shows the last-check time, and offers Try Again.
- [x] **Key rejected** keeps history and offers Replace Key.
- [x] **Can’t read Go usage** is amber, not red, and links to the OpenCode Console.
- [x] Sign Out and Delete removes the Keychain item and meter readings, keeps appearance, and makes no further network calls.
- [x] The status item warning dot follows: red for rejected key or limit, amber for no access, stale, or near limit, grey for offline, absent otherwise.

## Notes

- The AppKit shell is driven by `./scripts/qa-ui.sh` through System Events;
  screen capture and VoiceOver inspection remain environment-dependent.
- Screen Recording is granted for OpenCode. Captured the popover in light and
  dark appearance, Reduce Transparency, and Increase Contrast, plus the Settings
  window and template status item. The prominent primary-action states (no key,
  rejected, offline) still need a visual check; the connected state does not
  show one.
- Real 200/403 responses were verified with a personal key. `qa-ui.sh` never
  submits a key: it pastes a sentinel, checks Add enables, and cancels.
