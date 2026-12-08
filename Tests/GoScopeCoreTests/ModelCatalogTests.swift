import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Model catalog")
struct ModelCatalogTests {
    @Test("the fixture parses into entries with names, families, context, and prices")
    func parsesFixture() throws {
        let catalog = try ModelCatalog.parse(Fixtures.models())

        #expect(catalog.entries.count == 37)
        let flash = try #require(catalog.entry(for: "deepseek-v4.1-flash"))
        #expect(flash.name == "DeepSeek V4.1 Flash 1017")
        #expect(flash.family == "deepseek-flash")
        #expect(flash.contextLimit == 1_000_000)
        #expect(flash.inputPricePerMillion == 0.15)
        #expect(flash.outputPricePerMillion == 0.6)
    }

    @Test("lookup is exact first and case-insensitive second")
    func lookupIsCaseInsensitive() {
        let catalog = ModelCatalog(entries: [
            ModelCatalogEntry(id: "GLM-5.3", name: "GLM-5.3"),
        ])

        #expect(catalog.entry(for: "GLM-5.3")?.name == "GLM-5.3")
        #expect(catalog.entry(for: "glm-5.3")?.name == "GLM-5.3")
        #expect(catalog.entry(for: "missing") == nil)
    }

    @Test("entries without an id are skipped instead of failing the catalog")
    func skipsEntriesWithoutID() throws {
        let data = Data(#"""
        {"object":"list","data":[
          {"id":"  ","name":"Blank"},
          {"name":"No id"},
          {"id":"kept","name":"Kept"}
        ]}
        """#.utf8)
        let catalog = try ModelCatalog.parse(data)

        #expect(catalog.entries.map(\.id) == ["kept"])
    }

    @Test("missing metadata fields stay nil and do not mark an entry as priced")
    func toleratesMissingMetadata() throws {
        let data = Data(#"""
        {"data":[{"id":"mystery-model"}]}
        """#.utf8)
        let catalog = try ModelCatalog.parse(data)
        let entry = try #require(catalog.entry(for: "mystery-model"))

        #expect(entry.name == nil)
        #expect(entry.family == nil)
        #expect(entry.contextLimit == nil)
        #expect(entry.inputPricePerMillion == nil)
        #expect(entry.outputPricePerMillion == nil)
        #expect(entry.hasMetadata == false)
    }

    @Test("an invalid payload is a parse error")
    func rejectsInvalidPayload() {
        #expect(throws: ModelCatalogError.invalidPayload) {
            _ = try ModelCatalog.parse(Data("not json".utf8))
        }

        #expect(throws: ModelCatalogError.invalidPayload) {
            _ = try ModelCatalog.parse(Data(#"{"object":"list"}"#.utf8))
        }
    }
}
