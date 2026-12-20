import Foundation

/// One usage limit on the Claude subscription (session window, weekly window, per-model weekly…).
public struct UsageLimit: Equatable, Identifiable, Sendable {
    public let kind: String
    public let percent: Double
    public let severity: String
    public let resetsAt: Date?
    public let scopeName: String?
    /// Length of the limit's window, when the source reports it (GPT does; Claude implies 5h / 7d).
    public let windowSeconds: Int?

    public init(
        kind: String,
        percent: Double,
        severity: String,
        resetsAt: Date?,
        scopeName: String?,
        windowSeconds: Int? = nil
    ) {
        self.kind = kind
        self.percent = percent
        self.severity = severity
        self.resetsAt = resetsAt
        self.scopeName = scopeName
        self.windowSeconds = windowSeconds
    }

    public var id: String { "\(kind)|\(scopeName ?? "")" }

    public var label: String {
        switch kind {
        case LimitKind.session: return "Session (\(windowSeconds.map(UsageFormatter.durationLabel) ?? "5h"))"
        case LimitKind.weeklyAll: return "Weekly · all models"
        case LimitKind.weeklyScoped: return "Weekly · \(scopeName ?? "model")"
        default: return kind.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }
}

public enum LimitKind {
    public static let session = "session"
    public static let weeklyAll = "weekly_all"
    public static let weeklyScoped = "weekly_scoped"
}
