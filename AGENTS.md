# GoScope

## Agent skills

### Issue tracker

Issues and specs live as GitHub issues in `maniac23/goscope`, via the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Five canonical roles; each label string equals its role name. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Code map

Where the shell, dashboard pages, Core presentation, Theme tokens, test support, and QA scripts live: `docs/agents/code-map.md`.

## Checks

Run `./scripts/check.sh` before saying done. It runs the tests, lints design
tokens and design docs, test seams, and UI tokens, builds and signs the app, and
asserts the sandbox entitlements, the macOS 26 floor, and the compiled app icon. For the fast Core loop use
`./scripts/test-core.sh --filter <name>`; `swift test -q` and
`./scripts/check.sh` are the final gate.
Run `./scripts/qa-ui.sh` when the AppKit shell changes; it drives the status
item, popover, Settings, dashboard, focus, and paste through System Events. An
exit 2 from a QA script is a **SKIP (environment)**, not an app failure:
record the skipped check in `docs/manual-qa.md` and continue; do not debug the
app or compare against an older commit. For a visible popover change, run
`./scripts/qa-popover.sh --keep-open` and inspect the capture. For any other
visible UI change, run
`./scripts/qa-window.sh --destination <overview|usageHistory|models|forecasts>
--size 1200x800 --position 80,80 --keep-open` and inspect the changed surface
before saying done; `qa-ui.sh` covers behaviour,
not layout. Record new human-only checks in `docs/manual-qa.md`. See `README.md`
for the underlying commands.

## Git

Agent work commits directly to `main`; open a PR only when the user asks. CI
runs on every push.

## macOS shell

For AppKit work — status item, panels, menus, focus, activation policy — load
the `macos-patterns` skill. For Settings windows, load `macos-settings-ui`.
Sleep/wake, timers, and menu bar lifecycle: `docs/research/macos-menubar-lifecycle.md`.

## Design

Read `DESIGN.md` before building, changing, or reviewing any UI. Its frontmatter tokens are normative; the prose explains how to apply them.

## Coding standards

Review against `CODING_STANDARDS.md`; it holds the judgement calls that
`DESIGN.md` and the scripts do not cover.
