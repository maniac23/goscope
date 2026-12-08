# 0006 — Forecast from the observed average

- **Status:** Accepted
- **Date:** 2026-12-08
- **Ticket:** [#9](https://github.com/maniac23/goscope/issues/9)
- **Supersedes:** [0001](0001-forecast-method.md)

## Context

- ADR 0001 projected from the trailing 24 hours. The OpenCode Go console instead averages the monthly meter from its reset and extends that line to `resetsAt`: the Dec 5–Jan 5 capture shows 5% used, "averaging 1.9% a day", and "on pace for 60%".
- Users compare the two. GoScope's trailing pace can disagree sharply after one lumpy day, while the console's average stays stable.
- GoScope may not have observed the reset: the app can be installed mid-period, and the 30-day history can lose the reading that pinned the reset.
- The 5% meter stops at 100%, but the Forecasts page (#38) needs a chart that can show a projection above the allowance.
- The range and confidence word remain the honesty mechanisms. The old range excluded idle days and the old projection could not exceed 100%.

## Decision

1. **Signal.** Forecasts use only the monthly meter percent and its reset instants. Requests, tokens, dollars, and the other two windows never enter it.
2. **Segments.** Readings belong to a segment keyed by the monthly `resetsAt`. No delta crosses a reset; a changed `resetsAt` starts a new segment.
3. **Period start.** A stored reading from the previous segment pins the reset instant. That instant is the period start and is captured durably, so pruning the old reading cannot change it. Without that reading, the observed window starts at GoScope's first reading in the current segment. A candidate start more than one monthly period before the current reset belongs to a segment the app missed and is rejected.
4. **Average.** The projection basis is percent per day from the period start to the latest reading. With a pinned start, the percent at the start is zero. Otherwise the average is measured from the first reading's percent. The page names the window the average covers.
5. **Projection.** Projected usage is the current percent plus the average × days until reset. The calculation is not capped at 100%.
6. **Warm-up.** A forecast appears once the segment has at least 12 hours of readings and at least 3 increases. Before that: "Not enough history yet".
7. **Range.** Samples are completed local days with at least 1% usage, the Last 24 h rate, and the Average. Idle days are excluded. Each endpoint is the current percent plus its sample × days until reset, clamped at 0. The range appears once at least one completed qualifying day exists and is omitted when both endpoints round to the same 5%.
8. **Confidence.** The ADR 0001 matrix is unchanged and uses the same samples as the range. Stale forces Low.
9. **Precision.** Projected usage and range endpoints round to the nearest 5% on every surface; rates show one decimal. A projection beyond 100% is "100%+" on the glance surfaces. On the Forecasts page the display cap is 150%; values beyond it are "150%+".
10. **Surfaces.** The glance surfaces keep the 5% cells and clamp above 100%. A range crossing 100% reads "X% to 100%+". The Forecasts page spans the current segment — reset to reset, or first reading to reset when the start is unknown — and draws the observed line, the dashed projection from today, the range band, today and reset markers, a 0–150% axis, and a 100% limit line.
11. **States.** Stale readings keep the last forecast, label it "as of {time}", and force Low. A passed reset shows waiting. A window at its limit suppresses the glance forecast; the Forecasts page shows the at-limit state. No projection extends past `resetsAt`.
12. **Recompute.** The forecast recomputes on every new reading, not as the wall clock advances.

## Consequences

- The glance numbers change from the trailing pace to the average. A burst moves them less; the Last 24 h and the band still show it.
- When GoScope saw the reset, its number matches the console's arithmetic. A mid-period install measures from its first reading and says so, so it can differ from the console.
- With a pinned start the average can include usage GoScope did not observe. The chart leaves that part blank rather than drawing a line to zero.
- A projection beyond 150% is capped for display, not for the calculation.
- The 5%-cell types remain for the glance surfaces; the Forecasts page needs raw values. Both derive from one engine result.
- The period start must survive history pruning; it is a captured value, not a lookup into the 30-day window.

## Rejected alternatives

- **Trailing 24 hours as the projection (ADR 0001).** Responsive, but it disagrees with the console after a lumpy day and whipsaws on one burst.
- **Inferring the period start as `resetsAt` minus one month.** It fabricates a start for a mid-period install and assumes a month-length cadence.
- **Including completed idle days as 0% samples.** Every range would start at 0% and confidence would collapse for anyone who skips a day.
- **Capping the projection at 100% everywhere.** It hides the over-limit case the console shows and leaves the chart's headroom empty.
- **Uncapping the 5% meter.** There is no scale above 100%; the glance surfaces keep the cells and use "100%+".
