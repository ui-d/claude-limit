import ClaudeLimitCore
import Foundation
import os

@MainActor
final class UsageStore: ObservableObject {
    private static let pollInterval: Duration = .seconds(120)
    /// Renewing runs a (tiny) Claude prompt, so never attempt it more often than this.
    private static let minRenewInterval: TimeInterval = 15 * 60
    private static let logger = Logger(subsystem: "local.claudelimit.menubar", category: "usage")

    @Published private(set) var limits: [UsageLimit] = []
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var errorMessage: String?
    @Published private(set) var isLoading = false

    private var lastRenewAttempt: Date?
    private var pollTask: Task<Void, Never>?

    var menuBarTitle: String { UsageFormatter.menuBarTitle(limits) }

    init(autoRefresh: Bool = true) {
        guard autoRefresh else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: Self.pollInterval)
            }
        }
    }

    func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            limits = try await fetchLimits()
            lastUpdated = Date()
            errorMessage = nil
            Self.logger.notice("Refreshed: \(self.menuBarTitle, privacy: .public)")
        } catch {
            // Keep showing the last known limits; only surface why they are stale.
            errorMessage = error.localizedDescription
            Self.logger.error("Refresh failed: \(String(describing: error), privacy: .public)")
        }
    }

    private func fetchLimits() async throws -> [UsageLimit] {
        let stored = try await CredentialStore.load()
        let credentials = stored.isExpired(at: Date()) ? try await renewedCredentials() : stored

        do {
            return try await UsageClient.fetch(accessToken: credentials.accessToken)
        } catch UsageClientError.unauthorized {
            let renewed = try await renewedCredentials()
            return try await UsageClient.fetch(accessToken: renewed.accessToken)
        }
    }

    private func renewedCredentials() async throws -> Credentials {
        if let last = lastRenewAttempt, Date().timeIntervalSince(last) < Self.minRenewInterval {
            throw CredentialStoreError.refreshFailed
        }
        lastRenewAttempt = Date()
        try await LoginRenewer.renew()
        return try await CredentialStore.load()
    }
}
