# Manual QA — walking skeleton (#28)

Automated coverage lives in `swift test`. This list covers the AppKit shell,
Keychain prompts, and real OpenCode Go responses, which have no automated seam.

## Build and identity

- [ ] `swift test` passes.
- [ ] `./scripts/build-app.sh --no-open` succeeds.
- [ ] `codesign -dvv GoScope.app` reports `Identifier=io.github.maniac23.goscope` and `flags=0x2(adhoc)`.
- [ ] `codesign -d --entitlements - GoScope.app` shows `com.apple.security.app-sandbox` and `com.apple.security.network.client`.
- [ ] `./GoScope.app/Contents/MacOS/GoScope --self-test` passes: `LSUIElement`, file-based Keychain write/read/delete, schema v1.
- [ ] `lsappinfo info -app GoScope` reports `type="UIElement"` (no Dock icon).

## Status item and popover

- [ ] Launch `GoScope.app`; a template gauge appears in the menu bar with no percentage or number.
- [ ] Left-click opens a 360 pt popover under the item; clicking outside or pressing Escape closes it.
- [ ] With no key the popover says **No key**, explains the read-only key, and offers **Add Key**.
- [ ] **Add Key** opens Settings on the Connection tab.
- [ ] Right-click (or Control-click) the status item shows Settings, Refresh Now, and Quit.
- [ ] Command-, opens Settings; Command-R refreshes while the popover is open; Command-Q quits.

Verified in the implementation run: status item, 360 pt popover panel, Settings
window, Settings opened from the popover footer, accessory/UIElement process,
signed sandbox entitlements, the self-test results above, and a real 401 against
OpenCode Go with a deliberately invalid key (field stayed open, plain message
shown, no Keychain item created).

## Key validation

Use a personal OpenCode Go Read only key.

- [ ] 200: the key is accepted, the field closes, Settings shows **Connected** with `Key ending XXXX` and the last-check time, and the popover shows the three windows.
- [ ] 403: the key is stored, the field closes, Settings shows **Can’t read Go usage** with an Open Console link, and the popover shows the same state.
- [ ] 401: nothing is stored, the field stays open, and a plain inline message says the key was not accepted.
- [ ] Wi-Fi off: nothing is stored, the field stays open, and the inline message says GoScope could not reach OpenCode Go.
- [ ] A failed replacement leaves the old key and Connected state intact.
- [ ] Quit and relaunch: the key is still present and only the last four characters are shown.
- [ ] Replacing the key validates the new one before the old key is deleted.

## Key privacy

- [ ] `defaults read io.github.maniac23.goscope` contains last-check time, outcome, and appearance, but no key.
- [ ] `log stream --predicate 'subsystem == "io.github.maniac23.goscope"'` never shows the key or a request body.
- [ ] No copy of the key exists under the app’s Application Support container or in `GoScope.store`.
- [ ] `security find-generic-password -s io.github.maniac23.goscope -a opencode-go-api-key` finds the item (macOS may prompt).

## States and persistence

- [ ] Settings shows **Checking…** while a launch or manual check is in flight.
- [ ] **Offline** keeps the last reading, shows the last-check time, and offers Try Again.
- [ ] **Key rejected** keeps history and offers Replace Key.
- [ ] **Can’t read Go usage** is amber, not red, and links to the OpenCode Console.
- [ ] Sign Out and Delete removes the Keychain item and meter readings, keeps appearance, and makes no further network calls.
- [ ] The status item warning dot follows: red for rejected key or limit, amber for no access, stale, or near limit, grey for offline, absent otherwise.

## Notes

- Screen capture and VoiceOver inspection are environment-dependent; the agent
  run verified the shell through `CGWindowListCopyWindowInfo`, `lsappinfo`, and
  AppleScript menu-bar queries.
- Real 200/403 responses require a personal account and are the remaining
  manual step. The 401 and transport paths, Keychain, shell, and sandbox were
  exercised in the implementation run.
