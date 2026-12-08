// PROTOTYPE — deterministic mock model usage shaped like the real export.
// No store, network, catalog fetch, or persistence.

import Foundation

enum PrototypeRange: String, CaseIterable, Identifiable {
    case sevenDays
    case thirtyDays

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sevenDays: "7 days"
        case .thirtyDays: "30 days"
        }
    }

    var dayCount: Int {
        switch self {
        case .sevenDays: 7
        case .thirtyDays: 30
        }
    }
}

enum ModelGrouping: String, CaseIterable, Identifiable {
    case none
    case family
    case freePaid

    var id: String { rawValue }

    var label: String {
        switch self {
        case .none: "No grouping"
        case .family: "Group by family"
        case .freePaid: "Group by free / paid"
        }
    }
}

struct UsageDay: Identifiable {
    let date: Date
    let isRecorded: Bool
    let isToday: Bool

    var id: Date { date }
}

struct ModelDay: Identifiable {
    let date: Date
    let requests: Int
    let tokens: Int
    let inputTokens: Int
    let outputTokens: Int
    let listPrice: Double?
    let isRecorded: Bool
    let isToday: Bool

    var id: Date { date }
}

struct ModelCatalog {
    let context: Int?
    let inputPrice: Double?
    let outputPrice: Double?

    var isAvailable: Bool {
        context != nil || inputPrice != nil || outputPrice != nil
    }
}

struct PrototypeModel: Identifiable {
    let id: String
    let name: String
    let family: String
    let isFree: Bool
    let catalog: ModelCatalog
    let days: [ModelDay]
}

struct ModelRow: Identifiable {
    let model: PrototypeModel
    let requests: Int
    let tokens: Int
    let inputTokens: Int
    let outputTokens: Int
    let listPrice: Double?
    let share: Double
    let activeDays: Int
    let trend: [ModelDay]

    var id: String { model.id }
    var name: String { model.name }
    var family: String { model.family }
    var isFree: Bool { model.isFree }
    var catalog: ModelCatalog { model.catalog }

    var tokensText: String { Num.compact(tokens) }
    var requestsText: String { Num.integer(requests) }
    var shareText: String { Num.percent(share) }
    var listPriceText: String {
        guard let listPrice else { return "—" }
        return Num.money(listPrice)
    }
    var catalogAvailable: Bool { catalog.isAvailable }
}

struct ModelGroup: Identifiable {
    let title: String?
    let rows: [ModelRow]

    var id: String { title ?? "all" }
}

struct ModelUsage {
    let days: [UsageDay]
    let models: [PrototypeModel]

    func rangeDays(_ range: PrototypeRange) -> [UsageDay] {
        Array(days.suffix(range.dayCount))
    }

    func totalTokens(in range: PrototypeRange) -> Int {
        sumModels(in: range) { $0.tokens }
    }

    func totalRequests(in range: PrototypeRange) -> Int {
        sumModels(in: range) { $0.requests }
    }

    func totalListPrice(in range: PrototypeRange) -> Double? {
        let values = rows(in: range).compactMap(\.listPrice)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +)
    }

    func missingDays(in range: PrototypeRange) -> Int {
        rangeDays(range).filter { !$0.isRecorded }.count
    }

    func topThreeShare(in range: PrototypeRange) -> Double {
        let total = totalTokens(in: range)
        guard total > 0 else { return 0 }
        let top = models
            .map { model in
                model.days.suffix(range.dayCount).reduce(0) { $0 + $1.tokens }
            }
            .sorted(by: >)
            .prefix(3)
            .reduce(0, +)
        return Double(top) / Double(total)
    }

    var families: [String] {
        Array(Set(models.map(\.family))).sorted()
    }

    func rows(
        in range: PrototypeRange,
        query: String,
        family: String?,
        freeOnly: Bool
    ) -> [ModelRow] {
        let allRows = rows(in: range)
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return allRows.filter { row in
            if freeOnly && !row.isFree { return false }
            if let family, row.family != family { return false }
            if !needle.isEmpty {
                let haystack = "\(row.name) \(row.id) \(row.family)".lowercased()
                if !haystack.contains(needle) { return false }
            }
            return true
        }
    }

    func groups(
        in range: PrototypeRange,
        query: String,
        family: String?,
        freeOnly: Bool,
        grouping: ModelGrouping
    ) -> [ModelGroup] {
        let filtered = rows(in: range, query: query, family: family, freeOnly: freeOnly)

        switch grouping {
        case .none:
            return [ModelGroup(title: nil, rows: filtered)]

        case .family:
            let grouped = Dictionary(grouping: filtered, by: \.family)
            return grouped
                .map { family, rows in
                    ModelGroup(
                        title: family,
                        rows: rows.sorted { $0.tokens > $1.tokens }
                    )
                }
                .sorted { lhs, rhs in
                    let left = lhs.rows.reduce(0) { $0 + $1.tokens }
                    let right = rhs.rows.reduce(0) { $0 + $1.tokens }
                    if left == right { return (lhs.title ?? "") < (rhs.title ?? "") }
                    return left > right
                }

        case .freePaid:
            return [
                ModelGroup(
                    title: "Paid models",
                    rows: filtered.filter { !$0.isFree }.sorted { $0.tokens > $1.tokens }
                ),
                ModelGroup(
                    title: "Free models",
                    rows: filtered.filter(\.isFree).sorted { $0.tokens > $1.tokens }
                ),
            ].filter { !$0.rows.isEmpty }
        }
    }

    private func sumModels(in range: PrototypeRange, value: (ModelRow) -> Int) -> Int {
        rows(in: range).reduce(0) { $0 + value($1) }
    }

    private func rows(in range: PrototypeRange) -> [ModelRow] {
        let total = models.reduce(0) { partial, model in
            partial + model.days.suffix(range.dayCount).reduce(0) { $0 + $1.tokens }
        }
        let rangeDates = Set(rangeDays(range).map(\.date))

        return models.map { model in
            let days = model.days.filter { rangeDates.contains($0.date) }
            let requests = days.reduce(0) { $0 + $1.requests }
            let tokens = days.reduce(0) { $0 + $1.tokens }
            let inputTokens = days.reduce(0) { $0 + $1.inputTokens }
            let outputTokens = days.reduce(0) { $0 + $1.outputTokens }
            let prices = days.compactMap(\.listPrice)
            let price = prices.isEmpty ? nil : prices.reduce(0, +)
            let active = days.filter { $0.isRecorded && $0.tokens > 0 }.count
            let share = total > 0 ? Double(tokens) / Double(total) : 0

            return ModelRow(
                model: model,
                requests: requests,
                tokens: tokens,
                inputTokens: inputTokens,
                outputTokens: outputTokens,
                listPrice: price,
                share: share,
                activeDays: active,
                trend: Array(model.days.suffix(14))
            )
        }
        .sorted { lhs, rhs in
            if lhs.tokens == rhs.tokens { return lhs.name < rhs.name }
            return lhs.tokens > rhs.tokens
        }
    }
}

extension Num {
    static func context(_ value: Int?) -> String {
        guard let value else { return "Not in catalog" }
        if value >= 1_000_000 {
            let millions = Double(value) / 1_000_000
            return millions == millions.rounded()
                ? String(format: "%.0fM", millions)
                : String(format: "%.2fM", millions)
        }
        return "\(value / 1_000)K"
    }

    static func perMillion(_ value: Double?) -> String {
        guard let value else { return "Not in catalog" }
        return String(format: "$%.2f / 1M", value)
    }

    static func price(_ value: Double?) -> String {
        guard let value else { return "—" }
        return money(value)
    }
}

enum MockModels {
    static let usage = make()

    private struct Seed {
        let id: String
        let name: String
        let family: String
        let requests: Int
        let tokens: Int
        let inputShare: Double
        let context: Int?
        let inputPrice: Double?
        let outputPrice: Double?
        let isFree: Bool
    }

    private static let dayFactors: [Double] = [
        0.62, 0.74, 0.81, 0.66, 0.92, 1.08, 1.02, 0.71, 0.83, 0.96,
        0.88, 0.64, 0.78, 0.91, 1.14, 1.22, 0.97, 0.82, 0.76, 0.88,
        1.05, 1.31, 0.94, 0.79, 0.86, 1.02, 1.18, 0.73, 0.81, 0.58,
    ]

    private static let missingIndexes: Set<Int> = [8, 16]
    private static let todayIndex = 29

    private static let seeds: [Seed] = [
        Seed(id: "gpt-5.6-luna", name: "GPT-5.6 Luna", family: "GPT Luna", requests: 6_820, tokens: 7_400_000, inputShare: 0.80, context: 1_050_000, inputPrice: 0.20, outputPrice: 1.20, isFree: false),
        Seed(id: "deepseek-v4.1-flash", name: "DeepSeek V4.1 Flash", family: "DeepSeek", requests: 5_410, tokens: 8_900_000, inputShare: 0.83, context: 1_000_000, inputPrice: 0.15, outputPrice: 0.60, isFree: false),
        Seed(id: "glm-5.3", name: "GLM-5.3", family: "GLM", requests: 3_940, tokens: 4_200_000, inputShare: 0.78, context: 1_000_000, inputPrice: 1.40, outputPrice: 4.40, isFree: false),
        Seed(id: "claude-sonnet-5", name: "Claude Sonnet 5", family: "Claude", requests: 2_400, tokens: 3_600_000, inputShare: 0.70, context: 1_000_000, inputPrice: 3.00, outputPrice: 15.00, isFree: false),
        Seed(id: "qwen3.8-max", name: "Qwen3.8 Max", family: "Qwen", requests: 2_310, tokens: 3_100_000, inputShare: 0.79, context: 1_000_000, inputPrice: 2.00, outputPrice: 6.00, isFree: false),
        Seed(id: "kimi-k3", name: "Kimi K3", family: "Kimi", requests: 1_280, tokens: 2_600_000, inputShare: 0.77, context: 1_048_576, inputPrice: 3.00, outputPrice: 15.00, isFree: false),
        Seed(id: "claude-haiku-5-5", name: "Claude Haiku 5.5", family: "Claude", requests: 2_760, tokens: 2_400_000, inputShare: 0.82, context: 1_000_000, inputPrice: 0.10, outputPrice: 0.50, isFree: false),
        Seed(id: "minimax-m3", name: "MiniMax-M3", family: "MiniMax", requests: 1_860, tokens: 1_800_000, inputShare: 0.81, context: 1_000_000, inputPrice: 0.30, outputPrice: 1.20, isFree: false),
        Seed(id: "gemini-4-argon", name: "Gemini 4 Argon", family: "Gemini", requests: 760, tokens: 1_700_000, inputShare: 0.75, context: 1_048_576, inputPrice: 4.00, outputPrice: 20.00, isFree: false),
        Seed(id: "grok-4.7", name: "Grok 4.7", family: "Grok", requests: 940, tokens: 1_500_000, inputShare: 0.80, context: 500_000, inputPrice: 2.00, outputPrice: 6.00, isFree: false),
        Seed(id: "beam-contributor", name: "Beam Contributor", family: "Contributor", requests: 1_120, tokens: 1_300_000, inputShare: 0.80, context: 1_048_576, inputPrice: 0, outputPrice: 0, isFree: true),
        Seed(id: "deepseek-v4.1-pro", name: "DeepSeek V4.1 Pro", family: "DeepSeek", requests: 620, tokens: 1_100_000, inputShare: 0.81, context: 1_000_000, inputPrice: 0.55, outputPrice: 2.20, isFree: false),
        Seed(id: "hy4", name: "Hy4", family: "Hy", requests: 710, tokens: 1_100_000, inputShare: 0.78, context: 1_048_576, inputPrice: 0.834, outputPrice: 2.501, isFree: false),
        Seed(id: "gpt-5.6-luna-mini", name: "GPT-5.6 Luna Mini", family: "GPT Luna", requests: 1_210, tokens: 900_000, inputShare: 0.84, context: 400_000, inputPrice: 0.08, outputPrice: 0.48, isFree: false),
        Seed(id: "gemini-4-flash-free", name: "Gemini 4 Flash", family: "Gemini", requests: 980, tokens: 1_000_000, inputShare: 0.81, context: 1_048_576, inputPrice: 0, outputPrice: 0, isFree: true),
        Seed(id: "qwen3.8-coder", name: "Qwen3.8 Coder", family: "Qwen", requests: 410, tokens: 600_000, inputShare: 0.86, context: 262_144, inputPrice: 0.30, outputPrice: 1.20, isFree: false),
        Seed(id: "unlisted-preview", name: "Unlisted Preview", family: "Unlisted", requests: 380, tokens: 700_000, inputShare: 0.80, context: nil, inputPrice: nil, outputPrice: nil, isFree: false),
    ]

    private static func make() -> ModelUsage {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: Date())
        let dates = (0..<30).map { offset in
            calendar.date(byAdding: .day, value: offset - 29, to: today)!
        }

        let days = dates.enumerated().map { index, date in
            UsageDay(
                date: date,
                isRecorded: !missingIndexes.contains(index),
                isToday: index == todayIndex
            )
        }

        let models = seeds.enumerated().map { modelIndex, seed in
            let catalog = ModelCatalog(
                context: seed.context,
                inputPrice: seed.inputPrice,
                outputPrice: seed.outputPrice
            )

            let modelDays = dates.enumerated().map { dayIndex, date in
                let recorded = !missingIndexes.contains(dayIndex)
                guard recorded else {
                    return ModelDay(
                        date: date,
                        requests: 0,
                        tokens: 0,
                        inputTokens: 0,
                        outputTokens: 0,
                        listPrice: nil,
                        isRecorded: false,
                        isToday: dayIndex == todayIndex
                    )
                }

                let factor = dayFactors[dayIndex]
                let requestNoise = 0.90 + noise(Double(dayIndex) * 3.1 + Double(modelIndex) * 11.7) * 0.20
                let tokenNoise = 0.90 + noise(Double(dayIndex) * 5.7 + Double(modelIndex) * 3.3 + 9) * 0.20
                let requests = max(1, Int((Double(seed.requests) / 30 * factor * requestNoise).rounded()))
                let tokens = max(600, Int((Double(seed.tokens) / 30 * factor * tokenNoise).rounded()))
                let inputTokens = Int(Double(tokens) * seed.inputShare)
                let outputTokens = tokens - inputTokens

                let price: Double?
                if let inputPrice = seed.inputPrice, let outputPrice = seed.outputPrice {
                    price = Double(inputTokens) / 1_000_000 * inputPrice
                        + Double(outputTokens) / 1_000_000 * outputPrice
                } else {
                    price = nil
                }

                return ModelDay(
                    date: date,
                    requests: requests,
                    tokens: tokens,
                    inputTokens: inputTokens,
                    outputTokens: outputTokens,
                    listPrice: price,
                    isRecorded: true,
                    isToday: dayIndex == todayIndex
                )
            }

            return PrototypeModel(
                id: seed.id,
                name: seed.name,
                family: seed.family,
                isFree: seed.isFree,
                catalog: catalog,
                days: modelDays
            )
        }

        return ModelUsage(days: days, models: models)
    }

    private static func noise(_ value: Double) -> Double {
        let raw = sin(value * 12.9898) * 43_758.5453
        return raw - floor(raw)
    }
}
