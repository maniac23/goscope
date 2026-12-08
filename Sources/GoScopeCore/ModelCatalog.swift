import Foundation

/// How often the public model catalog is refreshed. The catalog is public, so
/// the refresh never needs a key, and it is kept in memory only.
public enum ModelCatalogCadence {
    public static let interval: TimeInterval = 24 * 60 * 60
    /// A cadence tick may refresh this far before the full day has elapsed.
    public static let tolerance: TimeInterval = 60 * 60
}

/// One published model from `GET /inference/go/v1/models`. Every metadata field
/// is optional because the catalog is allowed to omit or add fields; a missing
/// value is omitted in the UI, never estimated.
public struct ModelCatalogEntry: Equatable, Sendable {
    public let id: String
    public let name: String?
    public let family: String?
    public let contextLimit: Int?
    public let inputPricePerMillion: Double?
    public let outputPricePerMillion: Double?

    public init(
        id: String,
        name: String? = nil,
        family: String? = nil,
        contextLimit: Int? = nil,
        inputPricePerMillion: Double? = nil,
        outputPricePerMillion: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.family = family
        self.contextLimit = contextLimit
        self.inputPricePerMillion = inputPricePerMillion
        self.outputPricePerMillion = outputPricePerMillion
    }

    public var hasMetadata: Bool {
        contextLimit != nil || inputPricePerMillion != nil || outputPricePerMillion != nil
    }
}

public enum ModelCatalogError: Error, Equatable {
    case invalidPayload
}

/// The catalog sidebar metadata for the Models page. The export remains the
/// source of usage and list price; the catalog only contributes names, families,
/// context, and published token prices.
public struct ModelCatalog: Equatable, Sendable {
    public let entries: [ModelCatalogEntry]
    private let entriesByID: [String: ModelCatalogEntry]
    private let entriesByLowercasedID: [String: ModelCatalogEntry]

    public init(entries: [ModelCatalogEntry]) {
        self.entries = entries

        var byID: [String: ModelCatalogEntry] = [:]
        var byLowercasedID: [String: ModelCatalogEntry] = [:]
        for entry in entries {
            if byID[entry.id] == nil {
                byID[entry.id] = entry
            }
            let lowercased = entry.id.lowercased()
            if byLowercasedID[lowercased] == nil {
                byLowercasedID[lowercased] = entry
            }
        }
        entriesByID = byID
        entriesByLowercasedID = byLowercasedID
    }

    public var isEmpty: Bool { entries.isEmpty }

    public func entry(for modelID: String) -> ModelCatalogEntry? {
        entriesByID[modelID] ?? entriesByLowercasedID[modelID.lowercased()]
    }

    /// Parses the OpenAI-style list the endpoint returns. Unknown fields are
    /// ignored; entries without an id are skipped rather than failing the whole
    /// catalog.
    public static func parse(_ data: Data) throws -> ModelCatalog {
        let payload: Payload
        do {
            payload = try JSONDecoder().decode(Payload.self, from: data)
        } catch {
            throw ModelCatalogError.invalidPayload
        }

        let entries = payload.data.compactMap { item -> ModelCatalogEntry? in
            guard let rawID = item.id else { return nil }
            let id = rawID.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty else { return nil }
            return ModelCatalogEntry(
                id: id,
                name: item.name?.trimmingCharacters(in: .whitespacesAndNewlines),
                family: item.family?.trimmingCharacters(in: .whitespacesAndNewlines),
                contextLimit: item.limit?.context,
                inputPricePerMillion: item.cost?.text?.input?.price,
                outputPricePerMillion: item.cost?.text?.output?.price
            )
        }
        return ModelCatalog(entries: entries)
    }

    private struct Payload: Decodable {
        let data: [Item]
    }

    private struct Item: Decodable {
        let id: String?
        let name: String?
        let family: String?
        let limit: Limit?
        let cost: Cost?
    }

    private struct Limit: Decodable {
        let context: Int?
    }

    private struct Cost: Decodable {
        let text: TextCost?
    }

    private struct TextCost: Decodable {
        let input: Price?
        let output: Price?
    }

    private struct Price: Decodable {
        let price: Double?
    }
}
