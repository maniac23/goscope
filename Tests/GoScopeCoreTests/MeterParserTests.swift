import Foundation
import Testing
import GoScopeTestSupport
@testable import GoScopeCore

@Suite("Meter parser")
struct MeterParserTests {
    let parser = MeterParser()

    @Test("parses the captured meter fixture")
    func parsesCapturedFixture() throws {
        let payload = try parser.parse(Fixtures.meter())

        #expect(payload.rolling.status == .ok)
        #expect(payload.rolling.percent == 5)
        #expect(payload.rolling.resetsAt == MeterParser.parseInstant("2026-12-04T14:12:57.000Z"))

        #expect(payload.weekly.status == .ok)
        #expect(payload.weekly.percent == 13)
        #expect(payload.weekly.resetsAt == MeterParser.parseInstant("2026-12-07T00:00:00.000Z"))

        #expect(payload.monthly.status == .ok)
        #expect(payload.monthly.percent == 51)
        #expect(payload.monthly.resetsAt == MeterParser.parseInstant("2026-12-05T16:58:33.000Z"))
    }

    @Test("accepts reset instants with and without fractional seconds")
    func acceptsBothInstantShapes() throws {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":1,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        let payload = try parser.parse(data)
        #expect(payload.rolling.resetsAt == MeterParser.parseInstant("2026-12-04T14:12:57Z"))
        #expect(payload.weekly.resetsAt == MeterParser.parseInstant("2026-12-07T00:00:00.000Z"))
        #expect(payload.monthly.resetsAt == MeterParser.parseInstant("2026-12-05T16:58:33Z"))
    }

    @Test("requires all three windows")
    func requiresAllWindows() {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":1,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"}
        }}
        """.utf8)

        do {
            _ = try parser.parse(data)
            Issue.record("Expected a missing monthly window")
        } catch let error as MeterParseError {
            #expect(error == .missingWindow(.monthly))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("rejects percentages outside 0 to 100", arguments: [-1, 101, 1000])
    func rejectsOutOfRangePercent(percent: Int) {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":\(percent),"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        do {
            _ = try parser.parse(data)
            Issue.record("Expected an invalid percent")
        } catch let error as MeterParseError {
            #expect(error == .invalidPercent(.rolling))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("rejects a non-integer percentage")
    func rejectsFractionalPercent() {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":5.5,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        do {
            _ = try parser.parse(data)
            Issue.record("Expected an invalid percent")
        } catch let error as MeterParseError {
            #expect(error == .invalidPercent(.rolling))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("rejects a missing reset instant")
    func rejectsMissingReset() {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":1,"resetsAt":"not-a-date"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        do {
            _ = try parser.parse(data)
            Issue.record("Expected an invalid reset instant")
        } catch let error as MeterParseError {
            #expect(error == .invalidResetInstant(.rolling))
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test("treats rate-limited as at its limit")
    func treatsRateLimitedAsLimit() throws {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"rate-limited","percent":97,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        let payload = try parser.parse(data)
        #expect(payload.rolling.status == .rateLimited)
        #expect(payload.rolling.displayedPercent == 100)
        #expect(payload.rolling.isAtLimit)
    }

    @Test("treats an unknown status as ok")
    func treatsUnknownStatusAsOK() throws {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"paused","percent":4,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        let payload = try parser.parse(data)
        #expect(payload.rolling.status == .ok)
        #expect(payload.rolling.percent == 4)
    }

    @Test("logs an unknown status without the raw body")
    func logsUnknownStatus() throws {
        let log = RecordingLogSink()
        let parser = MeterParser(log: log)
        let data = Data("""
        {"usage":{
          "rolling":{"status":"paused","percent":4,"resetsAt":"2026-12-04T14:12:57.000Z"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"}
        }}
        """.utf8)

        _ = try parser.parse(data)

        #expect(log.events.count == 1)
        #expect(log.events.first?.message == "unknown status treated as ok")
        #expect(log.events.first?.message.contains("paused") == false)
    }

    @Test("ignores unknown fields")
    func ignoresUnknownFields() throws {
        let data = Data("""
        {"usage":{
          "rolling":{"status":"ok","percent":4,"resetsAt":"2026-12-04T14:12:57.000Z","note":"extra"},
          "weekly":{"status":"ok","percent":2,"resetsAt":"2026-12-07T00:00:00.000Z"},
          "monthly":{"status":"ok","percent":3,"resetsAt":"2026-12-05T16:58:33.000Z"},
          "extra":true
        },"server":"ignored"}
        """.utf8)

        let payload = try parser.parse(data)
        #expect(payload.rolling.percent == 4)
    }

    @Test("rejects malformed JSON")
    func rejectsMalformedJSON() {
        do {
            _ = try parser.parse(Data("{not json".utf8))
            Issue.record("Expected malformed JSON to fail")
        } catch let error as MeterParseError {
            #expect(error == .malformed)
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }
}
