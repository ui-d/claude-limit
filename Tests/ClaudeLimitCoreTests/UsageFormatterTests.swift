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

    private static let resetCases: [(TimeInterval, String)] = [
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
