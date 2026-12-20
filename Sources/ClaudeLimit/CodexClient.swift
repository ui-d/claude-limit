import ClaudeLimitCore
import Foundation

enum CodexError: LocalizedError, Equatable {
    case notConfigured
    case notChatGPTLogin
    case loginExpired
    case unauthorized
    case rateLimited
    case http(Int)
    case unexpectedResponse

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "No Codex login found. Run `codex login` and sign in with ChatGPT."
        case .notChatGPTLogin: return "Codex is signed in with an API key; only ChatGPT plans have usage limits."
        case .loginExpired: return "Codex login expired. Run `codex` in a terminal once to renew it."
        case .unauthorized: return "ChatGPT rejected the Codex login. Run `codex login` again."
        case .rateLimited: return "ChatGPT is rate limiting usage checks; retrying later."
        case .http(let code): return "GPT usage request failed (HTTP \(code))."
        case .unexpectedResponse: return "ChatGPT returned usage data in an unknown format."
        }
    }
}

/// Reads the Codex CLI login from `$CODEX_HOME/auth.json` (default `~/.codex`), read-only.
/// The app never refreshes or writes this file; the Codex CLI keeps it fresh whenever it runs.
enum CodexCredentialStore {
    static var authFile: URL {
        let home = ProcessInfo.processInfo.environment["CODEX_HOME"].flatMap { $0.isEmpty ? nil : $0 }
            ?? NSString(string: "~/.codex").expandingTildeInPath
        return URL(fileURLWithPath: home).appendingPathComponent("auth.json")
    }

    static func load() throws -> CodexCredentials {
        guard let data = try? Data(contentsOf: authFile) else { throw CodexError.notConfigured }
        do {
            return try CodexCredentialsParser.parse(data)
        } catch CodexCredentialsParseError.noChatGPTLogin {
            throw CodexError.notChatGPTLogin
        } catch {
            throw CodexError.notConfigured
        }
    }
}

enum CodexUsageClient {
    private static let endpoint = URL(string: "https://chatgpt.com/backend-api/wham/usage")!
    private static let requestTimeout: TimeInterval = 20

    static func fetch(_ credentials: CodexCredentials) async throws -> CodexUsage {
        var request = URLRequest(url: endpoint, timeoutInterval: requestTimeout)
        request.setValue("Bearer \(credentials.accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("codex-cli", forHTTPHeaderField: "User-Agent")
        if let accountId = credentials.accountId {
            request.setValue(accountId, forHTTPHeaderField: "ChatGPT-Account-Id")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw CodexError.unexpectedResponse }

        switch http.statusCode {
        case 200:
            do {
                return try CodexUsageParser.parse(data, now: Date())
            } catch {
                throw CodexError.unexpectedResponse
            }
        case 401, 403: throw CodexError.unauthorized
        case 429: throw CodexError.rateLimited
        default: throw CodexError.http(http.statusCode)
        }
    }

    static func fetchWithStoredLogin() async throws -> CodexUsage {
        let credentials = try CodexCredentialStore.load()
        guard !credentials.isExpired(at: Date()) else { throw CodexError.loginExpired }
        return try await fetch(credentials)
    }
}
