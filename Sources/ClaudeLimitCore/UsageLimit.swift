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
        case LimitKind.weeklyAll: return "Weekly · All models"
        case LimitKind.weeklyScoped: return "Weekly · \(scopeName ?? "model")"
        default: return kind.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }
}

/// How close a limit is to running out; decides the colour of its bar.
public enum UsageLevel: Equatable, Sendable {
    case normal, warning, critical

    private static let warningThreshold = 75.0
    private static let criticalThreshold = 90.0

    /// Compares the rounded value, so the colour always agrees with the number on screen.
    public init(percent: Double) {
        let shown = percent.rounded()
        if shown >= Self.criticalThreshold {
            self = .critical
        } else if shown >= Self.warningThreshold {
            self = .warning
        } else {
            self = .normal
        }
    }
}

public enum LimitKind {
    public static let session = "session"
    public static let weeklyAll = "weekly_all"
    public static let weeklyScoped = "weekly_scoped"
}
