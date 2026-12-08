# Code Map

Orientation before opening a large file. Paths are from the repo root.

## App shell

| Need | Start here |
| --- | --- |
| Launch and AppKit lifecycle | `Sources/GoScopeApp/GoScopeMain.swift`, `Sources/GoScopeApp/AppDelegate.swift` |
| Store composition and adapters | `Sources/GoScopeApp/AppEnvironment.swift` |
| Status item and popover | `Sources/GoScopeApp/PopoverView.swift`, `Sources/GoScopeApp/StatusItemImage.swift` |
| Dashboard window | `Sources/GoScopeApp/DashboardWindowController.swift`, `Sources/GoScopeApp/DashboardView.swift` |
| Settings | `Sources/GoScopeApp/SettingsWindowController.swift`, `Sources/GoScopeApp/SettingsView.swift`, `Sources/GoScopeApp/SettingsPanes.swift` |

## Dashboard pages

- `Sources/GoScopeApp/DashboardView.swift` owns the sidebar, the detail pane, the
  compact meter band, Overview, and the forecast display. Destination cases
  live in `Sources/GoScopeCore/DashboardPresentation.swift`.
- `Sources/GoScopeApp/HistoryView.swift` is the Usage history page and the home of
  the shared `HistoryFormat` helpers at the bottom. Jump by `MARK` or by type name.
- `Sources/GoScopeApp/ModelsView.swift` is the Models ledger and its detail rail.
  The page-local leaf views follow the `MARK: - Ledger` and `MARK: - Detail rail`
  sections.
- A page receives the store, asks Core for a presentation, and renders it. Do
  not derive status, refresh eligibility, or clock-dependent labels in a view.

## Core presentation

| Need | Start here |
| --- | --- |
| Dashboard destinations and Overview | `Sources/GoScopeCore/DashboardPresentation.swift` |
| Usage history totals, days, model rows, status | `Sources/GoScopeCore/HistoryPresentation.swift` |
| Models ranking, filtering, grouping, share, trend | `Sources/GoScopeCore/ModelsPresentation.swift` |
| Live meter and compact band | `Sources/GoScopeCore/MeterPresentation.swift`, `Sources/GoScopeCore/StatusDerivation.swift` |
| Monthly forecast engine and copy | `Sources/GoScopeCore/MonthlyForecast.swift` |
| Catalog fetch, parse, and cadence | `Sources/GoScopeCore/ModelCatalog.swift`, `Sources/GoScopeCore/API.swift` |
| Usage record shape and token totals | `Sources/GoScopeCore/UsageRecord.swift` |
| Observable store and refresh policy | `Sources/GoScopeCore/GoScopeStore.swift` |

## Visual tokens

Read `DESIGN.md` first; its frontmatter is normative. `Sources/GoScopeApp/Theme.swift`
holds `Palette`, `ChartPalette`, `Spacing`, `Radius`, `SurfaceMetrics`, and the
per-surface metrics (`OverviewMetrics`, `ModelsMetrics`). Put load-bearing
geometry for reusable components there, not inline in a view.

## Tests and fixtures

`Sources/GoScopeTestSupport/TestSupport.swift` holds `Builders`, `StoreFactory`,
`ManualClock`, `HTTPStub`, and the in-memory fakes. Captured payloads live in
`Fixtures/` and are copied into `Sources/GoScopeTestSupport/Resources` for tests.
`scripts/lint-tests.sh` enforces the shared response seam.

## QA and lints

- Behaviour: `scripts/qa-ui.sh` and the checks in `docs/manual-qa.md`.
- Layout: `scripts/qa-window.sh --destination <overview|usageHistory|models|forecasts>`.
- Export diagnostics: `scripts/qa-history.sh`.
- Gates: `scripts/check.sh`, `scripts/lint-ui.sh`, `scripts/lint-design-tokens.sh`,
  `scripts/lint-tests.sh`.

## Docs to update together

For UI work, `DESIGN.md`, `.impeccable/design-full.md`, `.impeccable/design.json`,
and `docs/manual-qa.md` mirror the same anatomy and copy. Change them in one
pass. For domain language, use `GLOSSARY.md` and `docs/adr/`.
