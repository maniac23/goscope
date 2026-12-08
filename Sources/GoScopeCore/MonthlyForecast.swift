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

/// The slow and fast ends of a projected range, rounded to five-percent steps.
public struct ForecastRange: Equatable, Sendable {
    public let slow: ForecastPercent
    public let fast: ForecastPercent

    public init(slow: ForecastPercent, fast: ForecastPercent) {
        self.slow = slow
        self.fast = fast
    }

    public var text: String {
        switch (slow, fast) {
        case (.underFive, .value(let fast)):
            "under 5% to \(fast)%"
        case (.value(let slow), .value(let fast)):
            "\(slow)–\(fast)%"
        case (.underFive, .underFive):
            "under 5%"
        case (.value(let slow), .underFive):
            "\(slow)% to under 5%"
        }
    }

    /// The five-percent cells that lie inside the range. A range from 45% to
    /// 55% outlines the two cells between those boundaries.
    public var outlinedCells: [Int] {
        let start = min(slow.scaleBoundary / MeterCells.step, MeterCells.count - 1)
        let end = min(fast.scaleBoundary / MeterCells.step, MeterCells.count)
        guard end > start else { return [] }
        return Array(start..<end)
    }
}

/// A computed monthly forecast for the current segment.
public struct ForecastEstimate: Equatable, Sendable {
    public let projected: ForecastPercent
    public let range: ForecastRange?
    public let confidence: ForecastConfidence
    public let pacePerDay: Double
    public let observedDays: Int
    public let latestPercent: Int
    public let resetsAt: Date
    public let observedAt: Date
    public let isStale: Bool

    public init(
        projected: ForecastPercent,
        range: ForecastRange?,
        confidence: ForecastConfidence,
        pacePerDay: Double,
        observedDays: Int,
        latestPercent: Int,
        resetsAt: Date,
        observedAt: Date,
        isStale: Bool
    ) {
        self.projected = projected
        self.range = range
        self.confidence = confidence
        self.pacePerDay = pacePerDay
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
    /// The point pace uses the trailing day of the current segment.
    public static let paceInterval: TimeInterval = 24 * 3_600

    public static func evaluate(
        readings: [MeterReading],
        now: Date,
        timeZone: TimeZone = .current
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

        let pace = pointPace(segment: segment, first: first, latest: latest)
        let remainingDays = max(0, resetsAt.timeIntervalSince(reference) / 86_400)
        let projectedRaw = min(
            100,
            max(0, Double(latest.monthly.percent) + pace * remainingDays)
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
            // The latest point pace is always a sample; idle days are not.
            let samples = dailySamples + [pace]
            let slow = samples.min() ?? pace
            let fast = samples.max() ?? pace
            let slowValue = ForecastPercent.rounded(
                Double(latest.monthly.percent) + slow * remainingDays
            )
            let fastValue = ForecastPercent.rounded(
                Double(latest.monthly.percent) + fast * remainingDays
            )
            range = slowValue == fastValue
                ? nil
                : ForecastRange(slow: slowValue, fast: fastValue)
        }

        let confidenceSamples = dailySamples.isEmpty ? [pace] : dailySamples + [pace]
        let observedDays = Set(segment.map { calendar.startOfDay(for: $0.observedAt) }).count
        let isStale = StatusDerivation.freshness(reading: latest, now: now).isStale
        let confidence = confidence(
            samples: confidenceSamples,
            observedDays: observedDays,
            isStale: isStale
        )

        return .ready(
            ForecastEstimate(
                projected: ForecastPercent.rounded(projectedRaw),
                range: range,
                confidence: confidence,
                pacePerDay: pace,
                observedDays: observedDays,
                latestPercent: latest.monthly.percent,
                resetsAt: resetsAt,
                observedAt: reference,
                isStale: isStale
            )
        )
    }

    /// Percent per day over the trailing twenty-four hours, or the whole
    /// observed segment when it is younger. Deltas are clamped at zero.
    private static func pointPace(
        segment: [MeterReading],
        first: MeterReading,
        latest: MeterReading
    ) -> Double {
        let span = latest.observedAt.timeIntervalSince(first.observedAt)
        let baseline: MeterReading
        if span < paceInterval {
            baseline = first
        } else {
            let cutoff = latest.observedAt.addingTimeInterval(-paceInterval)
            baseline = segment.last { $0.observedAt <= cutoff } ?? first
        }

        let elapsedDays = latest.observedAt.timeIntervalSince(baseline.observedAt) / 86_400
        guard elapsedDays > 0 else { return 0 }
        let delta = latest.monthly.percent - baseline.monthly.percent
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
            let headline: String
            let cells: [Int]
            if let range = estimate.range {
                headline = "At reset \(range.text)"
                cells = range.outlinedCells
            } else {
                headline = "At reset \(estimate.projected.text)"
                cells = estimate.projected.outlinedCell.map { [$0] } ?? []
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
