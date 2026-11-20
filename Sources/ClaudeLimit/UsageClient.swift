import ClaudeLimitCore
import Foundation

enum UsageClientError: LocalizedError {
    case unauthorized
    case rateLimited
    case http(Int)
    case unexpectedResponse

    var errorDescription: String? {
        switch self {
        case .unauthorized: return "Claude rejected the login."
        case .rateLimited: return "Claude is rate limiting usage checks; retrying later."
        case .http(let code): return "Claude usage request failed (HTTP \(code))."
        case .unexpectedResponse: return "Claude returned usage data in an unknown format."
        }
    }
}

enum UsageClient {
    private static let endpoint = URL(string: "https://api.anthropic.com/api/oauth/usage")!
    private static let oauthBeta = "oauth-2025-04-20"
    private static let requestTimeout: TimeInterval = 20

    static func fetch(accessToken: String) async throws -> [UsageLimit] {
        var request = URLRequest(url: endpoint, timeoutInterval: requestTimeout)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(oauthBeta, forHTTPHeaderField: "anthropic-beta")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw UsageClientError.unexpectedResponse }

        switch http.statusCode {
        case 200:
            do {
                return try UsageParser.parse(data)
            } catch {
                throw UsageClientError.unexpectedResponse
            }
        case 401, 403: throw UsageClientError.unauthorized
        case 429: throw UsageClientError.rateLimited
        default: throw UsageClientError.http(http.statusCode)
        }
    }
}
