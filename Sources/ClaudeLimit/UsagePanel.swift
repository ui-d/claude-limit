import ClaudeLimitCore
import ServiceManagement
import SwiftUI

struct UsagePanel: View {
    @ObservedObject var store: UsageStore
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchAtLoginError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Claude limits").font(.headline)

            if store.limits.isEmpty {
                Text(store.errorMessage ?? "Loading…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(store.limits) { limit in
                            LimitRow(limit: limit, now: context.date)
                        }
                    }
                }
            }

            if !store.limits.isEmpty, let error = store.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            Toggle("Launch at login", isOn: $launchAtLogin)
                .toggleStyle(.checkbox)
                .onChange(of: launchAtLogin) { _, enabled in setLaunchAtLogin(enabled) }
            if let launchAtLoginError {
                Text(launchAtLoginError).font(.caption).foregroundStyle(.orange)
            }

            HStack {
                if let updated = store.lastUpdated {
                    Text("Updated \(updated.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Refresh") { Task { await store.refresh() } }
                    .disabled(store.isLoading)
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 280)
        .task { await store.refresh() }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = "Could not change launch at login: \(error.localizedDescription)"
        }
    }
}

private struct LimitRow: View {
    private static let warningThreshold = 75.0
    private static let criticalThreshold = 90.0

    let limit: UsageLimit
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(limit.label)
                Spacer()
                Text(UsageFormatter.percentText(limit.percent)).monospacedDigit().bold()
            }
            ProgressView(value: min(max(limit.percent, 0), 100), total: 100)
                .tint(tint)
            Text(UsageFormatter.resetDescription(limit.resetsAt, now: now))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var tint: Color {
        if limit.percent >= Self.criticalThreshold { return .red }
        if limit.percent >= Self.warningThreshold { return .orange }
        return .accentColor
    }
}
