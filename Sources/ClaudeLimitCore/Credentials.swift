import Foundation

/// The Claude Code login as stored in the macOS Keychain item "Claude Code-credentials".
public struct Credentials: Equatable, Sendable {
    /// Treat the token as expired slightly early so a request never races the expiry.
    private static let expiryMargin: TimeInterval = 60

    public let accessToken: String
    public let expiresAt: Date
    /// The subscription as Claude Code stores it, ready to show: "Pro", "Max"…
    public let planName: String?

    public func isExpired(at now: Date) -> Bool {
        now.addingTimeInterval(Self.expiryMargin) >= expiresAt
    }
}

public enum CredentialsParseError: Error, Equatable {
    case noClaudeLogin
}

public enum CredentialsParser {
    public static func parse(_ data: Data) throws -> Credentials {
        let stored = try JSONDecoder().decode(StoredCredentials.self, from: data)
        guard let login = stored.claudeAiOauth, !login.accessToken.isEmpty else {
            throw CredentialsParseError.noClaudeLogin
        }
        return Credentials(
            accessToken: login.accessToken,
            expiresAt: Date(timeIntervalSince1970: login.expiresAt / 1000),
            planName: login.subscriptionType?.capitalized
        )
    }
}

private struct StoredCredentials: Decodable {
    let claudeAiOauth: Login?

    struct Login: Decodable {
        let accessToken: String
        let expiresAt: Double
        let subscriptionType: String?
    }
}
