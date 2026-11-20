import Foundation

public enum UsageFormatter {
    public static let placeholderTitle = "–%"

    /// Menu bar text with a short label per limit, e.g. "5h 24% · 7d 53% · Fable 50%".
    public static func menuBarTitle(_ limits: [UsageLimit]) -> String {
        let parts = limits.compactMap { limit in
            shortLabel(limit).map { "\($0) \(percentText(limit.percent))" }
        }
        return parts.isEmpty ? placeholderTitle : parts.joined(separator: " · ")
    }

    /// Short menu bar label; nil for limits that are only shown in the dropdown.
    static func shortLabel(_ limit: UsageLimit) -> String? {
        switch limit.kind {
        case LimitKind.session: return "5h"
        case LimitKind.weeklyAll: return "7d"
        case LimitKind.weeklyScoped: return limit.scopeName
        default: return nil
        }
    }

    public static func percentText(_ percent: Double) -> String {
        "\(Int(percent.rounded()))%"
    }

    public static func resetDescription(_ resetsAt: Date?, now: Date) -> String {
        guard let resetsAt else { return "no reset scheduled" }
        let seconds = Int(resetsAt.timeIntervalSince(now))
        guard seconds > 0 else { return "resetting now" }

        let minutes = (seconds + 59) / 60
        let days = minutes / (24 * 60)
        let hours = (minutes / 60) % 24
        let mins = minutes % 60

        if days > 0 { return "resets in \(days)d \(hours)h" }
        if hours > 0 { return "resets in \(hours)h \(mins)m" }
        return "resets in \(mins)m"
    }
}
