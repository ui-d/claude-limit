import Foundation
import Testing
@testable import ClaudeLimitCore

@Suite("Usage formatting")
struct UsageFormatterTests {
    private static let now = Date(timeIntervalSince1970: 1_000_000)

    private func limit(_ kind: String, _ percent: Double, scope: String? = nil) -> UsageLimit {
        UsageLimit(kind: kind, percent: percent, severity: "normal", resetsAt: nil, scopeName: scope)
    }

    @Test("Menu bar title labels session, weekly and per-model limits")
    func menuBarTitleLabelsEachLimit() {
        let limits = [limit("session", 24), limit("weekly_all", 53.4), limit("weekly_scoped", 50, scope: "Fable")]
        #expect(UsageFormatter.menuBarTitle(limits) == "5h 24% · 7d 53% · Fable 50%")
    }

    @Test("Per-model limit without a name is left out of the menu bar")
    func menuBarTitleSkipsUnnamedScopedLimit() {
        let limits = [limit("session", 24), limit("weekly_scoped", 50)]
        #expect(UsageFormatter.menuBarTitle(limits) == "5h 24%")
    }

    @Test("Menu bar title without data shows a placeholder")
    func menuBarTitleWithoutData() {
        #expect(UsageFormatter.menuBarTitle([]) == "–%")
    }

    @Test("Menu bar title rounds and works with only a session limit")
    func menuBarTitleWithOnlySession() {
        #expect(UsageFormatter.menuBarTitle([limit("session", 99.6)]) == "5h 100%")
    }

    @Test("Combined title is compact: no % signs, GPT numbers only after G")
    func combinedTitleWithBothProviders() {
        let claude = [limit("session", 24), limit("weekly_all", 53.4), limit("weekly_scoped", 44, scope: "Fable")]
        let gpt = [limit("session", 10), limit("weekly_all", 6), limit("weekly_scoped", 90, scope: "Astra")]
        #expect(UsageFormatter.menuBarTitle(claude: claude, gpt: gpt) == "5h 24 · 7d 53 · Fable 44 | G 10 · 6")
    }

    @Test("Compact title names the window when GPT has only one limit")
    func labelsLoneGPTLimit() {
        let claude = [limit("session", 24)]
        #expect(UsageFormatter.menuBarTitle(claude: claude, gpt: [limit("weekly_all", 1)]) == "5h 24 | G 7d 1")
        #expect(UsageFormatter.menuBarTitle(claude: claude, gpt: [limit("session", 10)]) == "5h 24 | G 5h 10")
    }

    @Test("Combined title with only one provider")
    func combinedTitleWithOneProvider() {
        let gpt = [limit("session", 10)]
        #expect(UsageFormatter.menuBarTitle(claude: [], gpt: gpt) == "GPT 5h 10%")
        #expect(UsageFormatter.menuBarTitle(claude: [limit("session", 3)], gpt: []) == "5h 3%")
        #expect(UsageFormatter.menuBarTitle(claude: [], gpt: []) == "–%")
    }

    @Test("Short label follows the window length when known")
    func shortLabelUsesWindowLength() {
        let hourly = UsageLimit(kind: "session", percent: 5, severity: "normal", resetsAt: nil,
                                scopeName: nil, windowSeconds: 3_600)
        #expect(UsageFormatter.menuBarTitle([hourly]) == "1h 5%")
        #expect(hourly.label == "Session (1h)")
    }

    private static let durationCases: [(Int, String)] = [
        (18_000, "5h"), (604_800, "7d"), (86_400, "1d"), (1_800, "30m"), (5_400, "90m"),
    ]

    @Test("Window length label", arguments: durationCases)
    func durationLabel(seconds: Int, expected: String) {
        #expect(UsageFormatter.durationLabel(seconds) == expected)
    }

    private static let levelCases: [(Double, UsageLevel)] = [
        (0, .normal), (74, .normal), (74.6, .warning), (75, .warning), (89, .warning), (90, .critical), (120, .critical),
    ]

    @Test("Warning level matches the rounded percentage on screen", arguments: levelCases)
    func usageLevel(percent: Double, expected: UsageLevel) {
        #expect(UsageLevel(percent: percent) == expected)
    }

    private static let resetCases:[(TimeInterval, String)] = [
        (2_700, "resets in 45m"),
        (14_160, "resets in 3h 56m"),
        (187_200, "resets in 2d 4h"),
        (-5, "resetting now"),
    ]

    @Test("Reset description", arguments: resetCases)
    func resetDescription(offset: TimeInterval, expected: String) {
        let resetsAt = Self.now.addingTimeInterval(offset)
        #expect(UsageFormatter.resetDescription(resetsAt, now: Self.now) == expected)
    }

    @Test("Reset description without a reset time")
    func resetDescriptionWithoutDate() {
        #expect(UsageFormatter.resetDescription(nil, now: Self.now) == "no reset scheduled")
    }
}
