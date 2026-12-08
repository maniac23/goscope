import Foundation

/// One plotted percentage at a date. `x` and `y` are normalised inside the
/// chart's plot area so the view only draws, never derives the scale.
public struct ForecastChartPoint: Equatable, Sendable {
    public let date: Date
    public let percent: Double
    public let x: Double
    public let y: Double

    public init(date: Date, percent: Double, x: Double, y: Double) {
        self.date = date
        self.percent = percent
        self.x = x
        self.y = y
    }
}

/// A vertical marker on the chart. The label is already user-facing copy.
public struct ForecastChartMarker: Equatable, Sendable {
    public let x: Double
    public let label: String

    public init(x: Double, label: String) {
        self.x = x
        self.label = label
    }
}

/// One percentage label on the chart's vertical axis. `fraction` is 0 at the
/// baseline and 1 at `yMax`, so the view never derives the scale.
public struct ForecastAxisLabel: Equatable, Sendable, Identifiable {
    public let id: String
    public let text: String
    public let fraction: Double

    public init(id: String, text: String, fraction: Double) {
        self.id = id
        self.text = text
        self.fraction = fraction
    }
}

/// The observed line, the dashed projection, the range band, and the two
/// markers the Forecasts page charts. Every coordinate is derived here so the
/// view has no second scale.
public struct ForecastChart: Equatable, Sendable {
    public let observed: [ForecastChartPoint]
    public let projection: [ForecastChartPoint]
    /// The projected percentage at the reset, already formatted for the chart.
    public let projectionLabel: String?
    /// The slow edge of the range, from the latest reading to the reset.
    public let bandSlow: [ForecastChartPoint]
    /// The fast edge of the range, from the latest reading to the reset.
    public let bandFast: [ForecastChartPoint]
    public let today: ForecastChartMarker?
    public let reset: ForecastChartMarker
    public let startsAt: Date
    public let endsAt: Date
    /// The top of the percentage axis, rounded up to a 25% step.
    public let yMax: Int
    public let yAxis: [ForecastAxisLabel]
    /// The start of the plot, already formatted for the axis.
    public let startsAtLabel: String
    public let accessibilityLabel: String
}

/// One fact in the page's meta line.
public struct ForecastMetaItem: Equatable, Sendable, Identifiable {
    public let id: String
    public let label: String
    public let value: String

    public init(id: String, label: String, value: String) {
        self.id = id
        self.label = label
        self.value = value
    }
}

/// One plain-language explanation of the method, the range, or the limits.
public struct ForecastExplanation: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let body: String

    public init(id: String, title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}

/// A state notice that stands in for the hero and chart when there is no
/// current forecast to show.
public struct ForecastPageNotice: Equatable, Sendable {
    public let tone: WarningTone
    public let title: String
    public let detail: String

    public var accessibilityLabel: String {
        "\(title). \(detail)"
    }
}

/// The Forecasts page hero: the range, the confidence word, the reset, and a
/// plain verdict. It never names a date for hitting the limit.
public struct ForecastHero: Equatable, Sendable {
    public let eyebrow: String
    public let headline: String
    public let confidence: ForecastConfidence
    public let verdict: String
    public let resetText: String
    public let daysRemainingText: String
    /// Present only when the reading behind the forecast is stale.
    public let staleAsOf: String?

    public var confidenceWord: String {
        confidence.word
    }

    public var accessibilityLabel: String {
        [
            eyebrow,
            headline,
            confidence.word,
            verdict,
            resetText,
            daysRemainingText,
            staleAsOf,
        ]
        .compactMap { $0 }
        .joined(separator: ". ")
    }
}

/// Everything the Forecasts page renders, derived in Core from the same
/// `MonthlyForecastState` the popover, Overview, and band use.
public struct ForecastPagePresentation: Equatable, Sendable {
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
    public let subtitle: String
    public let hero: ForecastHero?
    public let meta: [ForecastMetaItem]
    public let chart: ForecastChart?
    public let notice: ForecastPageNotice?
    public let explanations: [ForecastExplanation]
    public let accessibilitySummary: String

    private static let pageTitle = "Forecasts"
    private static let pageSubtitle = "The monthly projection, the average behind it, and the method."

    public static func derive(
        connection: ConnectionState,
        reading: MeterReading?,
        readings: [MeterReading],
        forecastState: MonthlyForecastState,
        now: Date,
        resetFormat: ResetTimeFormat = ResetTimeFormat(),
        freshnessFormat: FreshnessFormat = FreshnessFormat()
    ) -> ForecastPagePresentation {
        let allReadings = merged(readings: readings, reading: reading)
        let content = PopoverMeterContent.derive(
            connection: connection,
            reading: reading,
            now: now,
            resetFormat: resetFormat,
            freshnessFormat: freshnessFormat
        )

        switch content {
        case .noKey(let message):
            return paused(title: message.title, detail: "Add a read-only key in Settings to see the monthly forecast.")
        case .checking(let message):
            return paused(title: message.title, detail: "Trying OpenCode Go. The forecast appears after the first readings.")
        case .noReadings(let message):
            return paused(
                title: message.title,
                detail: "GoScope checks your Go allowance every few minutes. The forecast appears after the first readings."
            )
        case .unavailable:
            return paused(title: "Forecast paused", detail: unavailableDetail(connection))
        case .rows:
            // A rejected key or a plan without usage access is not a live
            // meter. Pause rather than presenting the last range as current.
            if connection == .rejected || connection == .noUsageAccess {
                return paused(title: "Forecast paused", detail: unavailableDetail(connection))
            }
        case .atLimit:
            break
        }

        switch forecastState {
        case .ready(let estimate):
            return readyPage(
                estimate: estimate,
                readings: allReadings,
                now: now,
                resetFormat: resetFormat,
                freshnessFormat: freshnessFormat
            )
        case .notEnoughHistory:
            return warmUpPage(
                readings: allReadings,
                now: now,
                resetFormat: resetFormat,
                freshnessFormat: freshnessFormat
            )
        case .waiting:
            return waitingPage()
        case .atLimit:
            return atLimitPage(
                readings: allReadings,
                reading: reading,
                now: now,
                resetFormat: resetFormat,
                freshnessFormat: freshnessFormat
            )
        }
    }

    // MARK: Ready and stale

    private static func readyPage(
        estimate: ForecastEstimate,
        readings: [MeterReading],
        now: Date,
        resetFormat: ResetTimeFormat,
        freshnessFormat: FreshnessFormat
    ) -> ForecastPagePresentation {
        let display = MonthlyForecastDisplay.derive(
            .ready(estimate),
            now: now,
            freshnessFormat: freshnessFormat
        )
        let stale = estimate.isStale
        let asOf = stale
            ? freshnessFormat.asOfText(observedAt: estimate.observedAt, now: now)
            : nil
        let verdict = verdict(for: estimate)
        let hero = ForecastHero(
            eyebrow: stale ? "Last forecast" : "Monthly forecast",
            headline: display.headline,
            confidence: estimate.confidence,
            verdict: verdict,
            resetText: resetFormat.text(for: .monthly, resetsAt: estimate.resetsAt),
            daysRemainingText: daysRemaining(until: estimate.resetsAt, now: now),
            staleAsOf: asOf
        )
        let segment = segment(of: readings, resetsAt: estimate.resetsAt)
        let notice: ForecastPageNotice?
        if stale {
            notice = ForecastPageNotice(
                tone: .amber,
                title: "This forecast is not current",
                detail: "\(asOf ?? "The last reading is stale"). This is the last range GoScope calculated.",
            )
        } else if estimate.range == nil {
            notice = ForecastPageNotice(
                tone: .grey,
                title: "Range not ready",
                detail: "A range appears after the first full day of readings. Until then this is a single projection from the average.",
            )
        } else {
            notice = nil
        }
        let chart = chart(
            segment: segment,
            estimate: estimate,
            now: now,
            isStale: stale,
            resetFormat: resetFormat
        )
        let summary = [
            asOf,
            stale ? "Last forecast" : nil,
            display.headline,
            estimate.confidence.word,
            verdict,
        ]
        .compactMap { $0 }
        .joined(separator: ". ")

        return ForecastPagePresentation(
            state: stale ? .stale : .ready,
            title: pageTitle,
            subtitle: pageSubtitle,
            hero: hero,
            meta: meta(segment: segment, estimate: estimate, now: now, freshnessFormat: freshnessFormat),
            chart: chart,
            notice: notice,
            explanations: explanations,
            accessibilitySummary: summary
        )
    }

    // MARK: Warm-up and waiting

    private static func warmUpPage(
        readings: [MeterReading],
        now: Date,
        resetFormat: ResetTimeFormat,
        freshnessFormat: FreshnessFormat
    ) -> ForecastPagePresentation {
        let segment = currentSegment(of: readings)
        let chart = segment.isEmpty
            ? nil
            : chart(
                segment: segment,
                estimate: nil,
                now: now,
                isStale: false,
                resetFormat: resetFormat
            )
        let notice = ForecastPageNotice(
            tone: .grey,
            title: "Not enough history yet",
            detail: "The forecast appears after 12 hours of readings, with at least three increases."
        )
        return ForecastPagePresentation(
            state: .warmUp,
            title: pageTitle,
            subtitle: pageSubtitle,
            hero: nil,
            meta: meta(segment: segment, estimate: nil, now: now, freshnessFormat: freshnessFormat),
            chart: chart,
            notice: notice,
            explanations: explanations,
            accessibilitySummary: "\(notice.title). \(notice.detail)"
        )
    }

    private static func waitingPage() -> ForecastPagePresentation {
        let notice = ForecastPageNotice(
            tone: .grey,
            title: "Waiting for the new month",
            detail: "The monthly window reset. A forecast appears after the next readings."
        )
        return ForecastPagePresentation(
            state: .waiting,
            title: pageTitle,
            subtitle: pageSubtitle,
            hero: nil,
            meta: [],
            chart: nil,
            notice: notice,
            explanations: explanations,
            accessibilitySummary: "\(notice.title). \(notice.detail)"
        )
    }

    // MARK: At limit and paused

    private static func atLimitPage(
        readings: [MeterReading],
        reading: MeterReading?,
        now: Date,
        resetFormat: ResetTimeFormat,
        freshnessFormat: FreshnessFormat
    ) -> ForecastPagePresentation {
        let segment = currentSegment(of: readings)
        let limit = LimitNotice.derive(
            reading: reading ?? readings.last,
            now: now,
            format: freshnessFormat
        )
        let notice = ForecastPageNotice(
            tone: .red,
            title: "At limit",
            detail: limit?.detail ?? "The monthly allowance is used up. The forecast returns after the monthly reset."
        )
        let chart = segment.isEmpty
            ? nil
            : chart(
                segment: segment,
                estimate: nil,
                now: now,
                isStale: false,
                resetFormat: resetFormat
            )
        return ForecastPagePresentation(
            state: .atLimit,
            title: pageTitle,
            subtitle: pageSubtitle,
            hero: nil,
            meta: meta(segment: segment, estimate: nil, now: now, freshnessFormat: freshnessFormat),
            chart: chart,
            notice: notice,
            explanations: explanations,
            accessibilitySummary: "\(notice.title). \(notice.detail)"
        )
    }

    private static func paused(title: String, detail: String) -> ForecastPagePresentation {
        let notice = ForecastPageNotice(tone: .grey, title: title, detail: detail)
        return ForecastPagePresentation(
            state: .paused,
            title: pageTitle,
            subtitle: pageSubtitle,
            hero: nil,
            meta: [],
            chart: nil,
            notice: notice,
            explanations: explanations,
            accessibilitySummary: "\(title). \(detail)"
        )
    }

    private static func unavailableDetail(_ connection: ConnectionState) -> String {
        switch connection {
        case .rejected:
            "Live allowance is paused because OpenCode Go rejected the key. The forecast returns when the meter reads again."
        case .noUsageAccess:
            "Live allowance is paused because the key can’t read Go usage. The forecast returns when the meter reads again."
        case .offline:
            "GoScope couldn’t reach OpenCode Go. The last forecast returns when the connection does."
        case .notConnected, .checking, .connected:
            "The monthly forecast resumes when GoScope has a live meter reading."
        }
    }

    // MARK: Meta

    private static func meta(
        segment: [MeterReading],
        estimate: ForecastEstimate?,
        now: Date,
        freshnessFormat: FreshnessFormat
    ) -> [ForecastMetaItem] {
        guard let latest = segment.last else { return [] }
        let first = segment[0]
        let readingsValue = segment.count == 1
            ? "1 in this segment"
            : "\(segment.count) in this segment"
        let pace: String
        if let estimate {
            pace = "\(rateText(estimate.averagePerDay))% / day \(basisPhrase(estimate.averageBasis)) · \(rateText(estimate.last24hPerDay))% / day last 24 h"
        } else {
            pace = "Not enough readings yet"
        }

        return [
            ForecastMetaItem(id: "readings", label: "Readings", value: readingsValue),
            ForecastMetaItem(
                id: "span",
                label: "Observed span",
                value: spanText(from: first.observedAt, to: latest.observedAt)
            ),
            ForecastMetaItem(
                id: "freshness",
                label: "Last read",
                value: freshnessFormat.text(observedAt: latest.observedAt, now: now)
            ),
            ForecastMetaItem(id: "pace", label: "Pace", value: pace),
        ]
    }

    private static func basisPhrase(_ basis: ForecastAverageBasis) -> String {
        switch basis {
        case .periodStart: "since reset"
        case .firstReading: "since first reading"
        }
    }

    private static func spanText(from start: Date, to end: Date) -> String {
        let minutes = max(0, Int(end.timeIntervalSince(start) / 60))
        if minutes < 60 {
            return minutes == 1 ? "1 min" : "\(minutes) min"
        }
        let hours = minutes / 60
        let remainingMinutes = minutes % 60
        if hours < 24 {
            return remainingMinutes == 0 ? "\(hours) hr" : "\(hours) hr \(remainingMinutes) min"
        }
        let days = hours / 24
        let remainingHours = hours % 24
        return remainingHours == 0 ? "\(days) days" : "\(days) days \(remainingHours) hr"
    }

    private static func rateText(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return String(Int(rounded))
        }
        return String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), rounded)
    }

    // MARK: Copy

    private static func verdict(for estimate: ForecastEstimate) -> String {
        if estimate.projectedPercent > 100 {
            return "At this pace, usage would run out before the monthly reset."
        }
        if let range = estimate.range, range.fast > 100 {
            return "At this pace, usage could reach the monthly limit before reset."
        }
        if estimate.projectedPercent >= 85 {
            return "At this pace, usage finishes close to the monthly allowance."
        }
        if estimate.projectedPercent < 5 {
            return "At this pace, usage stays well inside the monthly allowance."
        }
        return "At this pace, usage stays inside the monthly allowance."
    }

    private static func daysRemaining(until reset: Date, now: Date) -> String {
        let days = reset.timeIntervalSince(now) / 86_400
        if days <= 0 { return "Reset passed" }
        if days < 1 { return "Less than a day left" }
        let whole = Int(days.rounded(.down))
        return whole == 1 ? "1 day left" : "\(whole) days left"
    }

    private static let explanations: [ForecastExplanation] = [
        ForecastExplanation(
            id: "uses",
            title: "What it uses",
            body: "Your own monthly meter readings. GoScope takes the average since the monthly reset, or since its first reading, and adds the last 24 hours as a second pace. Requests, tokens, and dollars never enter the forecast."
        ),
        ForecastExplanation(
            id: "range",
            title: "Why it has a range",
            body: "Usage varies from day to day. The slow and fast paces observed this month set the ends of the range, so the projection is a spread rather than a single number."
        ),
        ForecastExplanation(
            id: "limits",
            title: "What it is not",
            body: "Not a guarantee and not a limit date. When the projection reaches 100%, GoScope says usage would run out before the monthly reset; it never predicts which date. The forecast cannot change your allowance."
        ),
    ]

    // MARK: Chart

    private static func chart(
        segment: [MeterReading],
        estimate: ForecastEstimate?,
        now: Date,
        isStale: Bool,
        resetFormat: ResetTimeFormat
    ) -> ForecastChart? {
        guard let first = segment.first, let latest = segment.last else { return nil }
        let startsAt = estimate?.averageBasis.start ?? first.observedAt
        let endsAt = estimate?.resetsAt ?? latest.monthly.resetsAt
        guard endsAt > startsAt else { return nil }

        var values = segment.map { Double($0.monthly.percent) }
        if let estimate {
            values.append(estimate.projectedPercent)
            if let range = estimate.range {
                values.append(range.slow)
                values.append(range.fast)
            }
        }
        let peak = values.max() ?? 100
        let yMax = max(100, Int((peak / 25).rounded(.up)) * 25)

        let observed = segment.map { reading in
            point(
                date: reading.observedAt,
                percent: Double(reading.monthly.percent),
                startsAt: startsAt,
                endsAt: endsAt,
                yMax: yMax
            )
        }
        let projection: [ForecastChartPoint]
        let bandSlow: [ForecastChartPoint]
        let bandFast: [ForecastChartPoint]
        if let estimate, let last = observed.last {
            projection = [
                last,
                point(
                    date: endsAt,
                    percent: estimate.projectedPercent,
                    startsAt: startsAt,
                    endsAt: endsAt,
                    yMax: yMax
                ),
            ]
            if let range = estimate.range {
                bandSlow = [
                    last,
                    point(
                        date: endsAt,
                        percent: range.slow,
                        startsAt: startsAt,
                        endsAt: endsAt,
                        yMax: yMax
                    ),
                ]
                bandFast = [
                    last,
                    point(
                        date: endsAt,
                        percent: range.fast,
                        startsAt: startsAt,
                        endsAt: endsAt,
                        yMax: yMax
                    ),
                ]
            } else {
                bandSlow = []
                bandFast = []
            }
        } else {
            projection = []
            bandSlow = []
            bandFast = []
        }

        let today: ForecastChartMarker?
        if now >= startsAt, now <= endsAt {
            today = ForecastChartMarker(
                x: fraction(of: now, from: startsAt, to: endsAt),
                label: "Today"
            )
        } else {
            today = nil
        }

        var accessibility = isStale ? "Last monthly usage chart. " : "Monthly usage chart. "
        let observedStart = formatDate(
            first.observedAt,
            pattern: "MMM d",
            in: resetFormat.timeZone,
            locale: resetFormat.locale
        )
        let observedEnd = formatDate(
            latest.observedAt,
            pattern: "MMM d",
            in: resetFormat.timeZone,
            locale: resetFormat.locale
        )
        accessibility += "\(segment.count) readings from \(observedStart) to \(observedEnd), "
        accessibility += "\(Int(first.monthly.percent))% to \(Int(latest.monthly.percent))%."
        if let estimate {
            let resetLabel = formatDate(
                endsAt,
                pattern: "MMM d",
                in: resetFormat.timeZone,
                locale: resetFormat.locale
            )
            accessibility += " Projected \(rangeText(for: estimate)) at the reset on \(resetLabel)."
        }
        if today != nil {
            let todayLabel = formatDate(
                now,
                pattern: "MMM d",
                in: resetFormat.timeZone,
                locale: resetFormat.locale
            )
            accessibility += " Today is \(todayLabel)."
        }

        var axisValues = [0, 50, 100]
        if yMax > 100 {
            axisValues.append(yMax)
        }
        let yAxis = axisValues.map { value in
            ForecastAxisLabel(
                id: "\(value)",
                text: "\(value)%",
                fraction: Double(value) / Double(yMax)
            )
        }

        return ForecastChart(
            observed: observed,
            projection: projection,
            projectionLabel: projection.isEmpty ? nil : estimate.map(projectionText(for:)),
            bandSlow: bandSlow,
            bandFast: bandFast,
            today: today,
            reset: ForecastChartMarker(x: 1, label: "Reset"),
            startsAt: startsAt,
            endsAt: endsAt,
            yMax: yMax,
            yAxis: yAxis,
            startsAtLabel: formatDate(
                startsAt,
                pattern: "MMM d",
                in: resetFormat.timeZone,
                locale: resetFormat.locale
            ),
            accessibilityLabel: accessibility
        )
    }

    private static func point(
        date: Date,
        percent: Double,
        startsAt: Date,
        endsAt: Date,
        yMax: Int
    ) -> ForecastChartPoint {
        ForecastChartPoint(
            date: date,
            percent: percent,
            x: fraction(of: date, from: startsAt, to: endsAt),
            y: min(max(percent / Double(yMax), 0), 1)
        )
    }

    private static func fraction(of date: Date, from start: Date, to end: Date) -> Double {
        let span = end.timeIntervalSince(start)
        guard span > 0 else { return 0 }
        return min(max(date.timeIntervalSince(start) / span, 0), 1)
    }

    private static func rangeText(for estimate: ForecastEstimate) -> String {
        if let range = estimate.range, let text = range.glanceText {
            return text
        }
        return projectionText(for: estimate)
    }

    private static func projectionText(for estimate: ForecastEstimate) -> String {
        estimate.projectedPercent > 100
            ? "100%+"
            : ForecastPercent.rounded(estimate.projectedPercent).text
    }

    // MARK: Reading helpers

    private static func merged(readings: [MeterReading], reading: MeterReading?) -> [MeterReading] {
        var merged = readings
        if let reading, !merged.contains(where: { $0.observedAt == reading.observedAt }) {
            merged.append(reading)
        }
        return merged.sorted { $0.observedAt < $1.observedAt }
    }

    private static func segment(of readings: [MeterReading], resetsAt: Date) -> [MeterReading] {
        readings.filter { $0.monthly.resetsAt == resetsAt }
    }

    private static func currentSegment(of readings: [MeterReading]) -> [MeterReading] {
        guard let latest = readings.last else { return [] }
        return segment(of: readings, resetsAt: latest.monthly.resetsAt)
    }

    private static func formatDate(
        _ date: Date,
        pattern: String,
        in timeZone: TimeZone,
        locale: Locale
    ) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}
