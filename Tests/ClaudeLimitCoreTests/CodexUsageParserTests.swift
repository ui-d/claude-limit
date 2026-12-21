import Foundation
import Testing
@testable import ClaudeLimitCore

@Suite("GPT (Codex) usage and credentials parsing")
struct CodexUsageParserTests {
    private static let now = Date(timeIntervalSince1970: 1_797_777_503)

    private let usageJSON = """
    {
      "plan_type": "plus",
      "rate_limit": {
        "allowed": true,
        "limit_reached": false,
        "primary_window": {"used_percent": 10, "limit_window_seconds": 18000,
                           "reset_after_seconds": 17618, "reset_at": 1797795121},
        "secondary_window": {"used_percent": 6, "limit_window_seconds": 604800,
                             "reset_after_seconds": 550282, "reset_at": 1798327786}
      },
      "code_review_rate_limit": null,
      "additional_rate_limits": [
        {"limit_name": "GPT-6 Astra", "metered_feature": "astra",
         "rate_limit": {"allowed": true, "limit_reached": true,
           "primary_window": null,
           "secondary_window": {"used_percent": 100, "limit_window_seconds": 604800,
                                "reset_after_seconds": 3600, "reset_at": 1797781103}}}
      ],
      "credits": {"has_credits": false, "unlimited": false, "balance": "0"},
      "rate_limit_reached_type": null
    }
    """

    @Test("Parses primary and secondary windows as session and weekly limits")
    func parsesMainWindows() throws {
        let usage = try CodexUsageParser.parse(Data(usageJSON.utf8), now: Self.now)

        #expect(usage.planType == "plus")
        let session = usage.limits[0]
        #expect(session.kind == LimitKind.session)
        #expect(session.percent == 10)
        #expect(session.windowSeconds == 18_000)
        #expect(session.label == "Session (5h)")
        #expect(session.resetsAt == Date(timeIntervalSince1970: 1_797_795_121))

        let weekly = usage.limits[1]
        #expect(weekly.kind == LimitKind.weeklyAll)
        #expect(weekly.percent == 6)
        #expect(weekly.label == "Weekly · All models")
    }

    @Test("Parses additional per-model limits and marks reached ones critical")
    func parsesAdditionalLimits() throws {
        let usage = try CodexUsageParser.parse(Data(usageJSON.utf8), now: Self.now)

        #expect(usage.limits.count == 3)
        let scoped = usage.limits[2]
        #expect(scoped.kind == LimitKind.weeklyScoped)
        #expect(scoped.scopeName == "GPT-6 Astra")
        #expect(scoped.label == "Weekly · GPT-6 Astra")
        #expect(scoped.severity == "critical")
    }

    @Test("Uses reset_after_seconds when reset_at is missing")
    func fallsBackToResetAfter() throws {
        let json = """
        {"plan_type": "pro", "rate_limit": {"allowed": true, "limit_reached": false,
          "primary_window": {"used_percent": 42, "limit_window_seconds": 18000, "reset_after_seconds": 600}}}
        """
        let usage = try CodexUsageParser.parse(Data(json.utf8), now: Self.now)

        #expect(usage.limits.count == 1)
        #expect(usage.limits[0].resetsAt == Self.now.addingTimeInterval(600))
    }

    @Test("A plan with only a 7-day primary window reports it as the weekly limit")
    func parsesWeeklyOnlyPlan() throws {
        let json = """
        {"plan_type": "prolite", "rate_limit": {"allowed": true, "limit_reached": false,
          "primary_window": {"used_percent": 1, "limit_window_seconds": 604800, "reset_at": 1798409475},
          "secondary_window": null}, "additional_rate_limits": null}
        """
        let usage = try CodexUsageParser.parse(Data(json.utf8), now: Self.now)

        #expect(usage.limits.map(\.kind) == [LimitKind.weeklyAll])
        #expect(usage.limits.map(\.label) == ["Weekly · All models"])
    }

    @Test("A response without any window is an error")
    func rejectsEmptyResponse() {
        let json = #"{"plan_type": "free", "rate_limit": null}"#
        #expect(throws: UsageParseError.noLimitsInResponse) {
            try CodexUsageParser.parse(Data(json.utf8), now: Self.now)
        }
    }

    // MARK: - Credentials (~/.codex/auth.json)

    /// A JWT whose payload is {"exp": 1800000000}; the signature is irrelevant here.
    private let jwt = "eyJhbGciOiJub25lIn0.eyJleHAiOjE4MDAwMDAwMDB9.sig"

    @Test("Parses the ChatGPT login from auth.json")
    func parsesCredentials() throws {
        let json = """
        {"auth_mode": "chatgpt", "OPENAI_API_KEY": null,
         "tokens": {"id_token": "x", "access_token": "\(jwt)", "refresh_token": "r", "account_id": "acc-1"},
         "last_refresh": "2026-12-18T10:00:00Z"}
        """
        let credentials = try CodexCredentialsParser.parse(Data(json.utf8))

        #expect(credentials.accessToken == jwt)
        #expect(credentials.accountId == "acc-1")
        #expect(credentials.expiresAt == Date(timeIntervalSince1970: 1_800_000_000))
        #expect(!credentials.isExpired(at: Date(timeIntervalSince1970: 1_799_000_000)))
        #expect(credentials.isExpired(at: Date(timeIntervalSince1970: 1_800_000_000)))
    }

    @Test("An API-key-only login is not a ChatGPT subscription")
    func rejectsApiKeyLogin() {
        let json = #"{"auth_mode": "apikey", "OPENAI_API_KEY": "sk-test", "tokens": null}"#
        #expect(throws: CodexCredentialsParseError.noChatGPTLogin) {
            try CodexCredentialsParser.parse(Data(json.utf8))
        }
    }

    @Test("A token that is not a JWT has no known expiry")
    func opaqueTokenHasNoExpiry() throws {
        let json = #"{"tokens": {"access_token": "opaque", "account_id": null}}"#
        let credentials = try CodexCredentialsParser.parse(Data(json.utf8))

        #expect(credentials.expiresAt == nil)
        #expect(credentials.accountId == nil)
        #expect(!credentials.isExpired(at: Self.now))
    }
}
