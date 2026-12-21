import Foundation
import Testing
@testable import ClaudeLimitCore

@Suite("Usage and credentials parsing")
struct UsageParserTests {
    private let limitsJSON = """
    {
      "five_hour": {"utilization": 24.0, "resets_at": "2026-11-20T12:00:00.198656+00:00"},
      "seven_day": {"utilization": 53.0, "resets_at": "2026-11-20T22:00:00.198674+00:00"},
      "limits": [
        {"kind": "session", "group": "session", "percent": 24, "severity": "normal",
         "resets_at": "2026-11-20T12:00:00.198656+00:00", "scope": null, "is_active": false},
        {"kind": "weekly_all", "group": "weekly", "percent": 53, "severity": "normal",
         "resets_at": "2026-11-20T22:00:00.198674+00:00", "scope": null, "is_active": true},
        {"kind": "weekly_scoped", "group": "weekly", "percent": 50, "severity": "warning",
         "resets_at": "2026-11-20T22:00:00.198804+00:00",
         "scope": {"model": {"id": null, "display_name": "Fable"}, "surface": null}, "is_active": false}
      ]
    }
    """

    @Test("Parses the limits array with labels")
    func parsesLimitsArray() throws {
        let limits = try UsageParser.parse(Data(limitsJSON.utf8))

        #expect(limits.count == 3)
        #expect(limits[0].kind == "session")
        #expect(limits[0].percent == 24)
        #expect(limits[0].label == "Session (5h)")
        #expect(limits[1].label == "Weekly · All models")
        #expect(limits[2].label == "Weekly · Fable")
        #expect(limits[2].severity == "warning")
    }

    @Test("Parses timestamps that carry microseconds")
    func parsesMicrosecondTimestamps() throws {
        let limits = try UsageParser.parse(Data(limitsJSON.utf8))
        let expected = try #require(ISO8601DateFormatter().date(from: "2026-11-20T12:00:00Z"))

        #expect(limits[0].resetsAt == expected)
    }

    @Test("Falls back to five_hour / seven_day when limits are missing")
    func fallsBackToLegacyWindows() throws {
        let json = """
        {"five_hour": {"utilization": 12.5, "resets_at": "2026-11-20T12:00:00+00:00"},
         "seven_day": {"utilization": 80.0, "resets_at": null},
         "seven_day_opus": null}
        """
        let limits = try UsageParser.parse(Data(json.utf8))

        #expect(limits.map { $0.kind } == ["session", "weekly_all"])
        #expect(limits[0].percent == 12.5)
        #expect(limits[1].resetsAt == nil)
    }

    @Test("Rejects payloads without limits", arguments: ["{}", "not json", #"{"limits": []}"#])
    func rejectsPayloadWithoutLimits(json: String) {
        #expect(throws: (any Error).self) {
            try UsageParser.parse(Data(json.utf8))
        }
    }

    @Test("Parses the Claude Code login and its expiry")
    func parsesCredentials() throws {
        let json = """
        {"mcpOAuth": {}, "claudeAiOauth": {"accessToken": "tok-123", "refreshToken": "r",
         "expiresAt": 1795348800000, "subscriptionType": "pro"}}
        """
        let expiry = Date(timeIntervalSince1970: 1_795_348_800)
        let credentials = try CredentialsParser.parse(Data(json.utf8))

        #expect(credentials.accessToken == "tok-123")
        #expect(credentials.expiresAt == expiry)
        #expect(credentials.planName == "Pro")
        #expect(credentials.isExpired(at: expiry.addingTimeInterval(-30)))
        #expect(!credentials.isExpired(at: expiry.addingTimeInterval(-3600)))
    }

    @Test("A login without a plan still parses")
    func parsesCredentialsWithoutPlan() throws {
        let json = #"{"claudeAiOauth": {"accessToken": "tok-123", "expiresAt": 1795348800000}}"#
        #expect(try CredentialsParser.parse(Data(json.utf8)).planName == nil)
    }

    @Test("Credentials without a Claude login are rejected")
    func rejectsCredentialsWithoutLogin() {
        let json = #"{"mcpOAuth": {}}"#
        #expect(throws: CredentialsParseError.noClaudeLogin) {
            try CredentialsParser.parse(Data(json.utf8))
        }
    }
}
