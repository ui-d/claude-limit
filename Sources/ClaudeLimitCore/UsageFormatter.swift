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

    /// Menu bar text for both subscriptions: Claude unprefixed (as before), GPT after a "|".
    /// e.g. "5h 24% · 7d 53% | GPT 5h 10% · 7d 6%".
    public static func menuBarTitle(claude: [UsageLimit], gpt: [UsageLimit]) -> String {
        let claudePart = claude.isEmpty ? nil : menuBarTitle(claude)
        let gptPart = gpt.isEmpty ? nil : "GPT \(menuBarTitle(gpt))"
        let parts = [claudePart, gptPart].compactMap { $0 }
        return parts.isEmpty ? placeholderTitle : parts.joined(separator: " | ")
    }

    /// Compact window length: "30m", "5h", "1d", "7d". Falls back to minutes for odd lengths.
    public static func durationLabel(_ seconds: Int) -> String {
        let day = 86_400, hour = 3_600
        if seconds >= day, seconds % day == 0 { return "\(seconds / day)d" }
        if seconds >= hour, seconds % hour == 0 { return "\(seconds / hour)h" }
        return "\(max(seconds / 60, 1))m"
    }

    /// Short menu bar label; nil for limits that are only shown in the dropdown.
    static func shortLabel(_ limit: UsageLimit) -> String? {
        switch limit.kind {
        case LimitKind.session: return limit.windowSeconds.map(durationLabel) ?? "5h"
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
