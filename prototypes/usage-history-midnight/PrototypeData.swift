// PROTOTYPE — representative usage data shaped like HistoryPresentation.
// Values are deterministic mock data; no store, network, or SwiftData.

import Foundation

enum MockAvailability {
    case recorded
    case noRecords
    case notCovered
}

struct MockModel: Identifiable, Equatable {
    let name: String
    let tokens: Int
    let isFree: Bool

    var id: String { name }
}

struct MockDay: Identifiable, Equatable {
    let date: Date
    let availability: MockAvailability
    let requests: Int?
    let inputTokens: Int
    let outputTokens: Int
    let cacheTokens: Int
    let costUSD: Double
    let models: [MockModel]
    let isToday: Bool

    var id: Date { date }
    var isRecorded: Bool { availability == .recorded }
    var totalTokens: Int { inputTokens + outputTokens + cacheTokens }
    var isPartial: Bool { isToday && isRecorded }
}

struct MockTotals {
    let requests: Int
    let totalTokens: Int
    let inputTokens: Int
    let outputTokens: Int
    let cacheTokens: Int
    let costUSD: Double
    let recordedDays: Int
    let rangeDays: Int
    let uncoveredDays: Int
    let missingDays: Int
}

struct MockUsage {
    let allDays: [MockDay]
    let lastExportText = "History updated 2 min ago"
    let localDayNote = "Days are local. OpenCode reports by UTC day, so a day can include a little of its neighbor."

    var defaultSelectedDate: Date? {
        allDays.last(where: \.isRecorded)?.date
    }

    func days(in range: PrototypeRange) -> [MockDay] {
        Array(allDays.suffix(range.days))
    }

    func totals(in range: PrototypeRange) -> MockTotals {
        let days = days(in: range)
        let recorded = days.filter(\.isRecorded)
        return MockTotals(
            requests: recorded.reduce(0) { $0 + ($1.requests ?? 0) },
            totalTokens: recorded.reduce(0) { $0 + $1.totalTokens },
            inputTokens: recorded.reduce(0) { $0 + $1.inputTokens },
            outputTokens: recorded.reduce(0) { $0 + $1.outputTokens },
            cacheTokens: recorded.reduce(0) { $0 + $1.cacheTokens },
            costUSD: recorded.reduce(0) { $0 + $1.costUSD },
            recordedDays: recorded.count,
            rangeDays: range.days,
            uncoveredDays: days.filter { $0.availability == .notCovered }.count,
            missingDays: days.filter { $0.availability == .noRecords }.count
        )
    }

    func gapsNote(in range: PrototypeRange) -> String {
        let totals = totals(in: range)
        var parts: [String] = []
        if totals.uncoveredDays > 0 {
            parts.append(
                totals.uncoveredDays == 1
                    ? "1 day predates the export’s thirty-day window."
                    : "\(totals.uncoveredDays) days predate the export’s thirty-day window."
            )
        }
        if totals.missingDays > 0 {
            parts.append(
                totals.missingDays == 1
                    ? "1 day has no records."
                    : "\(totals.missingDays) days have no records."
            )
        }
        return parts.joined(separator: " ")
    }

    func coverageLine(in range: PrototypeRange) -> String {
        let totals = totals(in: range)
        let today = days(in: range).last
        let tail = today?.availability == .recorded
            ? "including today so far"
            : "today not included"
        return "\(totals.recordedDays) days with records, \(tail)"
    }

    func selectedDay(_ date: Date?, in range: PrototypeRange) -> MockDay? {
        let days = days(in: range)
        if let date, let exact = days.first(where: { $0.date == date }) {
            return exact
        }
        return days.last(where: \.isRecorded) ?? days.last
    }

    func note(for day: MockDay?) -> String? {
        guard let day else { return nil }
        switch day.availability {
        case .recorded: return nil
        case .noRecords: return "No records in the export for this day."
        case .notCovered: return "This day predates the export’s thirty-day window."
        }
    }

    func otherTokens(in day: MockDay) -> Int {
        let shown = day.models.prefix(3).reduce(0) { $0 + $1.tokens }
        return max(0, day.totalTokens - shown)
    }

    func otherShare(in day: MockDay) -> Double {
        guard day.totalTokens > 0 else { return 0 }
        return Double(otherTokens(in: day)) / Double(day.totalTokens)
    }

    func share(of model: MockModel, in day: MockDay) -> Double {
        guard day.totalTokens > 0 else { return 0 }
        return Double(model.tokens) / Double(day.totalTokens)
    }
}

enum PrototypeRange: Int, CaseIterable, Identifiable {
    case sevenDays = 7
    case thirtyDays = 30

    var id: Int { rawValue }
    var days: Int { rawValue }

    var label: String {
        switch self {
        case .sevenDays: "7 days"
        case .thirtyDays: "30 days"
        }
    }
}

enum MockUsageFactory {
    static let usage: MockUsage = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let today = calendar.startOfDay(for: Date())

        // Requests by age: oldest first. This export covers the full thirty-day
        // window, with one missing day, so the chart reads like a real export.
        let requestsByAge: [Int] = [
            780, 920, 860, 1120, 1240, 1080, 960, 1320, 1480, 1360,
            1540, 1680, 1420, 1600, 1780, 1560, 0, 1820, 1960, 2040,
            2588, 1880, 2120, 1740, 2240, 2360, 1980, 2280, 2160, 780,
        ]

        let modelNames = [
            ("Claude Sonnet 4.5", false, 1.45),
            ("GPT-5.2 Codex", false, 0.95),
            ("Gemini 3 Pro", false, 0.65),
            ("Claude Opus 4.1", false, 4.20),
            ("Qwen3 Coder", true, 0.0),
        ]
        let shareTable: [[Double]] = [
            [0.43, 0.24, 0.15, 0.10, 0.08],
            [0.46, 0.22, 0.14, 0.10, 0.08],
            [0.48, 0.21, 0.13, 0.10, 0.08],
            [0.41, 0.26, 0.15, 0.10, 0.08],
            [0.45, 0.23, 0.14, 0.10, 0.08],
            [0.47, 0.22, 0.13, 0.10, 0.08],
            [0.44, 0.24, 0.15, 0.09, 0.08],
            [0.42, 0.25, 0.16, 0.10, 0.07],
            [0.46, 0.22, 0.14, 0.10, 0.08],
            [0.49, 0.20, 0.13, 0.10, 0.08],
            [0.43, 0.24, 0.15, 0.10, 0.08],
            [0.45, 0.23, 0.14, 0.10, 0.08],
        ]

        var days: [MockDay] = []
        for age in 0..<30 {
            let date = calendar.date(byAdding: .day, value: -(29 - age), to: today) ?? today
            let requests = requestsByAge[age]
            let availability: MockAvailability = requests == 0 ? .noRecords : .recorded
            let tokenTotal: Int = {
                if age == 29 { return 11_800_000 }
                return requests * 7_000
            }()

            let input = Int(Double(tokenTotal) * 0.17)
            let output = Int(Double(tokenTotal) * 0.07)
            let cache = max(0, tokenTotal - input - output)

            let shares = shareTable[age % shareTable.count]
            var models: [MockModel] = []
            var cost = 0.0
            for (index, model) in modelNames.enumerated() {
                let tokens = Int(Double(tokenTotal) * shares[index])
                models.append(
                    MockModel(name: model.0, tokens: tokens, isFree: model.1)
                )
                cost += Double(tokens) / 1_000_000 * model.2
            }
            models.sort { $0.tokens > $1.tokens }

            days.append(
                MockDay(
                    date: date,
                    availability: availability,
                    requests: availability == .recorded ? requests : nil,
                    inputTokens: availability == .recorded ? input : 0,
                    outputTokens: availability == .recorded ? output : 0,
                    cacheTokens: availability == .recorded ? cache : 0,
                    costUSD: availability == .recorded ? cost : 0,
                    models: availability == .recorded ? models : [],
                    isToday: age == 29
                )
            )
        }

        return MockUsage(allDays: days)
    }()
}
