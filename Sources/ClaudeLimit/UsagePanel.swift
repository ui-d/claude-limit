import ClaudeLimitCore
import ServiceManagement
import SwiftUI

struct UsagePanel: View {
    private static let width: CGFloat = 330

    @ObservedObject var store: UsageStore
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchAtLoginError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if store.showsClaude {
                ProviderSection(title: "Claude", mark: BrandMark.claude, usage: store.claude)
            }
            if store.showsClaude && store.showsGPT {
                PanelDivider()
            }
            if store.showsGPT {
                ProviderSection(title: "ChatGPT", mark: BrandMark.chatGPT, usage: store.gpt)
            }
            PanelDivider()
            footer
        }
        .font(.system(size: 13))
        .foregroundStyle(Theme.text)
        .tint(Theme.accent)
        .padding(EdgeInsets(top: 20, leading: 22, bottom: 14, trailing: 22))
        .frame(width: Self.width)
        .background(Theme.panel)
        .task { await store.refresh() }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .toggleStyle(.checkbox)
                    .onChange(of: launchAtLogin) { _, enabled in setLaunchAtLogin(enabled) }
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(PanelButtonStyle())
            }
            if let launchAtLoginError {
                Text(launchAtLoginError)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.warningText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                if let updated = store.lastUpdated {
                    Text("Updated \(updated.formatted(date: .omitted, time: .shortened))")
                }
                Spacer()
                Button { Task { await store.refresh() } } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(PanelButtonStyle())
                .disabled(store.isLoading)
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(Theme.secondaryText)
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

private struct PanelDivider: View {
    var body: some View {
        Rectangle().fill(Theme.divider).frame(height: 1).accessibilityHidden(true)
    }
}

/// Plain text button that shows a soft rounded background on hover, lined up with the panel's right edge.
private struct PanelButtonStyle: ButtonStyle {
    private static let inset: CGFloat = 7

    func makeBody(configuration: Configuration) -> some View {
        HoverLabel(configuration: configuration).padding(.trailing, -Self.inset)
    }

    private struct HoverLabel: View {
        let configuration: Configuration
        @State private var isHovered = false
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .labelStyle(.titleAndIcon)
                .padding(.horizontal, PanelButtonStyle.inset)
                .padding(.vertical, 3)
                .background(isHovered && isEnabled ? Theme.hover : .clear, in: RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
                .opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.7 : 1)
                .onHover { isHovered = $0 }
        }
    }
}
