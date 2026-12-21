import Foundation

/// GPT subscription usage as reported to Codex: plan plus one limit per window.
public struct CodexUsage: Equatable, Sendable {
    public let planType: String?
    public let limits: [UsageLimit]
}

/// Parses the response of `GET https://chatgpt.com/backend-api/wham/usage`, the endpoint behind
/// `/status` in the Codex CLI. The primary window is the short (5h) limit and the secondary the
/// weekly one, except on plans with only a weekly limit, which arrives as the primary window;
/// `additional_rate_limits` carries per-model limits.
public enum CodexUsageParser {
    private static let weekSeconds = 604_800

    public static func parse(_ data: Data, now: Date) throws -> CodexUsage {
        let response = try JSONDecoder().decode(CodexUsageResponse.self, from: data)

        let main = response.rateLimit.map { mainLimits($0, now: now) } ?? []
        let additional = (response.additionalRateLimits ?? []).flatMap { extra in
            extra.rateLimit.map { scopedLimits($0, name: extra.limitName, now: now) } ?? []
        }
        let limits = main + additional
        guard !limits.isEmpty else { throw UsageParseError.noLimitsInResponse }
        return CodexUsage(planType: response.planType, limits: limits)
    }

    private static func mainLimits(_ status: RateLimitStatus, now: Date) -> [UsageLimit] {
        [
            status.primaryWindow.map { limit(primaryKind($0), $0, status, scope: nil, now: now) },
            status.secondaryWindow.map { limit(LimitKind.weeklyAll, $0, status, scope: nil, now: now) },
        ].compactMap { $0 }
    }

    private static func primaryKind(_ window: Window) -> String {
        window.limitWindowSeconds == weekSeconds ? LimitKind.weeklyAll : LimitKind.session
    }

    /// A per-model limit is shown by its longest window, the one that decides whether the model is usable.
    private static func scopedLimits(_ status: RateLimitStatus, name: String, now: Date) -> [UsageLimit] {
        guard let window = status.secondaryWindow ?? status.primaryWindow else { return [] }
        return [limit(LimitKind.weeklyScoped, window, status, scope: name, now: now)]
    }

    private static func limit(
        _ kind: String, _ window: Window, _ status: RateLimitStatus, scope: String?, now: Date
    ) -> UsageLimit {
        let reached = status.limitReached == true || window.usedPercent >= 100
        return UsageLimit(
            kind: kind,
            percent: window.usedPercent,
            severity: reached ? "critical" : "normal",
            resetsAt: window.resetDate(now: now),
            scopeName: scope,
            windowSeconds: window.limitWindowSeconds
        )
    }
}

private struct CodexUsageResponse: Decodable {
    let planType: String?
    let rateLimit: RateLimitStatus?
    let additionalRateLimits: [AdditionalLimit]?

    enum CodingKeys: String, CodingKey {
        case planType = "plan_type"
        case rateLimit = "rate_limit"
        case additionalRateLimits = "additional_rate_limits"
    }
}

private struct AdditionalLimit: Decodable {
    let limitName: String
    let rateLimit: RateLimitStatus?

    enum CodingKeys: String, CodingKey {
        case limitName = "limit_name"
        case rateLimit = "rate_limit"
    }
}

private struct RateLimitStatus: Decodable {
    let limitReached: Bool?
    let primaryWindow: Window?
    let secondaryWindow: Window?

    enum CodingKeys: String, CodingKey {
        case limitReached = "limit_reached"
        case primaryWindow = "primary_window"
        case secondaryWindow = "secondary_window"
    }
}

private struct Window: Decodable {
    let usedPercent: Double
    let limitWindowSeconds: Int?
    let resetAfterSeconds: Double?
    let resetAt: Double?

    enum CodingKeys: String, CodingKey {
        case usedPercent = "used_percent"
        case limitWindowSeconds = "limit_window_seconds"
        case resetAfterSeconds = "reset_after_seconds"
        case resetAt = "reset_at"
    }

    func resetDate(now: Date) -> Date? {
        if let resetAt { return Date(timeIntervalSince1970: resetAt) }
        return resetAfterSeconds.map { now.addingTimeInterval($0) }
    }
}
