import Foundation

public enum UsageParseError: Error, Equatable {
    case noLimitsInResponse
}

/// Parses the response of `GET /api/oauth/usage`.
/// Prefers the `limits` array; falls back to the older `five_hour` / `seven_day` windows.
public enum UsageParser {
    public static func parse(_ data: Data) throws -> [UsageLimit] {
        let response = try JSONDecoder().decode(UsageResponse.self, from: data)

        let modern = (response.limits ?? []).map { raw in
            UsageLimit(
                kind: raw.kind,
                percent: raw.percent,
                severity: raw.severity ?? "normal",
                resetsAt: raw.resetsAt.flatMap(TimestampParser.parse),
                scopeName: raw.scope?.model?.displayName
            )
        }
        if !modern.isEmpty { return modern }

        let legacy = [
            response.fiveHour.map { legacyLimit(LimitKind.session, $0) },
            response.sevenDay.map { legacyLimit(LimitKind.weeklyAll, $0) },
        ].compactMap { $0 }
        guard !legacy.isEmpty else { throw UsageParseError.noLimitsInResponse }
        return legacy
    }

    private static func legacyLimit(_ kind: String, _ window: LegacyWindow) -> UsageLimit {
        UsageLimit(
            kind: kind,
            percent: window.utilization,
            severity: "normal",
            resetsAt: window.resetsAt.flatMap(TimestampParser.parse),
            scopeName: nil
        )
    }
}

enum TimestampParser {
    /// Handles ISO 8601 with or without fractional seconds (the API sends microseconds).
    static func parse(_ string: String) -> Date? {
        let withoutFraction = string.replacingOccurrences(
            of: #"\.\d+"#, with: "", options: .regularExpression
        )
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: withoutFraction)
    }
}

private struct UsageResponse: Decodable {
    let limits: [RawLimit]?
    let fiveHour: LegacyWindow?
    let sevenDay: LegacyWindow?

    enum CodingKeys: String, CodingKey {
        case limits
        case fiveHour = "five_hour"
        case sevenDay = "seven_day"
    }
}

private struct RawLimit: Decodable {
    let kind: String
    let percent: Double
    let severity: String?
    let resetsAt: String?
    let scope: Scope?

    enum CodingKeys: String, CodingKey {
        case kind, percent, severity, scope
        case resetsAt = "resets_at"
    }

    struct Scope: Decodable {
        let model: Model?
    }

    struct Model: Decodable {
        let displayName: String?

        enum CodingKeys: String, CodingKey {
            case displayName = "display_name"
        }
    }
}

private struct LegacyWindow: Decodable {
    let utilization: Double
    let resetsAt: String?

    enum CodingKeys: String, CodingKey {
        case utilization
        case resetsAt = "resets_at"
    }
}
