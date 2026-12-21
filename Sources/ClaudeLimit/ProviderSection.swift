import ClaudeLimitCore
import SwiftUI

struct ProviderSection: View {
    let title: String
    let mark: NSImage
    let usage: ProviderUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 9) {
                Image(nsImage: mark).accessibilityHidden(true)
                Text(title).font(.system(size: 16, weight: .semibold))
                Spacer()
                if let plan = usage.planName {
                    Text(plan).font(.system(size: 12, weight: .medium)).foregroundStyle(Theme.secondaryText)
                }
            }

            if usage.limits.isEmpty {
                Text(usage.errorMessage ?? "Loading…")
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(usage.limits) { limit in
                            LimitRow(limit: limit, now: context.date)
                        }
                    }
                }
                if let error = usage.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.warningText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct LimitRow: View {
    let limit: UsageLimit
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(limit.label).fontWeight(.medium)
                Spacer()
                Text(UsageFormatter.percentText(limit.percent)).monospacedDigit().fontWeight(.semibold)
            }
            UsageBar(percent: limit.percent)
            Text(resetText)
                .font(.system(size: 11))
                .foregroundStyle(Theme.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }

    private var resetText: String {
        let description = UsageFormatter.resetDescription(limit.resetsAt, now: now)
        return description.prefix(1).uppercased() + description.dropFirst()
    }
}

private struct UsageBar: View {
    private static let height: CGFloat = 6

    let percent: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            Capsule().fill(Theme.track)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(Theme.color(for: UsageLevel(percent: percent)))
                        .frame(width: geometry.size.width * min(max(percent, 0), 100) / 100)
                }
                .clipShape(Capsule())
        }
        .frame(height: Self.height)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.5), value: percent)
        .accessibilityHidden(true)
    }
}
