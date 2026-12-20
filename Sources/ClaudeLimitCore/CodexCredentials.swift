import Foundation

/// The Codex CLI's ChatGPT login, as stored in `~/.codex/auth.json`.
public struct CodexCredentials: Equatable, Sendable {
    /// Treat the token as expired slightly early so a request never races the expiry.
    private static let expiryMargin: TimeInterval = 60

    public let accessToken: String
    /// Sent as `ChatGPT-Account-Id`; selects the workspace when the user belongs to several.
    public let accountId: String?
    /// From the JWT's `exp` claim; nil when the token is not a readable JWT.
    public let expiresAt: Date?

    public func isExpired(at now: Date) -> Bool {
        guard let expiresAt else { return false }
        return now.addingTimeInterval(Self.expiryMargin) >= expiresAt
    }
}

public enum CodexCredentialsParseError: Error, Equatable {
    case noChatGPTLogin
}

public enum CodexCredentialsParser {
    public static func parse(_ data: Data) throws -> CodexCredentials {
        let stored = try JSONDecoder().decode(StoredAuth.self, from: data)
        guard let tokens = stored.tokens, let token = tokens.accessToken, !token.isEmpty else {
            throw CodexCredentialsParseError.noChatGPTLogin
        }
        return CodexCredentials(
            accessToken: token,
            accountId: tokens.accountId.flatMap { $0.isEmpty ? nil : $0 },
            expiresAt: JWTExpiry.read(token)
        )
    }
}

/// Reads only the `exp` claim. The signature is not checked: the server does that, this is just a hint.
enum JWTExpiry {
    static func read(_ token: String) -> Date? {
        let parts = token.split(separator: ".")
        guard parts.count >= 2 else { return nil }

        var payload = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        payload += String(repeating: "=", count: (4 - payload.count % 4) % 4)

        guard let data = Data(base64Encoded: payload),
              let claims = try? JSONDecoder().decode(Claims.self, from: data),
              let exp = claims.exp
        else { return nil }
        return Date(timeIntervalSince1970: exp)
    }

    private struct Claims: Decodable {
        let exp: Double?
    }
}

private struct StoredAuth: Decodable {
    let tokens: Tokens?

    struct Tokens: Decodable {
        let accessToken: String?
        let accountId: String?

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case accountId = "account_id"
        }
    }
}
