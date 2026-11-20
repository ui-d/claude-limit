import Foundation

public enum UsageFormatter {
    public static let placeholderTitle = "–%"

    /// Menu bar text: session percent, then weekly percent, e.g. "24% · 53%".
    public static func menuBarTitle(_ limits: [UsageLimit]) -> String {
        let parts = [LimitKind.session, LimitKind.weeklyAll]
            .compactMap { kind in limits.first { $0.kind == kind } }
            .map { percentText($0.percent) }
        return parts.isEmpty ? placeholderTitle : parts.joined(separator: " · ")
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
