import Foundation

/// How often the export refreshes and when its freshness turns stale.
public enum ExportCadence {
    public static let interval: TimeInterval = 30 * 60
    public static let tolerance: TimeInterval = 5 * 60
    public static let staleAfter: TimeInterval = 2 * 60 * 60
}

/// Why the most recent export attempt failed. A failure never deletes records.
public enum ExportFailure: Equatable, Sendable {
    case unauthorized
    case forbidden
    case rateLimited(retryAt: Date?)
    case unreachable
    case unusableResponse
}

/// The usage window retained on disk. Records with a UTC day older than the
/// start of the UTC day twenty-nine days ago are pruned.
public enum UsageRetention {
    public static let days = 30

    public static func cutoff(now: Date, timeZone: TimeZone = TimeZone(secondsFromGMT: 0)!) -> Date {
        let utcStart = startOfUTCDay(now)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(byAdding: .day, value: -(days - 1), to: utcStart) ?? utcStart
    }

    public static func startOfUTCDay(_ date: Date) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.startOfDay(for: date)
    }

    /// The inclusive UTC-day range an export fetched at `date` replaces.
    public static func fetchedRange(now: Date) -> ClosedRange<Date> {
        let end = startOfUTCDay(now)
        let start = cutoff(now: now)
        return start...end
    }
}

public enum HistoryRange: Int, CaseIterable, Identifiable, Sendable {
    case sevenDays = 7
    case thirtyDays = 30

    public var id: Int { rawValue }
    public var days: Int { rawValue }

    public var label: String {
        switch self {
        case .sevenDays: "7 days"
        case .thirtyDays: "30 days"
        }
    }
}

public enum HistoryDayAvailability: Equatable, Sendable {
    /// The export has records for this local day.
    case recorded
    /// The export covers this day but has no records for it.
    case noRecords
    /// The local day maps to a UTC day before the export's thirty-day window.
    case notCovered
    /// Today, but the latest successful export predates today's UTC day.
    case notExported
}

public struct HistoryMetrics: Equatable, Sendable {
    public let requests: Int
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheTokens: Int
    public let totalTokens: Int
    public let costUSD: Double

    public init(records: [UsageRecord]) {
        requests = records.reduce(0) { $0 + $1.requests }
        inputTokens = records.reduce(0) { $0 + $1.inputTokens }
        outputTokens = records.reduce(0) { $0 + $1.outputTokens }
        cacheTokens = records.reduce(0) { $0 + $1.cacheTokens }
        totalTokens = records.reduce(0) { $0 + $1.totalTokens }
        costUSD = records.reduce(0) { $0 + $1.listCostUSD }
    }
}

public struct HistoryModelSummary: Equatable, Sendable, Identifiable {
    public let provider: String
    public let model: String
    public let requests: Int
    public let tokens: Int
    public let costUSD: Double
    public let isFree: Bool

    public var id: String { "\(provider)/\(model)" }

    public var name: String { model }
}

public struct HistoryDay: Equatable, Sendable, Identifiable {
    public let date: Date
    public let availability: HistoryDayAvailability
    public let isToday: Bool
    public let metrics: HistoryMetrics?
    public let models: [HistoryModelSummary]

    public var id: Date { date }

    public var isGap: Bool { availability != .recorded }

    public var isPartial: Bool {
        isToday && availability == .recorded
    }
}

public struct HistoryTotals: Equatable, Sendable {
    public let recordedDays: Int
    public let rangeDays: Int
    public let requests: Int
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheTokens: Int
    public let totalTokens: Int
    public let costUSD: Double
}

public struct HistoryChartPoint: Equatable, Sendable, Identifiable {
    public let date: Date
    public let value: Int?
    public let availability: HistoryDayAvailability
    public let isToday: Bool

    public var id: Date { date }
    public var isGap: Bool { availability != .recorded }
}

public struct HistoryPeak: Equatable, Sendable {
    public let date: Date
    public let value: Int
}

public struct HistoryChart: Equatable, Sendable {
    public let title: String
    public let points: [HistoryChartPoint]
    public let peak: HistoryPeak?
}

public struct HistoryNotice: Equatable, Sendable {
    public let title: String
    public let detail: String
    public let tone: WarningTone
    public let retryText: String?
}

public enum HistoryStatus: Equatable, Sendable {
    case waitingForFirstExport
    case fresh(lastSuccess: Date)
    case stale(lastSuccess: Date)
    case rateLimited(lastSuccess: Date?, retryAt: Date?)
    case unauthorized(lastSuccess: Date?)
    case forbidden(lastSuccess: Date?)
    case unavailable(lastSuccess: Date?)

    /// True when automatic export retries have stopped: a rate limit, a rejected
    /// key, or a missing permission. A transient outage keeps retrying on the
    /// next cadence and is not paused.
    public var isPaused: Bool {
        switch self {
        case .rateLimited, .unauthorized, .forbidden: true
        case .waitingForFirstExport, .fresh, .stale, .unavailable: false
        }
    }

    /// True when the last export attempt failed. Settings uses this to warn and
    /// offer a manual retry, including for a transient outage.
    public var isFailure: Bool {
        switch self {
        case .rateLimited, .unauthorized, .forbidden, .unavailable: true
        case .waitingForFirstExport, .fresh, .stale: false
        }
    }
}

/// What the History page's single refresh control should say and do. Derived in
/// Core so the view does not repeat export-policy switches.
public struct HistoryRefreshControl: Equatable, Sendable {
    public enum Action: Equatable, Sendable {
        case refreshExport
        case checkAgain
    }

    public let title: String
    public let help: String
    public let action: Action?
    /// Whether the header should show the title beside the icon. The default
    /// refresh action is icon-only; retries and in-flight refreshes keep words.
    public let showsTitle: Bool

    public var isEnabled: Bool { action != nil }

    public static func derive(
        status: HistoryStatus,
        isRefreshing: Bool,
        now: Date
    ) -> HistoryRefreshControl {
        if isRefreshing {
            return HistoryRefreshControl(
                title: "Refreshing…",
                help: "Fetching the latest OpenCode usage export",
                action: nil,
                showsTitle: true
            )
        }

        switch status {
        case .unauthorized, .forbidden:
            return HistoryRefreshControl(
                title: "Check Again",
                help: "Check again after updating the key or its permissions",
                action: .checkAgain,
                showsTitle: true
            )
        case .rateLimited(_, let retryAt):
            if let retryAt, retryAt > now {
                return HistoryRefreshControl(
                    title: "Refresh history",
                    help: "OpenCode is rate-limiting the export; retry after the listed time",
                    action: nil,
                    showsTitle: false
                )
            }
            return HistoryRefreshControl(
                title: "Refresh history",
                help: "Fetch the latest OpenCode usage export",
                action: .refreshExport,
                showsTitle: false
            )
        case .waitingForFirstExport, .fresh, .stale, .unavailable:
            return HistoryRefreshControl(
                title: "Refresh history",
                help: "Fetch the latest OpenCode usage export",
                action: .refreshExport,
                showsTitle: false
            )
        }
    }
}

/// Everything the History page draws, derived from stored records and the
/// export's freshness. Mapping to local days happens here at render time and is
/// never stored.
public struct HistoryPresentation: Equatable, Sendable {
    public let range: HistoryRange
    public let days: [HistoryDay]
    public let totals: HistoryTotals
    public let requestsChart: HistoryChart
    public let tokensChart: HistoryChart
    public let selectedDay: HistoryDay?
    public let coverageLine: String
    public let gapsNote: String?
    public let freshnessText: String?
    public let notice: HistoryNotice?
    public let localDayNote: String
    public let hasSuccessfulExport: Bool
    public let isEmpty: Bool
    public let status: HistoryStatus

    public static let localDayCopy = "Days are local. OpenCode reports by UTC day, so a day can include a little of its neighbor."

    public static func exportFreshnessText(
        lastExportAt: Date?,
        now: Date,
        timeZone: TimeZone = .current,
        locale: Locale = .current
    ) -> String? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return exportFreshnessText(
            lastExportAt: lastExportAt,
            now: now,
            calendar: calendar,
            locale: locale
        )
    }

    private static func exportFreshnessText(
        lastExportAt: Date?,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> String? {
        guard let lastExportAt else { return nil }
        let fresh = FreshnessFormat(timeZone: calendar.timeZone, locale: locale)
        let text = fresh.text(observedAt: lastExportAt, now: now)
        return text.hasPrefix("Updated ")
            ? "History updated " + text.dropFirst("Updated ".count)
            : "History · \(text)"
    }

    public static func derive(
        records: [UsageRecord],
        range: HistoryRange,
        now: Date,
        lastExportAt: Date?,
        failure: ExportFailure?,
        timeZone: TimeZone = .current,
        locale: Locale = .current
    ) -> HistoryPresentation {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let today = calendar.startOfDay(for: now)
        let dayDates = (0..<range.days).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }

        let recordsByLocalDay = Dictionary(grouping: records) { record in
            localDay(forUTCStart: record.utcDay, calendar: calendar)
        }

        let exportedToday = lastExportAt.map {
            UsageRetention.startOfUTCDay($0) >= UsageRetention.startOfUTCDay(now)
        } ?? false
        let coverageStart = lastExportAt.map {
            UsageRetention.startOfUTCDay($0).addingTimeInterval(
                -Double(UsageRetention.days - 1) * 24 * 60 * 60
            )
        }

        let days = dayDates.map { date in
            let dayRecords = recordsByLocalDay[date] ?? []
            let isToday = calendar.isDate(date, inSameDayAs: today)
            let availability: HistoryDayAvailability
            if !dayRecords.isEmpty {
                availability = .recorded
            } else if isToday && !exportedToday {
                availability = .notExported
            } else if let coverageStart,
                      UsageRetention.startOfUTCDay(date) < coverageStart {
                availability = .notCovered
            } else {
                availability = .noRecords
            }

            return HistoryDay(
                date: date,
                availability: availability,
                isToday: isToday,
                metrics: dayRecords.isEmpty ? nil : HistoryMetrics(records: dayRecords),
                models: modelSummaries(from: dayRecords)
            )
        }

        let recordedDays = days.filter { $0.metrics != nil }
        let allMetrics = recordedDays.compactMap(\.metrics)
        let totals = HistoryTotals(
            recordedDays: recordedDays.count,
            rangeDays: range.days,
            requests: allMetrics.reduce(0) { $0 + $1.requests },
            inputTokens: allMetrics.reduce(0) { $0 + $1.inputTokens },
            outputTokens: allMetrics.reduce(0) { $0 + $1.outputTokens },
            cacheTokens: allMetrics.reduce(0) { $0 + $1.cacheTokens },
            totalTokens: allMetrics.reduce(0) { $0 + $1.totalTokens },
            costUSD: allMetrics.reduce(0) { $0 + $1.costUSD }
        )

        let notices = noticeParts(
            lastExportAt: lastExportAt,
            failure: failure,
            now: now,
            calendar: calendar,
            locale: locale
        )

        let missingDays = days.filter {
            $0.availability == .noRecords && !$0.isToday
        }.count
        let uncoveredDays = days.filter { $0.availability == .notCovered }.count
        let todayNotExported = days.contains {
            $0.isToday && $0.availability == .notExported
        }
        var gapParts: [String] = []
        if uncoveredDays > 0 {
            gapParts.append(
                uncoveredDays == 1
                    ? "1 day predates the export’s thirty-day window (dotted mark)."
                    : "\(uncoveredDays) days predate the export’s thirty-day window (dotted mark)."
            )
        }
        if missingDays > 0 {
            gapParts.append(
                missingDays == 1
                    ? "1 day has no records (hollow mark)."
                    : "\(missingDays) days have no records (hollow mark)."
            )
        }
        if todayNotExported {
            gapParts.append("Today hasn’t been exported yet (hollow mark).")
        }

        let selected = days.last(where: { $0.metrics != nil })
            ?? days.first(where: \.isToday)
            ?? days.last

        let status = status(lastExportAt: lastExportAt, failure: failure, now: now)

        return HistoryPresentation(
            range: range,
            days: days,
            totals: totals,
            requestsChart: chart(title: "Requests", days: days, value: { $0.metrics?.requests }),
            tokensChart: chart(title: "Tokens", days: days, value: { $0.metrics?.totalTokens }),
            selectedDay: selected,
            coverageLine: coverageLine(range: range, totals: totals, days: days),
            gapsNote: gapParts.isEmpty ? nil : gapParts.joined(separator: " "),
            freshnessText: notices.freshness,
            notice: notices.notice,
            localDayNote: localDayCopy,
            hasSuccessfulExport: lastExportAt != nil,
            isEmpty: recordedDays.isEmpty,
            status: status
        )
    }

    private init(
        range: HistoryRange,
        days: [HistoryDay],
        totals: HistoryTotals,
        requestsChart: HistoryChart,
        tokensChart: HistoryChart,
        selectedDay: HistoryDay?,
        coverageLine: String,
        gapsNote: String?,
        freshnessText: String?,
        notice: HistoryNotice?,
        localDayNote: String,
        hasSuccessfulExport: Bool,
        isEmpty: Bool,
        status: HistoryStatus
    ) {
        self.range = range
        self.days = days
        self.totals = totals
        self.requestsChart = requestsChart
        self.tokensChart = tokensChart
        self.selectedDay = selectedDay
        self.coverageLine = coverageLine
        self.gapsNote = gapsNote
        self.freshnessText = freshnessText
        self.notice = notice
        self.localDayNote = localDayNote
        self.hasSuccessfulExport = hasSuccessfulExport
        self.isEmpty = isEmpty
        self.status = status
    }

    // MARK: Day details

    public func note(for day: HistoryDay) -> String? {
        switch day.availability {
        case .recorded:
            return nil
        case .noRecords:
            return "No records in the export for this day."
        case .notCovered:
            return "This day predates the export’s thirty-day window."
        case .notExported:
            return "Today’s export has not run yet. Showing the last successful export."
        }
    }

    public func share(of model: HistoryModelSummary, in day: HistoryDay) -> Double {
        guard let total = day.metrics?.totalTokens, total > 0 else { return 0 }
        return Double(model.tokens) / Double(total)
    }

    public func otherModelsTokens(in day: HistoryDay) -> Int {
        guard let metrics = day.metrics else { return 0 }
        let shown = day.models.prefix(3).reduce(0) { $0 + $1.tokens }
        return max(0, metrics.totalTokens - shown)
    }

    public func otherModelsShare(in day: HistoryDay) -> Double {
        guard let total = day.metrics?.totalTokens, total > 0 else { return 0 }
        return Double(otherModelsTokens(in: day)) / Double(total)
    }

    // MARK: Derivation helpers

    private static func localDay(forUTCStart day: Date, calendar: Calendar) -> Date {
        let midpoint = day.addingTimeInterval(12 * 60 * 60)
        return calendar.startOfDay(for: midpoint)
    }

    private static func modelSummaries(from records: [UsageRecord]) -> [HistoryModelSummary] {
        struct Group {
            var requests = 0
            var tokens = 0
            var cost = 0.0
            var allFree = true
        }

        var groups: [String: Group] = [:]
        var providers: [String: String] = [:]
        for record in records {
            var group = groups[record.model] ?? Group()
            group.requests += record.requests
            group.tokens += record.totalTokens
            group.cost += record.listCostUSD
            group.allFree = group.allFree && record.isFree
            groups[record.model] = group
            // Keep a stable provider for display when one model appears twice.
            if providers[record.model] == nil {
                providers[record.model] = record.provider
            }
        }

        return groups.map { model, group in
            HistoryModelSummary(
                provider: providers[model] ?? "",
                model: model,
                requests: group.requests,
                tokens: group.tokens,
                costUSD: group.cost,
                isFree: group.allFree
            )
        }
        .sorted { lhs, rhs in
            if lhs.tokens != rhs.tokens { return lhs.tokens > rhs.tokens }
            if lhs.requests != rhs.requests { return lhs.requests > rhs.requests }
            return lhs.model < rhs.model
        }
    }

    private static func chart(
        title: String,
        days: [HistoryDay],
        value: (HistoryDay) -> Int?
    ) -> HistoryChart {
        let points = days.map { day in
            HistoryChartPoint(
                date: day.date,
                value: day.metrics.flatMap { _ in value(day) },
                availability: day.availability,
                isToday: day.isToday
            )
        }

        var peak: HistoryPeak?
        for point in points {
            guard let value = point.value else { continue }
            if value > (peak?.value ?? 0) {
                peak = HistoryPeak(date: point.date, value: value)
            }
        }

        return HistoryChart(title: title, points: points, peak: peak)
    }

    private static func coverageLine(
        range: HistoryRange,
        totals: HistoryTotals,
        days: [HistoryDay]
    ) -> String {
        let today = days.first(where: \.isToday)
        let tail: String
        if today?.availability == .recorded {
            tail = "including today so far"
        } else if today?.availability == .notExported {
            tail = "today not included"
        } else {
            tail = "today has no records"
        }
        return "\(totals.recordedDays) days with records, \(tail)"
    }

    public static func status(
        lastExportAt: Date?,
        failure: ExportFailure?,
        now: Date
    ) -> HistoryStatus {
        switch failure {
        case .rateLimited(let retryAt):
            return .rateLimited(lastSuccess: lastExportAt, retryAt: retryAt)
        case .unauthorized:
            return .unauthorized(lastSuccess: lastExportAt)
        case .forbidden:
            return .forbidden(lastSuccess: lastExportAt)
        case .unreachable, .unusableResponse:
            return .unavailable(lastSuccess: lastExportAt)
        case nil:
            break
        }

        guard let lastExportAt else { return .waitingForFirstExport }
        if now.timeIntervalSince(lastExportAt) >= ExportCadence.staleAfter {
            return .stale(lastSuccess: lastExportAt)
        }
        return .fresh(lastSuccess: lastExportAt)
    }

    private static func noticeParts(
        lastExportAt: Date?,
        failure: ExportFailure?,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> (notice: HistoryNotice?, freshness: String?) {
        let freshness = exportFreshnessText(
            lastExportAt: lastExportAt,
            now: now,
            calendar: calendar,
            locale: locale
        )

        let lastSuccessText = lastExportAt.map {
            lastExportDescription($0, now: now, calendar: calendar, locale: locale)
        }

        switch failure {
        case .rateLimited(let retryAt):
            let detail = lastSuccessText.map {
                "Showing the last successful export from \($0). The meter keeps working."
            } ?? "The first export is paused. The meter keeps working."
            return (
                HistoryNotice(
                    title: "OpenCode is rate-limiting the export",
                    detail: detail,
                    tone: .amber,
                    retryText: retryDescription(retryAt: retryAt, now: now)
                ),
                freshness
            )
        case .unauthorized:
            return (
                HistoryNotice(
                    title: "OpenCode rejected this key",
                    detail: lastSuccessText.map {
                        "Create a new Read only key in the OpenCode Console, then paste it into GoScope Settings. Stored history from \($0) is still readable."
                    } ?? "Create a new Read only key in the OpenCode Console, then paste it into GoScope Settings. Nothing is deleted.",
                    tone: .red,
                    retryText: nil
                ),
                freshness
            )
        case .forbidden:
            return (
                HistoryNotice(
                    title: "History can’t update right now",
                    detail: lastSuccessText.map {
                        "The usage export needs a key with Usage › Read. Stored history from \($0) is still readable."
                    } ?? "The usage export needs a key with Usage › Read. Your meter and forecast are unaffected.",
                    tone: .amber,
                    retryText: nil
                ),
                freshness
            )
        case .unreachable:
            return (
                HistoryNotice(
                    title: "You’re offline",
                    detail: lastSuccessText.map {
                        "Showing the last successful export from \($0)."
                    } ?? "The first export will run when you’re back online.",
                    tone: .grey,
                    retryText: nil
                ),
                freshness
            )
        case .unusableResponse:
            return (
                HistoryNotice(
                    title: "Usage export is temporarily unavailable",
                    detail: lastSuccessText.map {
                        "Showing the last successful export from \($0)."
                    } ?? "The first export will retry on the next cadence.",
                    tone: .amber,
                    retryText: nil
                ),
                freshness
            )
        case nil:
            return (nil, freshness)
        }
    }

    public static func retryDescription(retryAt: Date?, now: Date) -> String {
        guard let retryAt else { return "Retry on the next cadence." }
        let seconds = max(0, retryAt.timeIntervalSince(now))
        if seconds < 60 { return "Retry in less than a minute." }
        let minutes = Int((seconds / 60).rounded(.up))
        return minutes == 1 ? "Retry in 1 minute." : "Retry in \(minutes) minutes."
    }

    public static func lastExportDescription(
        _ date: Date,
        now: Date,
        calendar: Calendar,
        locale: Locale
    ) -> String {
        let timeFormatter = DateFormatter()
        timeFormatter.locale = locale
        timeFormatter.timeZone = calendar.timeZone
        timeFormatter.dateFormat = "HH:mm"
        let time = timeFormatter.string(from: date)

        if calendar.isDate(date, inSameDayAs: now) {
            return "today, \(time)"
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "yesterday, \(time)"
        }

        timeFormatter.dateFormat = "MMM d"
        let day = timeFormatter.string(from: date)
        return "\(day), \(time)"
    }
}
