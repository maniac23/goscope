import Foundation

/// One row of the OpenCode usage export: a UTC day, the account and model that
/// used it, and the requests, tokens, and list price recorded for it.
public struct UsageRecord: Equatable, Sendable, Hashable, Comparable {
    public let utcDay: Date
    public let userID: String
    public let provider: String
    public let model: String
    public let requests: Int
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheReadTokens: Int
    public let cacheWrite5mTokens: Int
    public let cacheWrite1hTokens: Int
    public let costUSD: Double

    public init(
        utcDay: Date,
        userID: String,
        provider: String,
        model: String,
        requests: Int,
        inputTokens: Int,
        outputTokens: Int,
        cacheReadTokens: Int,
        cacheWrite5mTokens: Int,
        cacheWrite1hTokens: Int,
        costUSD: Double
    ) {
        self.utcDay = utcDay
        self.userID = userID
        self.provider = provider
        self.model = model
        self.requests = requests
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cacheWrite5mTokens = cacheWrite5mTokens
        self.cacheWrite1hTokens = cacheWrite1hTokens
        self.costUSD = costUSD
    }

    public var key: UsageRecordKey {
        UsageRecordKey(utcDay: utcDay, userID: userID, provider: provider, model: model)
    }

    /// The five token categories OpenCode reports. Cache reads and both cache
    /// writes are separate in the export but one cache group in the history.
    public var totalTokens: Int {
        inputTokens + outputTokens + cacheReadTokens + cacheWrite5mTokens + cacheWrite1hTokens
    }

    public var cacheTokens: Int {
        cacheReadTokens + cacheWrite5mTokens + cacheWrite1hTokens
    }

    /// Free models come from OpenCode itself or carry the `-free` suffix. They
    /// are labelled Free and contribute $0.00 to list-price totals.
    public var isFree: Bool {
        provider.caseInsensitiveCompare("opencode") == .orderedSame
            || model.lowercased().hasSuffix("-free")
    }

    public var listCostUSD: Double {
        isFree ? 0 : costUSD
    }

    public func adding(_ other: UsageRecord) -> UsageRecord {
        UsageRecord(
            utcDay: utcDay,
            userID: userID,
            provider: provider,
            model: model,
            requests: requests + other.requests,
            inputTokens: inputTokens + other.inputTokens,
            outputTokens: outputTokens + other.outputTokens,
            cacheReadTokens: cacheReadTokens + other.cacheReadTokens,
            cacheWrite5mTokens: cacheWrite5mTokens + other.cacheWrite5mTokens,
            cacheWrite1hTokens: cacheWrite1hTokens + other.cacheWrite1hTokens,
            costUSD: listCostUSD + other.listCostUSD
        )
    }

    /// Stable history order: UTC day, then account, provider, and model.
    public static func < (lhs: UsageRecord, rhs: UsageRecord) -> Bool {
        if lhs.utcDay != rhs.utcDay { return lhs.utcDay < rhs.utcDay }
        if lhs.userID != rhs.userID { return lhs.userID < rhs.userID }
        if lhs.provider != rhs.provider { return lhs.provider < rhs.provider }
        return lhs.model < rhs.model
    }
}

/// The composite identity of a usage record. One file may repeat a key; the
/// parser sums those rows before persistence.
public struct UsageRecordKey: Hashable, Sendable {
    public let utcDay: Date
    public let userID: String
    public let provider: String
    public let model: String

    public init(utcDay: Date, userID: String, provider: String, model: String) {
        self.utcDay = utcDay
        self.userID = userID
        self.provider = provider
        self.model = model
    }

    public init(record: UsageRecord) {
        self.init(
            utcDay: record.utcDay,
            userID: record.userID,
            provider: record.provider,
            model: record.model
        )
    }
}

/// The parsed content of one export. `skippedRows` counts malformed data rows;
/// a header-only file is a valid, empty range with zero skipped rows.
/// `sourceRows` counts the non-empty data rows read before parsing, and
/// `byteCount` is the received wire size; both make parser loss visible in logs.
public struct UsageExport: Equatable, Sendable {
    public let records: [UsageRecord]
    public let skippedRows: Int
    public let sourceRows: Int
    public let byteCount: Int

    public init(
        records: [UsageRecord],
        skippedRows: Int,
        sourceRows: Int,
        byteCount: Int
    ) {
        self.records = records
        self.skippedRows = skippedRows
        self.sourceRows = sourceRows
        self.byteCount = byteCount
    }
}

public enum UsageExportParserError: Error, Equatable, Sendable {
    case unreadable
    case missingHeader
    case missingColumns([String])
}

public enum UsageExportParser {
    private static let requiredIdentityColumns = ["day", "user_id", "provider", "model"]
    private static let requiredCountColumns = ["requests"]
    private static let requiredTokenColumns = [
        "input_tokens",
        "output_tokens",
        "cache_read_tokens",
        "cache_write_5m_tokens",
        "cache_write_1h_tokens",
    ]

    /// Parses the `/usage/export?range=30d` CSV. Columns are found by header, so
    /// extra columns and column order do not matter. Malformed rows are skipped
    /// and counted; repeated identities inside one file are summed.
    public static func parse(_ data: Data) throws -> UsageExport {
        guard let text = String(data: data, encoding: .utf8) else {
            throw UsageExportParserError.unreadable
        }

        let rows = CSV.rows(in: text)
        guard let rawHeader = rows.first, !rawHeader.isEmpty else {
            throw UsageExportParserError.missingHeader
        }
        let dataRows = rows.dropFirst().filter { row in
            !row.allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty }
        }

        let header = rawHeader.map(normalizeHeader)
        let required = requiredIdentityColumns + requiredCountColumns + requiredTokenColumns
        let missing = required.filter { !header.contains($0) }
        guard missing.isEmpty else {
            throw UsageExportParserError.missingColumns(missing)
        }
        guard header.contains("cost_usd") || header.contains("cost_micro_cents") else {
            throw UsageExportParserError.missingColumns(["cost_usd"])
        }

        guard
            let dayIndex = header.firstIndex(of: "day"),
            let userIndex = header.firstIndex(of: "user_id"),
            let providerIndex = header.firstIndex(of: "provider"),
            let modelIndex = header.firstIndex(of: "model"),
            let requestsIndex = header.firstIndex(of: "requests"),
            let inputIndex = header.firstIndex(of: "input_tokens"),
            let outputIndex = header.firstIndex(of: "output_tokens"),
            let cacheReadIndex = header.firstIndex(of: "cache_read_tokens"),
            let cacheWrite5mIndex = header.firstIndex(of: "cache_write_5m_tokens"),
            let cacheWrite1hIndex = header.firstIndex(of: "cache_write_1h_tokens")
        else {
            throw UsageExportParserError.missingColumns(["header"])
        }

        let costUSDIndex = header.firstIndex(of: "cost_usd")
        let costMicroIndex = header.firstIndex(of: "cost_micro_cents")

        var records: [UsageRecordKey: UsageRecord] = [:]
        var skippedRows = 0

        for row in dataRows {
            guard
                let day = value(row, at: dayIndex).flatMap(parseDay),
                let userID = value(row, at: userIndex), !userID.isEmpty,
                let provider = value(row, at: providerIndex), !provider.isEmpty,
                let model = value(row, at: modelIndex), !model.isEmpty,
                let requests = value(row, at: requestsIndex).flatMap(Int.init), requests >= 0,
                let input = value(row, at: inputIndex).flatMap(Int.init), input >= 0,
                let output = value(row, at: outputIndex).flatMap(Int.init), output >= 0,
                let cacheRead = value(row, at: cacheReadIndex).flatMap(Int.init), cacheRead >= 0,
                let cacheWrite5m = value(row, at: cacheWrite5mIndex).flatMap(Int.init), cacheWrite5m >= 0,
                let cacheWrite1h = value(row, at: cacheWrite1hIndex).flatMap(Int.init), cacheWrite1h >= 0,
                let cost = costValue(row, usdIndex: costUSDIndex, microIndex: costMicroIndex)
            else {
                skippedRows += 1
                continue
            }

            let record = UsageRecord(
                utcDay: day,
                userID: userID,
                provider: provider,
                model: model,
                requests: requests,
                inputTokens: input,
                outputTokens: output,
                cacheReadTokens: cacheRead,
                cacheWrite5mTokens: cacheWrite5m,
                cacheWrite1hTokens: cacheWrite1h,
                costUSD: cost
            )

            if let existing = records[record.key] {
                records[record.key] = existing.adding(record)
            } else {
                records[record.key] = record
            }
        }

        return UsageExport(
            records: records.values.sorted { lhs, rhs in
                if lhs.utcDay != rhs.utcDay { return lhs.utcDay < rhs.utcDay }
                if lhs.userID != rhs.userID { return lhs.userID < rhs.userID }
                if lhs.provider != rhs.provider { return lhs.provider < rhs.provider }
                return lhs.model < rhs.model
            },
            skippedRows: skippedRows,
            sourceRows: dataRows.count,
            byteCount: data.count
        )
    }

    private static func costValue(
        _ row: [String],
        usdIndex: Int?,
        microIndex: Int?
    ) -> Double? {
        if let usdIndex, let raw = value(row, at: usdIndex) {
            guard let usd = Double(raw), usd.isFinite, usd >= 0 else { return nil }
            return usd
        }
        if let microIndex, let raw = value(row, at: microIndex) {
            guard let micro = Double(raw), micro.isFinite, micro >= 0 else { return nil }
            return micro / 100_000_000
        }
        return nil
    }

    private static func value(_ row: [String], at index: Int) -> String? {
        guard index < row.count else { return nil }
        let trimmed = row[index].trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func normalizeHeader(_ value: String) -> String {
        value
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}"))
            .lowercased()
    }

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static func parseDay(_ raw: String) -> Date? {
        dayFormatter.date(from: raw)
    }
}

/// A small RFC 4180 reader: commas, doubled quotes, and newlines inside quoted
/// fields. The export is simple, but a model name may contain a comma.
enum CSV {
    static func rows(in text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var index = text.startIndex

        func endField() {
            row.append(field)
            field = ""
        }

        func endRow() {
            endField()
            rows.append(row)
            row = []
        }

        while index < text.endIndex {
            let character = text[index]
            if inQuotes {
                if character == "\"" {
                    let next = text.index(after: index)
                    if next < text.endIndex, text[next] == "\"" {
                        field.append("\"")
                        index = next
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(character)
                }
            } else {
                switch character {
                case "\"":
                    inQuotes = true
                case ",":
                    endField()
                default:
                    if character.isNewline {
                        endRow()
                    } else {
                        field.append(character)
                    }
                }
            }
            index = text.index(after: index)
        }

        if !field.isEmpty || !row.isEmpty {
            endRow()
        }

        return rows
    }
}
