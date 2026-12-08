import Foundation

/// The confidence word attached to a monthly forecast. It is the only honesty
/// signal besides the range, so it never appears without its word.
public enum ForecastConfidence: String, CaseIterable, Sendable {
    case low = "Low"
    case medium = "Medium"
    case high = "High"

    public var label: String { rawValue }

    /// The phrase used in copy, e.g. "Medium confidence".
    public var word: String { "\(rawValue) confidence" }
}

/// A forecast value on the same five-percent scale as the meter. A projection
/// below five percent is stated in words rather than rounded up.
public enum ForecastPercent: Equatable, Sendable {
    case underFive
    case value(Int)

    /// Rounds to the nearest five percent. 100% stays exact and anything below
    /// five percent is "under 5%".
    public static func rounded(_ raw: Double) -> ForecastPercent {
        let step = Double(MeterCells.step)
        let maximum = MeterCells.count * MeterCells.step
        let clamped = min(max(raw, 0), Double(maximum))
        if clamped < step { return .underFive }
        if clamped >= Double(maximum) { return .value(maximum) }
        let steps = Int((clamped / step).rounded())
        return .value(min(max(steps * MeterCells.step, MeterCells.step), maximum))
    }

    /// The percent at the start of this value's cell. "Under 5%" starts at 0.
    public var scaleBoundary: Int {
        switch self {
        case .underFive: 0
        case .value(let percent): percent
        }
    }

    public var text: String {
        switch self {
        case .underFive: "under 5%"
        case .value(let percent): "\(percent)%"
        }
    }

    /// The single outlined cell used when the range collapses to one value.
    public var outlinedCell: Int? {
        switch self {
        case .underFive:
            return 0
        case .value(let percent):
            let index = percent / MeterCells.step - 1
            return (0..<MeterCells.count).contains(index) ? index : nil
        }
    }
}

/// The slow and fast ends of a projected range, as raw percentages at reset.
/// The engine does not cap these at 100%; the glance surfaces round them to the
/// meter's five-percent cells and clamp the copy at "100%+".
public struct ForecastRange: Equatable, Sendable {
    public let slow: Double
    public let fast: Double

    public init(slow: Double, fast: Double) {
        self.slow = slow
        self.fast = fast
    }

    /// The range copy for the glance surfaces, rounded to the meter's scale.
    /// Nil when both ends round to the same cell, or when the whole range sits
    /// at the top of the meter and "100%+" is the only honest reading.
    public var glanceText: String? {
        let slowPercent = ForecastPercent.rounded(slow)
        if fast > 100 {
            if slowPercent == .value(100) { return nil }
            return "\(slowPercent.text) to 100%+"
        }

        let fastPercent = ForecastPercent.rounded(fast)
        guard slowPercent != fastPercent else { return nil }
        switch (slowPercent, fastPercent) {
        case (.underFive, .value(let fast)):
            return "under 5% to \(fast)%"
        case (.value(let slow), .value(let fast)):
            return "\(slow)–\(fast)%"
        case (.underFive, .underFive):
            return "under 5%"
        case (.value(let slow), .underFive):
            return "\(slow)% to under 5%"
        }
    }

    /// The five-percent cells that lie inside the range, clamped to the meter.
    /// A range that crosses 100% includes the top cell.
    public var outlinedCells: [Int] {
        let start = min(
            ForecastPercent.rounded(slow).scaleBoundary / MeterCells.step,
            MeterCells.count - 1
        )
        let end = fast > 100
            ? MeterCells.count
            : min(ForecastPercent.rounded(fast).scaleBoundary / MeterCells.step, MeterCells.count)
        guard end > start else { return [] }
        return Array(start..<end)
    }
}

/// Where the Average starts. A pinned period start is the reset itself; the
/// fallback starts at GoScope's first reading in the current segment.
public enum ForecastAverageBasis: Equatable, Sendable {
    case periodStart(Date)
    case firstReading(Date)

    public var start: Date {
        switch self {
        case .periodStart(let date), .firstReading(let date):
            return date
        }
    }
}

/// The captured start of a monthly forecast period. It is stored beside the
/// reset it belongs to so a stale anchor cannot be applied to a later segment.
public struct ForecastPeriodAnchor: Equatable, Sendable {
    public let start: Date
    public let resetsAt: Date

    public init(start: Date, resetsAt: Date) {
        self.start = start
        self.resetsAt = resetsAt
    }
}

/// A computed monthly forecast for the current segment. Values are raw; the
/// glance surfaces round and clamp them, while the Forecasts page can chart or
/// state the uncapped projection.
public struct ForecastEstimate: Equatable, Sendable {
    public let projectedPercent: Double
    public let range: ForecastRange?
    public let confidence: ForecastConfidence
    public let averagePerDay: Double
    public let last24hPerDay: Double
    public let averageBasis: ForecastAverageBasis
    public let observedDays: Int
    public let latestPercent: Int
    public let resetsAt: Date
    public let observedAt: Date
    public let isStale: Bool

    public init(
        projectedPercent: Double,
        range: ForecastRange?,
        confidence: ForecastConfidence,
        averagePerDay: Double,
        last24hPerDay: Double,
        averageBasis: ForecastAverageBasis,
        observedDays: Int,
        latestPercent: Int,
        resetsAt: Date,
        observedAt: Date,
        isStale: Bool
    ) {
        self.projectedPercent = projectedPercent
        self.range = range
        self.confidence = confidence
        self.averagePerDay = averagePerDay
        self.last24hPerDay = last24hPerDay
        self.averageBasis = averageBasis
        self.observedDays = observedDays
        self.latestPercent = latestPercent
        self.resetsAt = resetsAt
        self.observedAt = observedAt
        self.isStale = isStale
    }
}

/// What the forecast engine can say about the current monthly window.
public enum MonthlyForecastState: Equatable, Sendable {
    /// The monthly reset has passed and no reading from the new segment exists.
    case waiting
    /// The current segment is younger than twelve hours or has fewer than three
    /// readings that show an increase.
    case notEnoughHistory
    /// The monthly window is already at its limit, so there is nothing to project.
    case atLimit
    case ready(ForecastEstimate)
}

/// Builds the monthly forecast from stored meter readings only. The engine is a
/// pure function of the readings' monthly percentages and reset instants;
/// requests, tokens, dollars, and the other two windows never enter it.
public enum MonthlyForecastEngine {
    /// Warm-up needs twelve hours of readings and three separate increases.
    public static let warmUpInterval: TimeInterval = 12 * 3_600
    public static let warmUpIncreases = 3
    /// The trailing rate shown as Last 24 h.
    public static let last24hInterval: TimeInterval = 24 * 3_600
    /// A monthly period is at most 31 days. A candidate start whose reset lies
    /// further away belongs to a segment the app missed, not the previous one.
    private static let longestPeriodInterval: TimeInterval = 40 * 86_400

    public static func evaluate(
        readings: [MeterReading],
        now: Date,
        timeZone: TimeZone = .current,
        periodAnchor: ForecastPeriodAnchor? = nil
    ) -> MonthlyForecastState {
        let sorted = readings.sorted { $0.observedAt < $1.observedAt }
        guard let latest = sorted.last else { return .notEnoughHistory }

        let resetsAt = latest.monthly.resetsAt
        // No projection survives its reset, and a finished window waits for a
        // reading from the new segment.
        guard now < resetsAt else { return .waiting }
        if latest.monthly.isAtLimit { return .atLimit }

        // A changed reset instant starts a new segment, so no delta can cross it.
        let segment = sorted.filter { $0.monthly.resetsAt == resetsAt }
        guard let first = segment.first else { return .notEnoughHistory }

        // The reading time is the reference: a forecast recomputes on a new
        // reading, not as the wall clock advances.
        let reference = latest.observedAt
        let span = reference.timeIntervalSince(first.observedAt)
        let increases = zip(segment, segment.dropFirst()).reduce(into: 0) { count, pair in
            if pair.1.monthly.percent > pair.0.monthly.percent { count += 1 }
        }
        guard span >= warmUpInterval, increases >= warmUpIncreases else {
            return .notEnoughHistory
        }

        let previous = sorted.last { $0.monthly.resetsAt != resetsAt }
        let start = periodStart(
            anchor: periodAnchor,
            previous: previous,
            first: first,
            latest: latest,
            resetsAt: resetsAt
        )

        let averageBasis: ForecastAverageBasis
        let average: Double
        if let start {
            averageBasis = .periodStart(start)
            average = max(
                0,
                rate(
                    from: 0,
                    to: latest.monthly.percent,
                    over: reference.timeIntervalSince(start)
                )
            )
        } else {
            averageBasis = .firstReading(first.observedAt)
            average = max(
                0,
                rate(
                    from: first.monthly.percent,
                    to: latest.monthly.percent,
                    over: span
                )
            )
        }

        let last24h = last24hRate(segment: segment, first: first, latest: latest)
        let remainingDays = max(0, resetsAt.timeIntervalSince(reference) / 86_400)
        let projected = max(
            0,
            Double(latest.monthly.percent) + average * remainingDays
        )

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let dailySamples = completedDaySamples(
            segment: segment,
            reference: reference,
            calendar: calendar
        )

        let range: ForecastRange?
        if dailySamples.isEmpty {
            range = nil
        } else {
            // The Average guarantees the point projection sits inside the band.
            // Idle days are not samples; a flat Last 24 h is.
            let samples = dailySamples + [last24h, average]
            let slow = samples.min() ?? average
            let fast = samples.max() ?? average
            range = ForecastRange(
                slow: max(0, Double(latest.monthly.percent) + slow * remainingDays),
                fast: max(0, Double(latest.monthly.percent) + fast * remainingDays)
            )
        }

        let confidenceSamples = dailySamples.isEmpty
            ? [last24h, average]
            : dailySamples + [last24h, average]
        let observedDays = Set(segment.map { calendar.startOfDay(for: $0.observedAt) }).count
        let isStale = StatusDerivation.freshness(reading: latest, now: now).isStale
        let confidence = confidence(
            samples: confidenceSamples,
            observedDays: observedDays,
            isStale: isStale
        )

        return .ready(
            ForecastEstimate(
                projectedPercent: projected,
                range: range,
                confidence: confidence,
                averagePerDay: average,
                last24hPerDay: last24h,
                averageBasis: averageBasis,
                observedDays: observedDays,
                latestPercent: latest.monthly.percent,
                resetsAt: resetsAt,
                observedAt: reference,
                isStale: isStale
            )
        )
    }

    /// The reset that starts the current segment. The captured anchor wins only
    /// when it belongs to this reset; otherwise the last reading from an older
    /// segment supplies its reset instant. Both are validated against the first
    /// reading in the current segment.
    private static func periodStart(
        anchor: ForecastPeriodAnchor?,
        previous: MeterReading?,
        first: MeterReading,
        latest: MeterReading,
        resetsAt: Date
    ) -> Date? {
        var candidates: [Date] = []
        if let anchor, anchor.resetsAt == resetsAt {
            candidates.append(anchor.start)
        }
        if let previous {
            candidates.append(previous.monthly.resetsAt)
        }

        return candidates.filter { start in
            start < latest.observedAt
                && start < resetsAt
                && start <= first.observedAt
                && resetsAt.timeIntervalSince(start) <= longestPeriodInterval
                && (previous.map { start > $0.observedAt } ?? true)
        }.max()
    }

    /// Percent per day between two meter percentages over a real interval.
    private static func rate(
        from startPercent: Int,
        to endPercent: Int,
        over interval: TimeInterval
    ) -> Double {
        let elapsedDays = interval / 86_400
        guard elapsedDays > 0 else { return 0 }
        return Double(endPercent - startPercent) / elapsedDays
    }

    /// Percent per day over the trailing twenty-four hours, or the whole
    /// observed segment when it is younger. Deltas are clamped at zero.
    private static func last24hRate(
        segment: [MeterReading],
        first: MeterReading,
        latest: MeterReading
    ) -> Double {
        let span = latest.observedAt.timeIntervalSince(first.observedAt)
        let baseline: MeterReading
        if span < last24hInterval {
            baseline = first
        } else {
            let cutoff = latest.observedAt.addingTimeInterval(-last24hInterval)
            baseline = segment.last { $0.observedAt <= cutoff } ?? first
        }

        let elapsedDays = latest.observedAt.timeIntervalSince(baseline.observedAt) / 86_400
        guard elapsedDays > 0 else { return 0 }
        let delta = max(0, latest.monthly.percent - baseline.monthly.percent)
        return Double(delta) / elapsedDays
    }

    /// Usage per day for each completed local day that lies inside the segment
    /// and shows at least one percent of usage. Idle days have no sample, and a
    /// gap between observed days cannot be attributed to a single day.
    private static func completedDaySamples(
        segment: [MeterReading],
        reference: Date,
        calendar: Calendar
    ) -> [Double] {
        var dayEnds: [(day: Date, reading: MeterReading)] = []
        for reading in segment {
            let day = calendar.startOfDay(for: reading.observedAt)
            if let last = dayEnds.last, last.day == day {
                dayEnds[dayEnds.count - 1] = (day, reading)
            } else {
                dayEnds.append((day, reading))
            }
        }

        var samples: [Double] = []
        guard dayEnds.count > 1 else { return samples }
        for index in 1..<dayEnds.count {
            let current = dayEnds[index]
            let previous = dayEnds[index - 1]
            guard
                let dayEnd = calendar.date(byAdding: .day, value: 1, to: current.day),
                dayEnd <= reference
            else { continue }

            let dayGap = calendar.dateComponents(
                [.day],
                from: previous.day,
                to: current.day
            ).day ?? 0
            guard dayGap == 1 else { continue }
            let delta = current.reading.monthly.percent - previous.reading.monthly.percent
            if delta >= 1 { samples.append(Double(delta)) }
        }
        return samples
    }

    /// The confidence matrix from ADR 0001, with staleness forcing Low and an
    /// unobserved slow end also forcing Low.
    private static func confidence(
        samples: [Double],
        observedDays: Int,
        isStale: Bool
    ) -> ForecastConfidence {
        let slowest = samples.min() ?? 0
        let fastest = samples.max() ?? 0
        let spreadIsWide = slowest <= 0 || fastest >= slowest * 3

        if isStale || observedDays < 3 || slowest <= 0 { return .low }
        if observedDays >= 10 {
            return spreadIsWide ? .medium : .high
        }
        return spreadIsWide ? .low : .medium
    }
}

/// Everything the glance surfaces render for the monthly forecast. Derived in
/// Core so the popover, Overview, and meter band cannot disagree.
public struct MonthlyForecastDisplay: Equatable, Sendable {
    public enum State: Equatable, Sendable {
        case ready
        case stale
        case warmUp
        case waiting
        case atLimit
        case paused
    }

    public let state: State
    public let title: String
    public let headline: String
    /// Short trailing copy for the popover's projection line.
    public let annotation: String?
    /// The full explanation used by the Overview card.
    public let detail: String
    public let confidence: ForecastConfidence?
    /// Five-percent cells drawn as outlines on the monthly track.
    public let outlinedCells: [Int]
    /// One-line summary for the compact band's monthly detail.
    public let summary: String

    public var accessibilityLabel: String {
        "\(title), \(headline). \(detail)"
    }

    public static func derive(
        _ state: MonthlyForecastState,
        now: Date,
        freshnessFormat: FreshnessFormat = FreshnessFormat()
    ) -> MonthlyForecastDisplay {
        switch state {
        case .ready(let estimate):
            let projection = glanceProjectionText(estimate.projectedPercent)
            let headline: String
            let cells: [Int]
            if let range = estimate.range, let text = range.glanceText {
                headline = "At reset \(text)"
                cells = range.outlinedCells
            } else {
                headline = "At reset \(projection)"
                cells = ForecastPercent.rounded(estimate.projectedPercent)
                    .outlinedCell
                    .map { [$0] } ?? []
            }

            let annotation: String
            let detail: String
            if estimate.isStale {
                let asOf = freshnessFormat.asOfText(
                    observedAt: estimate.observedAt,
                    now: now
                )
                annotation = "\(asOf) · \(estimate.confidence.word)"
                detail = annotation
            } else {
                annotation = estimate.confidence.word
                detail = estimate.confidence.word
            }

            return MonthlyForecastDisplay(
                state: estimate.isStale ? .stale : .ready,
                title: "Monthly forecast",
                headline: headline,
                annotation: annotation,
                detail: detail,
                confidence: estimate.confidence,
                outlinedCells: cells,
                summary: estimate.isStale
                    ? "\(headline), \(annotation)"
                    : "\(headline), \(estimate.confidence.word)"
            )

        case .notEnoughHistory:
            return MonthlyForecastDisplay(
                state: .warmUp,
                title: "Monthly forecast",
                headline: "Not enough history yet",
                annotation: "Needs 12 hours and 3 increases",
                detail: "The forecast appears after 12 hours of readings, with at least three increases.",
                confidence: nil,
                outlinedCells: [],
                summary: "Not enough history yet"
            )

        case .waiting:
            return MonthlyForecastDisplay(
                state: .waiting,
                title: "Monthly forecast",
                headline: "Waiting for the new month",
                annotation: "Reset passed",
                detail: "The monthly window reset. A forecast appears after the next readings.",
                confidence: nil,
                outlinedCells: [],
                summary: "Waiting for the new month"
            )

        case .atLimit:
            return MonthlyForecastDisplay(
                state: .atLimit,
                title: "Monthly forecast",
                headline: "Monthly allowance used up",
                annotation: nil,
                detail: "The forecast returns after the monthly reset.",
                confidence: nil,
                outlinedCells: [],
                summary: "At limit"
            )
        }
    }

    /// The glance projection, clamped to the meter. Values above 100% keep the
    /// top cell and add the plus sign rather than inventing a larger scale.
    private static func glanceProjectionText(_ raw: Double) -> String {
        raw > 100 ? "100%+" : ForecastPercent.rounded(raw).text
    }

    /// The forecast area when there is no live meter reading to project from.
    public static let paused = MonthlyForecastDisplay(
        state: .paused,
        title: "Monthly forecast",
        headline: "Forecast paused",
        annotation: nil,
        detail: "The monthly forecast resumes when GoScope has a live meter reading.",
        confidence: nil,
        outlinedCells: [],
        summary: "Forecast paused"
    )
}
