import ClaudeLimitCore
import Foundation
import os

/// What the app last learned about one subscription (Claude or GPT).
struct ProviderUsage: Equatable {
    var limits: [UsageLimit] = []
    var errorMessage: String?
    /// False when there is no login for this provider at all; its section is then hidden.
    var isConfigured = true
    var planName: String?

    /// Keeps the last known limits on failure; only records why they are stale.
    func failed(_ error: Error, notConfigured: Bool) -> ProviderUsage {
        var next = self
        next.errorMessage = error.localizedDescription
        next.isConfigured = !notConfigured
        if notConfigured { next.limits = [] }
        return next
    }
}

@MainActor
final class UsageStore: ObservableObject {
    private static let pollInterval: Duration = .seconds(120)
    /// Renewing runs a (tiny) Claude prompt, so never attempt it more often than this.
    private static let minRenewInterval: TimeInterval = 15 * 60
    private static let logger = Logger(subsystem: "local.claudelimit.menubar", category: "usage")

    @Published private(set) var claude = ProviderUsage()
    @Published private(set) var gpt = ProviderUsage()
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isLoading = false

    private var lastRenewAttempt: Date?
    private var pollTask: Task<Void, Never>?

    var menuBarTitle: String { UsageFormatter.menuBarTitle(claude: claude.limits, gpt: gpt.limits) }

    /// Hide a provider that has no login, unless neither has one (then both explain how to sign in).
    var showsClaude: Bool { claude.isConfigured || !gpt.isConfigured }
    var showsGPT: Bool { gpt.isConfigured }

    /// Errors of the providers that are shown, for `--print` and the exit status.
    var visibleErrors: [String] {
        [
            showsClaude ? claude.errorMessage.map { "Claude: \($0)" } : nil,
            showsGPT ? gpt.errorMessage.map { "GPT: \($0)" } : nil,
        ].compactMap { $0 }
    }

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

        async let claudeResult = refreshedClaude()
        async let gptResult = refreshedGPT()
        let (nextClaude, nextGPT) = await (claudeResult, gptResult)

        claude = nextClaude
        gpt = nextGPT
        lastUpdated = Date()
        Self.logger.notice("Refreshed: \(self.menuBarTitle, privacy: .public)")
    }

    private func refreshedClaude() async -> ProviderUsage {
        do {
            return try await fetchClaudeUsage()
        } catch {
            Self.logger.error("Claude refresh failed: \(String(describing: error), privacy: .public)")
            let notConfigured = (error as? CredentialStoreError) == .notLoggedIn
            return claude.failed(error, notConfigured: notConfigured)
        }
    }

    private func refreshedGPT() async -> ProviderUsage {
        do {
            let usage = try await CodexUsageClient.fetchWithStoredLogin()
            return ProviderUsage(limits: usage.limits, planName: usage.planType?.capitalized)
        } catch {
            Self.logger.error("GPT refresh failed: \(String(describing: error), privacy: .public)")
            let notConfigured = (error as? CodexError).map { $0 == .notConfigured || $0 == .notChatGPTLogin } ?? false
            return gpt.failed(error, notConfigured: notConfigured)
        }
    }

    private func fetchClaudeUsage() async throws -> ProviderUsage {
        let stored = try await CredentialStore.load()
        let credentials = stored.isExpired(at: Date()) ? try await renewedCredentials() : stored

        do {
            let limits = try await UsageClient.fetch(accessToken: credentials.accessToken)
            return ProviderUsage(limits: limits, planName: credentials.planName)
        } catch UsageClientError.unauthorized {
            let renewed = try await renewedCredentials()
            let limits = try await UsageClient.fetch(accessToken: renewed.accessToken)
            return ProviderUsage(limits: limits, planName: renewed.planName)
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
