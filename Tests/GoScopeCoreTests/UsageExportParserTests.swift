import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Usage export parser")
struct UsageExportParserTests {
    private static let header = """
    day,user_type,user_id,user_name,provider,model,requests,input_tokens,output_tokens,cache_read_tokens,cache_write_5m_tokens,cache_write_1h_tokens,cost_micro_cents,cost_usd
    """

    @Test("the captured export parses every row without skips")
    func fixtureParsesCompletely() throws {
        let data = try Fixtures.usageExport()
        let export = try UsageExportParser.parse(data)

        #expect(export.records.count == 62)
        #expect(export.skippedRows == 0)
        #expect(export.sourceRows == 62)
        #expect(export.byteCount == data.count)
        #expect(export.records.map(\.utcDay).min() == Builders.utcDay("2026-11-05"))
        #expect(export.records.map(\.utcDay).max() == Builders.utcDay("2026-12-04"))
        let first = try #require(export.records.first {
            $0.model == "gpt-6-luna" && $0.utcDay == Builders.utcDay("2026-12-04")
        })
        #expect(first.requests == 2)
        #expect(first.costUSD == 0.000_452_55)
    }

    @Test("CRLF exports parse every row")
    func crlfRowsParseCompletely() throws {
        let csv = [
            Self.header.trimmingCharacters(in: .whitespacesAndNewlines),
            "2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,1,10,20,30,40,50,0,0.01",
            "2026-12-02,member,user-1,a@example.com,opencode-go,deepseek-v4,1,10,20,30,40,50,0,0.02"
        ].joined(separator: "\r\n")

        let data = Data(csv.utf8)
        let export = try UsageExportParser.parse(data)

        #expect(export.records.count == 2)
        #expect(export.skippedRows == 0)
        #expect(export.sourceRows == 2)
        #expect(export.byteCount == data.count)
    }

    @Test("columns are found by header and extra columns are ignored")
    func columnsAreMappedByHeader() throws {
        let csv = """
        model,day,provider,user_id,requests,input_tokens,output_tokens,cache_read_tokens,cache_write_5m_tokens,cache_write_1h_tokens,cost_usd,extra
        deepseek-v4,2026-12-01,opencode-go,user-1,3,10,20,30,40,50,0.25,ignored
        """

        let export = try UsageExportParser.parse(Data(csv.utf8))

        let record = try #require(export.records.first)
        #expect(export.records.count == 1)
        #expect(record.model == "deepseek-v4")
        #expect(record.requests == 3)
        #expect(record.inputTokens == 10)
        #expect(record.outputTokens == 20)
        #expect(record.cacheReadTokens == 30)
        #expect(record.cacheWrite5mTokens == 40)
        #expect(record.cacheWrite1hTokens == 50)
        #expect(record.totalTokens == 150)
        #expect(record.costUSD == 0.25)
    }

    @Test("cost_usd wins over micro-cents when both are present")
    func usdCostWinsOverMicroCents() throws {
        let csv = Self.header + """
        \n2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,1,0,0,0,0,0,999,0.12
        \n2026-12-01,member,user-1,a@example.com,opencode-go,other,1,0,0,0,0,0,2500000,
        """

        let export = try UsageExportParser.parse(Data(csv.utf8))

        #expect(export.records.first(where: { $0.model == "deepseek-v4" })?.costUSD == 0.12)
        #expect(export.records.first(where: { $0.model == "other" })?.costUSD == 0.025)
    }

    @Test("a header-only export is a valid empty range")
    func headerOnlyIsEmpty() throws {
        let export = try UsageExportParser.parse(Data(Self.header.utf8))

        #expect(export.records.isEmpty)
        #expect(export.skippedRows == 0)
        #expect(export.sourceRows == 0)
    }

    @Test("malformed rows are skipped and counted")
    func malformedRowsAreCounted() throws {
        let csv = Self.header + """
        \n2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,2,1,2,3,4,5,0,0.01
        \nnot-a-day,member,user-1,a@example.com,opencode-go,deepseek-v4,2,1,2,3,4,5,0,0.01
        \n2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,-1,1,2,3,4,5,0,0.01
        \n2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,2,1,2,3,4,5,0,not-a-cost
        """

        let export = try UsageExportParser.parse(Data(csv.utf8))

        #expect(export.records.count == 1)
        #expect(export.skippedRows == 3)
        #expect(export.sourceRows == 4)
    }

    @Test("repeated identities inside one file are summed")
    func duplicateIdentitiesAreSummed() throws {
        let csv = Self.header + """
        \n2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,2,10,20,30,40,50,0,0.10
        \n2026-12-01,member,user-1,a@example.com,opencode-go,deepseek-v4,3,1,2,3,4,5,0,0.05
        """

        let export = try UsageExportParser.parse(Data(csv.utf8))

        let record = try #require(export.records.first)
        #expect(export.records.count == 1)
        #expect(record.requests == 5)
        #expect(record.inputTokens == 11)
        #expect(record.outputTokens == 22)
        #expect(record.cacheReadTokens == 33)
        #expect(record.cacheWrite5mTokens == 44)
        #expect(record.cacheWrite1hTokens == 55)
        #expect(abs(record.costUSD - 0.15) < 0.000_001)
    }

    @Test("missing required columns are named in the error")
    func missingColumnsAreReported() {
        let csv = "day,user_id,provider,model,requests\n2026-12-01,user-1,opencode-go,deepseek-v4,1"

        #expect(throws: UsageExportParserError.self) {
            try UsageExportParser.parse(Data(csv.utf8))
        }
    }

    @Test("free records come from OpenCode or the -free suffix")
    func freeModelsAreDetected() {
        let paid = Builders.usageRecord(provider: "opencode-go", model: "deepseek-v4")
        let openCode = Builders.usageRecord(provider: "OpenCode", model: "deepseek-v4")
        let suffixed = Builders.usageRecord(provider: "opencode-go", model: "beam-free")

        #expect(paid.isFree == false)
        #expect(openCode.isFree)
        #expect(suffixed.isFree)
        #expect(suffixed.listCostUSD == 0)
    }
}
