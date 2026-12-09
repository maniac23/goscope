# Manual QA — walking skeleton (#28), three-window popover (#29), durable history (#30), freshness and refresh (#31), automatic cadence (#32), connection and limit states (#33), dashboard history (#35), Models A · Ledger (#36), Usage history A · Ledger (#43), Overview A · Meterboard (#44), popover C · Console (#46), launch at login (#40), app icon (#48)

Automated coverage lives in `swift test`, `./scripts/check.sh` (including the
design-token, test-seam, and UI-token lints), and `./scripts/qa-ui.sh` (on an
unlocked interactive desktop).
The scripts cover tests, build, signing, entitlements, `LSUIElement`, the macOS
26 floor, the status item, popover, Settings, dashboard sidebar, focus, paste,
and the dashboard activation round trip. This list
records the #28 run, the #29 follow-up, the #30 durable-history check, the #31
freshness checks, the #32 cadence checks, the #33 connection and limit checks,
the #34 dashboard checks, and the #35 history checks, plus the remaining
human-only checks: real sleep/wake, real OpenCode Go responses, Keychain
prompts, login-item registration and approval, privacy inspection, and the
Liquid Glass appearance checks.

Accessibility-tree inspection is not a VoiceOver pass. Leave VoiceOver boxes
unchecked unless VoiceOver was actually enabled and driven. Launch manual runs
with `open -n GoScope.app` or `./scripts/qa-ui.sh`; a directly spawned
`GoScope.app/Contents/MacOS/GoScope` can come up without a CGS connection or a
menu bar in an automation session.

## Staging limits and errors

The live API returns whatever the account is doing, so a 403, a near-limit or
at-limit reading, a rate-limited window, and the offline and stale states have
to be staged. Serve them locally with `scripts/qa-mock-addon.py`:

1. `mkdir -p /tmp/goscope-qa` and write `state.json` there (shape in the addon
   header; `code`, `body`, `delay`, `mode`).
2. Start the proxy:
   `GOSCOPE_QA_MOCK_STATE=/tmp/goscope-qa/state.json mitmdump -q --listen-port 8080 -s scripts/qa-mock-addon.py`.
3. Trust `~/.mitmproxy/mitmproxy-ca-cert.pem`, then
   `networksetup -setwebproxy "Wi-Fi" 127.0.0.1 8080` and
   `networksetup -setsecurewebproxy "Wi-Fi" 127.0.0.1 8080`.
4. With the popover open, change `state.json` and reread with ⌘R;
   `requests.log` beside the state file records every `REQ` and `SENT`, which is
   how in-flight windows and request counts are checked.
5. Undo: `networksetup -setwebproxystate "Wi-Fi" off` and the same for
   `-setsecurewebproxystate`, `security delete-certificate -c mitmproxy -t`,
   `brew uninstall --cask mitmproxy`, then delete `/tmp/goscope-qa`.

Two traps: `log show --info` evicts within minutes, so count cadence ticks with
a live `log stream`; and URLSession retries a reset connection, so stop the
proxy to force the offline state rather than setting `mode: "transport"`. A 401
pauses refreshes, so save a key again to recover and continue.

## Build and identity

- [x] `swift test` passes.
- [x] `./scripts/check.sh` passes.
- [x] `./scripts/qa-ui.sh` passes with Accessibility permission on an unlocked desktop. It retries a transient status-item discovery failure once; persistent failure exits 2 as a **SKIP (environment)**, not a product failure.
- [x] `./scripts/build-app.sh --no-open` succeeds.
- [x] `codesign -dvv GoScope.app` reports `Identifier=io.github.maniac23.goscope` and `flags=0x2(adhoc)`.
- [x] `codesign -d --entitlements - GoScope.app` shows `com.apple.security.app-sandbox` and `com.apple.security.network.client`.
- [x] `lsappinfo info -app GoScope` reports `type="UIElement"` with GoScope running (no Dock icon).

## App icon

- [x] `GoScope.app/Contents/Resources/Assets.car` exists, `CFBundleIconName` is `AppIcon`, and codesign verification still passes.
- [x] Finder, the standard About panel, and the Settings About pane show the Two Windows mark.
- [x] Switching the system appearance updates the icon in Finder and About without a relaunch: the light fill is `#FBFBFD → #E6E6EC`, the dark fill is `#2D2D30 → #121214`, and the cells and labels switch with it.
- [x] 64 pt and above show crisp `5H` and `7D` labels; the labels are outlines, not live text.
- [ ] 16 pt and 32 pt have no label smudge: **not met**. Icon Composer has no size-specific layer suppression on macOS, so the labels render as faint gray specks beside the rows. Accepted in #48 as a macOS limitation; the cell counts still carry the mark.
- [x] No OpenCode mark appears in the app icon.
- Notifications use the bundle icon. GoScope posts no notifications today, so there is no in-app surface to stage; Finder and About already prove the bundle resolves `AppIcon`.

Finder caches an app icon after an in-place rebuild. If an old icon lingers, relaunch Finder or move the bundle out of and back into its folder; this is a Finder cache, not a missing asset.

## Liquid Glass

The popover shell is the single Liquid Glass plane. These checks need a human
eye on a macOS 26 display.

- [x] The popover shell samples the desktop and stays legible in light and dark appearance.
- [x] Meter tracks, notices, and the forecast inset stay tonal; no nested glass.
- [x] Reduce Transparency leaves the popover readable and its glass edge visible without a drawn border, with the soft shadow still behind the shell.
- [x] Increase Contrast strengthens text and borders without washing out the meter.
- [x] Primary actions (Add Key, Open Settings, Try Again, Settings Add Key) read as prominent glass with the meter-blue tint and stay legible in light and dark.
- [x] Settings uses the sidebar and grouped system Form layout with tonal section surfaces and standard macOS 26 controls; its content cards are not custom glass.
- [x] The status item keeps its appearance-managed mark and does not pick up a glass treatment.

## Settings window

- [x] Settings opens with a resizable 220–260 pt sidebar (220 pt default; Connection, General, Data, About), grouped pane content, and toolbar back/forward controls.
- [x] The window is resizable, stops at the 620 pt width and 460 pt content minimum (about 512 pt including the toolbar), and restores its size after relaunch.
- [x] Each pane scrolls when the window is short; the Connection key field focuses when key entry opens.
- [x] Back/forward move between visited panes and disable at the ends of the history.
- [x] General lists Allowance (about every 5 minutes), Usage history (about every 30 minutes), and Models (about once a day) as read-only facts, with the “Targets, not guarantees” note.
- [x] **Refresh Now** on General checks the meter and history; it is disabled while either check is in flight.
- [x] System/Light/Dark apply immediately to the popover, dashboard, and Settings and survive relaunch; the status item keeps the system appearance in all three settings.
- [x] Data shows Keep 30 days, This Mac only, and usage export freshness. The paused/Retry rendering is exercised by Core tests; no rate-limit state was reproduced manually.
- [x] About shows the version, privacy and read-only notes, and the documentation link.
- [x] Every Settings action control has an accessible name (Refresh Now, the appearance radio group, the documentation link, Sign Out, and Delete); the sidebar takes keyboard focus and the arrow keys switch panes.

Verified in this run: General’s three refreshing targets and note, the appearance
radio group (System/Light/Dark), Dark applied to Settings, the dashboard, and the
popover, Dark survived a quit and relaunch, and the status item stayed on the
light system menu bar while the app was dark. Data and About were checked in
Dark. The appearance was returned to System afterwards.

## Launch at login (#40)

Core tests cover the install-path guard, status mapping, toggle state, failure
notes, and the store seam in `Tests/GoScopeCoreTests/LoginItemTests.swift`. Real
registration, approval, login-launch behaviour, and moving the app are
human-only.

- [ ] On a fresh install, General shows a Startup section with **Launch at login**
  off and the detail “Open GoScope when you log in.”
- [ ] With GoScope running from `/Applications`, turning the toggle on adds the
  main app login item; System Settings › General › Login Items lists GoScope.
  Turning it off removes it.
- [ ] With GoScope running from a build folder, the toggle is disabled and says
  “Move GoScope to your Applications folder to turn this on.”
- [ ] A registration that needs approval keeps the toggle on, shows “Allow
  GoScope in System Settings to finish turning this on.”, and **Open System
  Settings** lands on Login Items. Approving there and returning to GoScope
  replaces the note with “GoScope opens when you log in.”
- [ ] A failed register or unregister shows “GoScope couldn’t change this
  setting. Check Login Items in System Settings.” inline with **Open System
  Settings**. The error clears after the OS state matches the toggle.
- [ ] Registration survives rebuilding in place and quitting and relaunching.
  Moving the app out of Applications disables the toggle and shows the move
  note; moving it back restores the toggle with the OS’s real state.
- [ ] After logging out and back in, GoScope starts at login, the status item
  appears, and the launch catch-up makes at most one meter request. A manual
  refresh during that catch-up joins the in-flight request.
- [ ] VoiceOver reads the toggle’s name, on/off state, and the note; the toggle
  and **Open System Settings** are reachable by keyboard.

## Delete local data (#41)

Core tests cover deletion and preference retention, including the keyless action
copy, in-flight refresh cancellation, relaunch, no network requests after
deletion, and retryable storage failures. `qa-ui.sh` covers the alert copy and
default Cancel button; an actual VoiceOver pass remains human-only.

- [x] With a stored key, Data shows **Sign Out and Delete…** and the footer says
  it removes the key and all history.
- [x] Clicking it opens one confirmation titled **Sign out and delete all local
  data?** with the key/history/account/preferences message and a destructive
  **Sign Out and Delete** button.
- [x] **Cancel** is the default button: Return dismissed the alert and kept the
  Keychain item. The alert exposes the title, full message, and both button names
  in the accessibility tree; an actual VoiceOver pass remains human-only.
- [ ] With a disposable key, confirm deletion: the popover and dashboard return
  to the not-connected empty state, the cadence timer stops (no request after the
  next interval), and the appearance, launch-at-login state, window frame, and
  selected dashboard destination survive. Not run in this pass
  to preserve the stored personal key; the Core behaviour is covered by
  `Tests/GoScopeCoreTests/DeletionTests.swift`.

## Status item and popover

- [x] Launch `GoScope.app`; the O mark appears in the menu bar with the faint counter and no percentage or number.
- [ ] While running, switch System Settings → Appearance between Light and Dark: the O's ink and faint counter follow immediately, and the counter tone stays correct in both. The Settings appearance preference leaves the mark on the system appearance by design.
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
- [x] Quit and relaunch with a connected key: the popover shows the last reading and its observation time immediately, before the refresh completes. With the network off, the same reading remains under the offline notice.
- [x] **Key rejected** keeps history and offers Replace Key.
- [x] **Can’t read Go usage** is amber, not red, and links to the OpenCode Console.
- [x] Sign Out and Delete removes the Keychain item and meter readings, keeps appearance, and makes no further network calls.
- [x] The status item's counter shade follows: red for rejected key or limit, amber for no access, stale, or near limit, grey for offline, absent (ink with the faint counter) otherwise.

## Three-window popover (#29)

Run `./scripts/qa-ui.sh` on an unlocked desktop first; it now asserts the status
item title is empty and its accessibility label contains no digits. Then check
the display states by eye.

- [x] The popover shows 5-hour, weekly, and monthly at equal weight, each with an integer percentage, twenty 5-percent cells, and a partial final cell.
- [x] Rolling and monthly resets read in local time; the weekly row calls out its Monday 00:00 UTC anchor.
- [x] The panel sizes to content at 360 pt with no clipping in light or dark appearance.
- [x] Opening the popover with a key requests a read; the rows replace any checking or placeholder state.
- [x] **No key** explains the read-only key and **Add Key** opens Settings on Connection.
- [x] **Checking…** shows its text and offers **Open Settings**.
- [x] Connected with no reading shows **No readings yet** and a **Refresh** action.
- [x] An error with a last reading keeps the notice above the meter rows and the forecast inset.
- [x] Newly filled cells rise for 180 ms with a 9 ms stagger after a refresh; Reduce Motion shows them immediately.
- [x] Escape and click-outside close the popover; the status item toggles it.
- [x] The panel sits under the status item, stays inside the screen, and focus returns sensibly after closing.
- [x] The menu bar shows only the O mark; no percentage or number is visible.

## Freshness and refresh (#31)

Thresholds and copy are covered by deterministic tests in `FreshnessTests` and
`StoreTests`; these checks confirm the live app and VoiceOver.

- [x] For a reading from today the header reads **Updated just now**, **Updated N min ago**, or **Updated N hr ago**; for an older reading it reads the date, for example **Updated Dec 5, 23:59**.
- [x] A reading just under fifteen minutes old keeps the green dot; once it reaches fifteen minutes the header reads **Stale · Updated …** with the amber dot, and the status item's counter turns amber.
- [x] With the meter offline and the last reading under fifteen minutes old, the header reads **Offline · Updated …** in grey; after fifteen minutes **Stale · …** takes over while the offline notice keeps the explanation and the last reading’s date.
- [x] Refresh Now from the button, the status menu, or Command-R shows the spinner and **Refreshing…**, keeps the rows visible, and a second trigger while in flight starts no second request (one `refresh started` log line).
- [x] A failed manual check on a 5xx or a dropped connection keeps all three rows and shows **Couldn’t refresh** with the last reading’s date; **Try Again** retries and clears the notice on success.
- [x] VoiceOver reads the header as one element that includes the state word and the freshness, so no state depends on colour alone.

## Automatic cadence and sleep/wake catch-up (#32)

Cadence, launch catch-up, pause/resume, and single-flight decisions are covered
by deterministic tests in `RefreshCadenceTests` and `StoreTests`. These checks
confirm the live app and the real sleep/wake notifications. The meter is the only
scheduled source today; the export and models targets from the parent spec join
this catch-up as those sources land.

- [x] With a connected key and the popover closed, the reading observation time advances about every five minutes; `log stream --predicate 'subsystem == "io.github.maniac23.goscope"'` shows one `refresh started` per cadence tick, not a burst.
- [x] A manual Refresh Now just before a cadence tick causes no second request when the tick fires.
- [x] Put the Mac to sleep for more than five minutes, then wake it: no request is sent while asleep and exactly one `refresh started` appears on wake, with a new reading time.
- [x] Wake the Mac after less than five minutes, for example four and a half: no catch-up request appears even though that is inside the timer's tolerance.
- [x] Quit and relaunch with a reading less than five minutes old, for example four and a half: the last reading appears and no `refresh started` is logged. Relaunch with a reading older than five minutes: exactly one refresh runs.
- [x] `defaults read io.github.maniac23.goscope goscope.lastSuccessAt` returns a timestamp; the same domain contains no key or usage values.
- [x] Reject the key (401): automatic ticks stop and history stays. Save a valid key: cadence ticks resume.
- [x] Replace the key while the popover is open during an in-flight automatic check: only one `refresh started` appears.

## Connection and limit states (#33)

Precedence, boundaries, rate-limited windows, tones, words, and accessibility
labels are covered by deterministic tests in `StatusDerivationTests`,
`MeterPresentationTests`, and `StoreTests`. These checks confirm the live app,
VoiceOver, and both appearances.

- [x] A rejected key shows a red **Key rejected** notice with `Key ending XXXX`, an **Open Settings** button, and an **Open Console** link; the popover keeps all three rows and the last observation time.
- [x] A key with no usage access shows an amber **No usage access** notice with `Key ending XXXX`, an **Open Settings** button, and an **Open Console** link.
- [x] From the rejected or no-access notice, **Open Settings** lands on Connection with Replace Key ready, and **Open Console** opens the OpenCode Console in the browser.
- [x] Replacing a rejected key with a valid Read only key closes the key field, returns the popover to the three rows, and removes the status item's warning tone without a relaunch.
- [x] With the monthly window at 84%, the row and status item stay normal; at 85% and 99% the monthly row is amber with the words **Near limit** and the header reads **Near limit · Updated …**; at 100% the row is red with **At limit**, the header reads **At limit · Updated …**, and the item's counter turns red.
- [x] A rate-limited 5-hour or weekly window shows a red **At limit** notice naming that window, even when its percentage is below 100, and the monthly forecast is absent.
- [x] An at-limit reading older than fifteen minutes qualifies the claim with **As of HH:mm** (or the date) in the notice, while the header still says **At limit · Updated …**.
- [x] With more than one window at its limit, the notice names each blocking window (for example **5-hour and monthly**); with all three, it says **All three windows**.
- [x] The status item shows no percentage in any state, and its counter tone follows 401, limit, 403, stale, offline, near limit, none in that order.
- [x] VoiceOver on the status item reads **GoScope** plus the state word, including **key rejected**, **at limit**, **near limit**, **stale**, **offline**, **no usage access**, and **up to date**, then **Opens GoScope**; the tooltip uses the same sentence, and a state change is announced without relying on the counter colour. Launching silently seeds the label without announcing **not connected**.
- [x] VoiceOver on each notice reads the title, key ending, and detail as one element; the Settings and Console controls remain separately reachable.
- [x] Light and Dark appearance: the red rejected/at-limit notice, the amber no-access/near-limit notice, the alert ink, and the meter tones stay legible, and Increase Contrast does not wash them out.

## Dashboard shell, Overview, and live meter band (#34)

The Overview summary, forecast display, destination placeholders, band
labels, band detail formatting, stale/date formatting, rate-limited fills, and
accessibility labels are covered by deterministic tests in
`DashboardPresentationTests`. These checks confirm the live window, focus, and
activation round trip. Run them on a machine where the app can keep focus.

- [x] **Dashboard** in the popover footer opens one resizable dashboard window.
  `qa-ui.sh` covers the footer path and the four sidebar identifiers. Resizing
  from 1041×620 to 900×612 and back succeeded.
- [x] Clicking outside the dashboard does not dismiss it. Closing the window
  does dismiss it; the status item remains and the app returns to accessory mode.
- [x] While the dashboard is open, `lsappinfo info -app GoScope` reports a
  regular app rather than `type="UIElement"`. Closing the last app window
  returns the process to `type="UIElement"` and the status item stays in the
  menu bar. Covered by `./scripts/qa-ui.sh`; the Dock tile itself remains a
  visual check.
- [x] Move and resize the dashboard, quit, relaunch, and reopen it: the frame
  comes back. Settings still restores its own frame separately.
- [x] If the dashboard was last on an external display, disconnect that display
  before relaunching: the window opens fully visible on the remaining screen.
- [x] The band shows all three windows at equal weight with compact 5% cells and
  a freshness line. Hovering a window reveals its reset detail and freshness;
  moving away restores the status line.
- [x] Clicking a window pins its detail. Clicking it again unpins. Clicking a
  different window moves the pin, and hovering another window does not clear
  it. Arrow keys move between the three windows, Home/End behaviour is not
  required, and the focused window draws a visible ring while Tab reaches each
  item.
- [x] Escape clears a pinned or hovered band detail without closing the window,
  including after focus moves to the sidebar or Overview content. A second
  Escape does not close the dashboard.
- [x] Open About from the dashboard, then close the dashboard: GoScope stays
  regular while About remains. Close About: the app returns to accessory mode
  and the status item stays in the menu bar.
- [x] Overview shows the three windows at full size, the monthly forecast, and
  the Usage history, Models, and Forecasts entry rows. Each
  row lands on its destination, and unbuilt destinations show honest
  placeholders rather than empty charts.
- [x] A rejected key or a key without usage access still shows the remaining
  windows and the connection notice; with no reading, Overview explains that
  live allowance is paused while history and models remain available.
- [x] Command-R refreshes from the dashboard and Command-comma opens Settings
  without closing the dashboard. Opening Settings from the dashboard leaves the
  dashboard intact.
- [x] Normal motion: band fills calibrate with a scale rise and a single
  transform/opacity sweep after a refresh. Reduce Motion makes fills immediate
  and removes the sweep. Neither animates layout height.
- [x] Light and Dark appearance keep the band, full-size meters, notices, and
  entry rows legible.
- [x] Increase Contrast and Reduce Transparency keep the band, full-size meters,
  notices, and entry rows legible.
- [x] VoiceOver reads each band item as one element with window name,
  percentage, reset, and freshness; the readout reads the active detail or the
  status line. The sidebar destinations are reachable and named.

## History checks (#35)

- [x] `swift test` covers CSV parsing, range replacement without mutation on
  failure, local-day midpoint grouping, totals with gaps excluded, missing-day
  and partial-today states, 429 pausing, 401/403 stored-history retention, and
  the SwiftData usage adapter.
- [x] A window capture showed the History page in the empty, successful but
  record-free state: 7/30-day picker, totals, hollow gap marks, table
  disclosure, local/UTC note, and the separate band history freshness.
- [x] `./scripts/qa-ui.sh` passed on an unlocked interactive desktop. It
  covered the status item, 360 pt popover, Settings, key-field focus, paste
  enabling Add, Cancel, dashboard window, regular activation round trip, sidebar
  destinations, and sidebar collapse/restore. One earlier run hit a transient
  status-item accessibility lookup failure; the immediate rerun passed, so no
  product change followed.
- [x] A live 30-day export imported 66 rows and 29,248 requests into
  `GoScope.store`. The export response uses CRLF line endings, which Swift
  presents as one `Character`; the parser previously split only on lone CR or
  LF, so every live export parsed as header-only and stored 0 records. It now
  splits on `Character.isNewline`, with the `CRLF exports parse every row`
  regression test.
- [ ] Still human-only after the parser fix: a visual pass over a populated
  History page, selected-day click, both ranges, table rows, 429 retry
  countdown, 401/403 Check Again, and VoiceOver labels.

## Usage history, A · Ledger (#43)

Automated checks: `swift test -q` covers `HistoryPresentation` (ranges, gaps,
partial today, model shares); `./scripts/check.sh` covers the UI-token lint,
build, signing, entitlements, and the macOS 26 floor. An agent visual pass on
7 Dec 2026 covered a populated 30-day page in dark and light, a 7-day page in
both appearances, hover and bar selection (Sun, 6 Dec), the conditional gap
legend, and the 980 × 700 minimum window. These remaining checks are
human-only:

- [ ] Open Usage history with a populated 30-day export. The four cards read
  Requests, Tokens, List price, and Days with records, with their captions
  "in this range", "all token types", "estimated at list", and "of 30 days".
  Switch to 7 days through the green range pill: every value and the "of 7
  days" caption recompute; the range pill and the native Requests/Tokens
  selector both remain keyboard-operable.
- [ ] At the minimum dashboard window size (980 × 700), the activity card and
  the metric cards fill the content width without horizontal scrolling or
  clipping. Compare against Overview, which also fills the content width.
- [ ] Hover every bar in both ranges. The native material tooltip appears with
  the local day and value, stays inside the chart edges, follows the pointer
  from bar to bar, and never blocks the click. Hover a gap day: the tooltip
  says "No records" or "Before export window" instead of zero.
- [ ] Click a bar. It takes the violet fill and the 1 pt ink halo with a 3 pt
  gap; the peak bar stays green when it is not selected. The selected-day card
  updates to that date. Today is selected on first open. VoiceOver announces
  each bar as selected and the chart summary names the metric, recorded days,
  and peak.
- [ ] Create a range with gaps. The gap legend appears with a hollow dot for
  "No records" and a dashed capsule for "Before export window", matching the
  marks in the chart; the gap sentence stays. A gap-free range hides the legend
  entirely.
- [ ] In both light and dark appearance, at 7 and 30 days: capsule bars use the
  Requests blue or Tokens teal, the peak is green, the selection is violet, the
  axis has only one baseline rule, and the date ticks stay sparse (every day
  for 7; first, middle, last, with the last reading "Today", for 30).
- [ ] Increase Contrast and Reduce Motion: the violet selection plus ink halo
  and the `.isSelected` trait still distinguish the selected bar; no layout,
  height, or chart animation runs.
- [ ] Partial today still reads "Today so far", the selected-day card still
  shows requests, input, output, cache, list price, and the top three models by
  tokens with name, optional "Free", share, and token count, and Other appears
  only when it has a share.
- [ ] Empty history, waiting-for-export, paused, and notice states still read
  honestly: no missing record is rendered as zero, the empty card keeps the
  range pill, and the local-day note, table, and "What am I looking at?"
  disclosures remain available.

An exit 2 from `./scripts/qa-ui.sh` or `./scripts/qa-window.sh --keep-open` is
an environment SKIP (locked session, missing Screen Recording), not an app
failure. Record the SKIP here and continue with the remaining items.

## Overview, A · Meterboard (#44)

Automated checks: `swift test -q` covers the existing presentation contracts;
`./scripts/check.sh` covers the UI-token lint, build, signing, entitlements, and
the macOS 26 floor. An agent visual pass on 7 Dec 2026 opened a populated
Overview in dark and light at the default window and in dark and light at the
980 × 700 minimum window. These remaining checks are human-only:

- [ ] Open Overview. The compact meter band and its separator are absent; the
  "Overview" heading and the existing subtitle remain. Open Usage history,
  Models, and Forecasts: the band, its separator, its hover/pin/arrow behavior,
  and its freshness line are unchanged on all three.
- [ ] Live status appears once, at the trailing edge of the Overview header, with
  the status word, dot, and freshness from the same derivation as the band. The
  separate Overview history-freshness line is gone. VoiceOver reads the header
  status as one element.
- [ ] "Live allowance" heads the three cards. The 5-hour, weekly, and monthly
  cards are equal width, share one 20-cell track baseline, and stay aligned in
  light and dark even when the longest reset text wraps to two lines. Each card
  shows its label, integer percent with a 13 pt `%`, a full 20-cell track, and
  reset text. VoiceOver reads each card as one combined label and skips the
  track.
- [ ] Stage the monthly window at 84 %, 85–99 %, and 100 %. The card and track
  stay Meter Blue at 84 %, turn amber with "Near limit" at 85–99 %, and red with
  "At limit" at 100 %. Rolling and weekly at-limit states stay red notices with
  their existing words; other cards do not change tone.
- [ ] In light and dark appearance, inspect the card wash: a single-hue Meter
  Blue glow from the top-leading corner (subtle in light, stronger in dark), a
  matching hairline border fading into the separator, and a top-to-bottom sheen
  on filled cells. No second hue, glow, illustration, or shadow appears.
- [ ] Increase Contrast: the 44 pt readout, labels, reset text, hairline border,
  and filled cells remain legible, and the wash does not turn into a flat block.
  Reduce Transparency: the cards, forecast inset, and ledger stay readable on
  their tonal fills; no glass or translucency carries state.
- [ ] The page fills the available detail width at default size. At 980 × 700 the
  lower section stacks the forecast above the full-width ledger, both use the
  full width, the page scrolls to the last destination entry, and nothing clips
  horizontally. Above the split width the ledger returns to 300 pt beside the
  forecast.
- [ ] A rejected key or a key without usage access keeps the connection notice
  above the cards and still shows the calculated cards. With no key, checking, no
  readings, or an unavailable meter, Overview shows its existing full-width
  panel with the existing copy and recovery actions, no empty card row, and live
  status still in the header.
- [ ] The forecast shows its range and confidence, or its warm-up, stale, or
  waiting copy, and is suppressed at the monthly limit. When it is absent the
  ledger uses the full width rather than leaving an empty column. All three
  destination entries keep their summaries and navigation.

## Popover, C · Console (#46)

The popover keeps one 360 pt glass plane and its existing meter and status
semantics; this pass checks the card layout, footer icons, and every state.
Stage the states with `scripts/qa-mock-addon.py`; capture the live popover with
`./scripts/qa-popover.sh --keep-open`.

- [ ] The popover glass stays 360 pt wide with content-driven height, one glass
  plane, no drawn border, a soft shadow behind the shell, and no scrolling or
  nested glass. The window is 14 pt larger at the sides and bottom for the shadow and does
  not capture clicks there.
- [ ] The three meter cards are full width and equal weight: window label and a
  30 pt tabular percent with a smaller `%` on the left, one 20-cell track 8 pt
  tall on the right, and the reset text beneath. The labels are exactly
  **5-hour**, **Weekly**, and **Monthly**, and every reset string is unchanged.
- [ ] Filled cells keep partial final cells and the 5% scale. The card surface
  is `Palette.inset` with the single-hue Meter Blue wash and a matching hairline
  border at panel radius; there is no shadow, custom glass, or nested surface.
- [ ] The footer keeps its hairline, the **Dashboard** link gains a leading
  `rectangle.grid.2x2` icon, and **Settings** is an icon-only gear immediately
  beside the **Quit** power button, both on 28 pt targets. Hover shows tooltips,
  VoiceOver reads both labels, and Command-comma still opens Settings.
- [ ] **Live** shows three cards and the forecast strip. Notices sit above the
  cards; **No key** and **Checking…** replace the card stack with the existing
  message and action, and **No readings**, **Unavailable**, **Stale**, and a
  failed refresh keep their existing copy and recovery actions.
- [ ] **Key rejected** shows the red notice above the last reading with **Open
  Settings** and **Open Console**; **No access** shows the amber notice with the
  same actions. Both fit the shortest supported display without clipping.
- [ ] **Offline** shows the grey notice above the last reading with **Try Again**.
- [ ] **Near limit** shows the monthly card at 92% with an amber number, track,
  and **Near limit** word, the amber header and menu bar counter, and the forecast
  strip. Rolling and weekly cards keep Meter Blue.
- [ ] **At limit** shows the monthly card at 100% in red with **At limit**, the red
  notice above the cards naming the blocked window, the red header and menu bar
  counter, and no forecast. The card and notice fit the shortest supported display.
- [ ] Light and Dark appearance both hold the card wash, notice tones, and footer
  links. Reduce Transparency keeps the cards readable on their tonal fill;
  Increase Contrast keeps the numbers, words, and borders distinct.
- [ ] Keyboard focus reaches Refresh, the notice actions, Dashboard, Settings, and
  Quit in order with a visible focus ring. VoiceOver reads each card as one
  element containing the window, percentage, attention word, and reset, with the
  track hidden; the monthly card's label also includes its forecast, and the
  forecast strip below repeats it as its own element.
- [ ] `./scripts/qa-popover.sh --keep-open` captures the full rounded bottom edge
  and hairline with no clipping.

## Models, A · Ledger (#36)

Automated checks: `swift test -q` covers catalog parsing, the public catalog
request, daily cadence, fallback when the catalog fails, aggregation, ranking,
share, free detection, filters, grouping, selection fallback, the fourteen-day
trend, and missing-catalog copy. `./scripts/check.sh` covers the UI-token lint,
build, signing, entitlements, and the macOS 26 floor. These remaining checks are
human-only:

- [ ] Open Models with a populated 30-day export. The compact meter band and its
  separator are unchanged above the page. The ledger ranks models by tokens
  descending, with requests breaking ties, and the rank column stays continuous
  while the ledger scrolls. Switch to 7 days: ranking, requests, tokens, share,
  list price, the meta line, and the detail rail all recompute for the shorter
  window.
- [ ] Combine controls: search by model name and family (case-insensitive),
  choose a family, tick Free only, and cycle No grouping / Group by family /
  Group by free / paid. Every combination narrows correctly, ranks stay global
  inside groups, and clearing the controls restores the full ledger. The empty
  filter state says "No models match" with a clear-filters action.
- [ ] Free models show the Free tag beside the name and `$0.00` in the list
  price column. A paid model always shows a published list price, never the
  amount charged. The footnote reads "Share is of recorded tokens in the
  selected range, never allowance. List price is the published token price, not
  the amount charged." No other surface calls either value allowance or spend.
- [ ] Select rows with the pointer and the keyboard. The selected row keeps the
  Meter Blue wash and 2 pt leading bar, and the 288 pt rail updates its header,
  Requests, Tokens, Share of tokens, List price, token mix (Input, Output, and
  Cache when present), active days, and catalog facts. Selection defaults to the
  first visible row; when a filter removes it, selection falls back to the first
  visible row; when nothing is visible, the rail shows "Select a model" with the
  no-match note and never keeps stale values.
- [ ] The fourteen-day token trend ends today. A day with no records is a hollow
  3 pt gap, a recorded day with no tokens is a zero bar, and the last label reads
  "Today so far". Missing days never blank the ledger. With the catalog
  unavailable, rows still show export data; missing metadata reads "Not in
  catalog" and shows em dashes for context and prices rather than estimating.
- [ ] Open Models with an empty export and with a catalog fetch that fails. The
  page shows "No model usage yet" and recovery copy, the band still shows its
  own state, and the app does not spin or retry the catalog in a loop. The
  catalog request carries no Authorization header.
- [ ] In light and dark appearance, the ledger is neutral, the share track is
  Meter Blue, and the token trend is Chart Teal; violet selection styling stays
  in Usage history. Increase Contrast keeps row hairlines, the Free tag, the
  selected-row bar, and the trend edges visible. Reduce Transparency keeps the
  ledger, rail, and group headers readable on their tonal fills.
- [ ] At the 980 × 700 minimum window, the ledger and rail sit side by side
  without horizontal clipping, the rail keeps its 288 pt width, each pane
  scrolls independently, and the page header and control row stay reachable.
  At a wider window the ledger takes the extra width and the rail stays fixed.

An exit 2 from `./scripts/qa-ui.sh` or `./scripts/qa-window.sh --keep-open` is
an environment SKIP (locked session, missing Screen Recording), not an app
failure. Record the SKIP here and continue with the remaining items.

Agent run on 8 Dec 2026: an agent visual pass covered the populated 7- and
30-day ledger in light and dark, the 980 × 700 minimum window (compact numeric
columns), the selected row and rail, Free tags at `$0.00`, the 14-day trend, and
the "No models match" state. `./scripts/qa-ui.sh` returned exit 2 because the
LSUIElement status item was not reachable from this session; the AppKit shell
was driven manually through System Events for the Models page.

## Monthly forecast (#37)

Automated checks: `MonthlyForecastTests` covers the warm-up, the Average and
Last 24 h, the pinned and observed period starts, the uncapped projection, range
construction and the 100%+ copy, five-percent rounding, under-five copy, every
confidence path, staleness, reset suppression, at-limit suppression, and the
monthly-only scope with deterministic clocks. `DashboardPresentationTests`
covers the Overview card and the band detail; `MeterPresentationTests` covers
limit suppression. Agent run on 8 Dec 2026: `./scripts/qa-popover.sh --keep-open`
captured the live popover with the monthly row at 5%, **At reset 35–60%**, and
**Medium confidence**; the earlier exit 2 was the transient status-item
discovery, and this rerun succeeded. The state-specific checks below remain
human-only:

- [ ] With fewer than 12 hours of readings, or fewer than three increases, the
  popover inset and Overview card read **Not enough history yet** with
  **Needs 12 hours and 3 increases**, and the monthly track has no outlined
  cells.
- [ ] With at least 12 hours and three increases, the monthly track shows amber
  outlined five-percent cells, and the popover, Overview card, and band monthly
  detail agree on **At reset X–Y%** and one confidence word. Run
  `./scripts/qa-popover.sh` and inspect the popover capture; exit 2 is a
  **SKIP (environment)**.
- [ ] A projection above the monthly allowance reads **At reset 100%+**, or
  **At reset X% to 100%+** when the range crosses 100%; a point above 100%
  outlines only the top five-percent cell, a crossing range outlines every cell
  up to it, and no cell is drawn above 100%.
- [ ] A stale reading keeps the last range and reads **As of HH:mm · Low
  confidence**; leaving the app open without a new reading does not grow the
  range.
- [ ] At 100% monthly, and when a 5-hour or weekly window is at its limit, no
  forecast or outlined cell appears.
- [ ] After the reset instant passes without a new reading, the surfaces read
  **Waiting for the new month**; the first new reading starts a fresh warm-up
  and nothing carries across the reset.
- [ ] VoiceOver reads the forecast headline, confidence, and attribution as one
  element. Light, Dark, and Increase Contrast keep the amber outline distinct,
  and the confidence word carries the same meaning without colour.

## Forecasts page (#38)

Automated checks: `ForecastPresentationTests` covers the ready hero, the four
meta facts, the observed/projection/band chart geometry and markers, the 100%
verdict and method copy, warm-up, stale, at-limit, waiting, and blocked-meter
states, a same-day range-not-ready state, and agreement with
`MonthlyForecastDisplay`. `StoreTests.forecastPageSharesGlanceState` proves the
page and the glance surfaces read one forecast state. `DashboardPresentationTests`
covers the built destination summaries. Agent run on 8 Dec 2026:
`./scripts/qa-window.sh --destination forecasts --size 1200x800 --position 80,80
--keep-open` captured the live page in Dark and Light. The hero read **At reset
35–90%** with **Medium confidence**, the chart showed the observed line, the
dashed projection, the amber band, both markers, and **65%** at the projection
endpoint, and the four meta facts fit on one row. `./scripts/qa-ui.sh` passed the
status item, popover, Settings, dashboard, activation, and sidebar checks. The
long-range, Reduce Motion, and VoiceOver checks remain human-only:

- [ ] The chart draws the observed line, the dashed projection to the reset, the
  projected percent at its endpoint, the amber range band, the dashed Today
  marker, and the solid Reset marker. The observed points and the projection
  meet at the latest reading.
- [ ] A long range, including one whose fast end passes 100%, raises the axis to
  its rounded step, keeps the band inside the plot, and still reads as a range
  rather than a single line; a projection above 100% never clips at the top.
- [ ] With Reduce Motion on, the page renders the full chart immediately with no
  entrance animation or stagger. Light and Dark both keep the amber projection
  distinct from the blue observed line and the neutral markers.
- [ ] VoiceOver reads the chart card as one element naming the reading count,
  the observed span, and the projected range. The hero reads as one element with
  its range, confidence, verdict, reset, and days remaining.
- [ ] Warm-up keeps the observed line with no projection or band; a same-day
  forecast before the first complete day says **Range not ready**; waiting after
  a reset shows no chart; at limit shows the red notice and the observed line
  only; a blocked meter pauses the page; a stale forecast reads **Last forecast**
  with an **As of** time in an amber notice and never presents the last range as
  current.

## Findings from the #48 QA run

- `./scripts/check.sh` passed: the test suite, the design-token,
  design-doc, test-seam, and UI-token lints, the signed build, the sandbox,
  network-client, `LSUIElement`, macOS 26, `Assets.car`, and `CFBundleIconName`
  assertions.
- The Two Windows icon is authored in `Resources/AppIcon.icon` and compiled by
  `actool` in `scripts/build-app.sh`. `scripts/generate-app-icon.swift` redraws
  the cell and label SVGs; the labels are CoreText outlines.
- The icon was rendered through `NSWorkspace` at 16, 32, 64, 128, and 512 pt in
  light and dark appearance. The dark fill, accent, empty cells, and labels
  follow the spec. At 32 pt the labels read as faint specks; see the App icon
  section.
- The standard About panel opened off-screen in this automation session because
  the restored dashboard frame was on a disconnected display. Moving the panel
  on-screen confirmed the icon; this is a window-restoration quirk, not an icon
  issue.
- `./scripts/qa-ui.sh` reached the Connection key-entry step and failed there
  with **Add button stayed disabled after paste**. A direct keyboard check in
  the same session typed into the focused key field and enabled Add, while
  `⌘V` did not reach GoScope because the LSUIElement app could not become the
  frontmost application for the command-key event. This is the focus/paste
  harness path, not the icon or About change; `qa-ui.sh` never reaches the About
  tab, so the separate manual Settings capture above is what verified that pane.
  Rerunning `qa-ui.sh` with GoScope frontmost is the follow-up.
- The popover's hard outline was two separate artifacts: the shell's drawn
  hairline, then the window shadow's contact edge outside the glass rim.
  Sampling a user capture showed the near-black shadow pixel sat outside the
  brighter glass rim. Both are removed; the shell now draws a soft shadow
  behind the glass shape (its interior masked out) and the window takes none.
  `./scripts/qa-popover.sh --keep-open` could not capture this in-session
  (System Events Accessibility and Screen Recording both denied, **SKIP
  (environment)**), so the user checked the drawn shadow on their desktop.

## Findings from the #47 QA run

- `./scripts/check.sh` passed: 283 Core and Data tests, the design-token,
  design-doc, test-seam, and UI-token lints, the signed build, and the sandbox,
  network-client, `LSUIElement`, and macOS 26 assertions.
- `./scripts/qa-ui.sh` exited 2 with **SKIP (environment)** on the first run:
  GoScope exposed 1 menu bar to System Events, so the status item was not
  reachable. That is not a product failure. A rerun on an unlocked desktop
  passed: status item, popover width 360, forecast label, Settings, Edit menu,
  `UIElement`, delete confirmation, key-field focus, paste, Cancel, dashboard,
  activation round trip, sidebar destinations, and collapse/restore.
- The O mark was rendered through `StatusItemImageFactory` at 8× in Light and
  Dark for fine, amber, red, and grey, and inspected: the frame and lower
  two-thirds counter follow the spec, the fine state is ink-only with the faint
  counter, and no dot or percentage remains.

## Findings from the #40 QA run

- `./scripts/check.sh` passed: 257 Core tests, the design-token, design-doc,
  test-seam, and UI-token lints, the signed build, and the sandbox,
  network-client, `LSUIElement`, and macOS 26 assertions.
- `./scripts/qa-ui.sh` initially exited 2 with **SKIP (environment)**: GoScope
  exposed 0 menu bars to System Events in that session. On rerun it passed:
  status item, popover width 360, forecast label state, Settings main window,
  Edit menu, UIElement, key field focus, paste enabling Add, Cancel closing,
  dashboard main window, regular activation round trip, sidebar destinations,
  and sidebar collapse/restore. It did not submit a key. The human-only checks
  above still need an unlocked interactive desktop.

## Findings from the #34 QA run

- Verified by AX inspection and window captures: dashboard open/resize, click
  outside, same-display frame restore, band hover/pin/arrow/focus ring/Escape,
  About activation, all three Overview destinations and placeholders,
  Command-R, Command-comma, and Light/Dark appearance.
- The environment-dependent checks — rejected key or no usage access, the
  disconnected-external-display frame case, Reduce Motion, Increase Contrast,
  Reduce Transparency, and an actual VoiceOver pass — were checked by the user.
- The monthly band detail now includes the forecast range and confidence (#37).

## Findings from the #31 QA run

- The popover’s bottom edge was clipped: the bottom corners were square and the bottom hairline was missing against both dark and light backgrounds. Fixed by letting the popover stack fill its hosting view and invalidating the panel shadow after a resize; a padded screen capture now shows all four rounded corners and the bottom hairline.
- `./scripts/qa-ui.sh` failed twice on System Events timing (`popover Settings button not found`, then `Add button stayed disabled after paste`). The harness now waits for the popover Settings identifier and for Add to enable; a clean run passes end to end.

## Notes

- After an ad-hoc rebuild, macOS may pause or deny Keychain access. If GoScope
  is running but its status item and `start()`/meter logs never appear, approve
  the SecurityAgent prompt or re-enter the key before treating it as a launch
  failure.
- The AppKit shell is driven by `./scripts/qa-ui.sh` through System Events;
  screen capture and VoiceOver inspection remain environment-dependent.
- Use `./scripts/qa-screenshot.sh --menu-bar` for menu bar checks,
  `./scripts/qa-popover.sh --keep-open` for the popover, and
  `./scripts/qa-window.sh --destination models --size 1200x800 --position 80,80
  --keep-open` for the dashboard. The dashboard helper selects a destination before
  capture and applies a known frame, so a draft can be reproduced without
  clicking the sidebar or inheriting a restored window on another display. It
  captures by window ID and does not include Finder or other apps. Both helpers
  downscale to 1600 px after capture so an image does not flood the agent
  context. Prefer
  accessibility assertions over screenshots for layout values such as the 360 pt
  width.
- Screen Recording is granted for OpenCode. Captured the popover in light and
  dark appearance, Reduce Transparency, and Increase Contrast, plus the Settings
  window and template status item. The prominent primary-action states (no key,
  rejected, offline) still need a visual check; the connected state does not
  show one.
- Real 200/403 responses were verified with a personal key. `qa-ui.sh` never
  submits a key: it pastes a sentinel, checks Add enables, and cancels.
