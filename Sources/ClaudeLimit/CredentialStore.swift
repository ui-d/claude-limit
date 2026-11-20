import ClaudeLimitCore
import Foundation

enum CredentialStoreError: LocalizedError {
    case notLoggedIn
    case claudeCLIMissing
    case refreshFailed

    var errorDescription: String? {
        switch self {
        case .notLoggedIn: return "No Claude Code login found. Run `claude` in a terminal and sign in."
        case .claudeCLIMissing: return "Login expired and the `claude` CLI was not found to renew it."
        case .refreshFailed: return "Could not renew the Claude Code login. Run `claude` in a terminal once."
        }
    }
}

/// Reads the Claude Code login from the Keychain, read-only.
/// It goes through `/usr/bin/security`, the same path Claude Code itself uses, so macOS shows no prompt.
enum CredentialStore {
    private static let keychainService = "Claude Code-credentials"
    private static let securityTool = URL(fileURLWithPath: "/usr/bin/security")

    static func load() async throws -> Credentials {
        let result = try await ProcessRunner.run(
            securityTool,
            arguments: ["find-generic-password", "-s", keychainService, "-w"],
            timeout: 10
        )
        guard result.status == 0 else { throw CredentialStoreError.notLoggedIn }
        do {
            return try CredentialsParser.parse(result.output)
        } catch {
            throw CredentialStoreError.notLoggedIn
        }
    }
}

/// Renews an expired login by letting the official CLI do it: one tiny Haiku prompt makes
/// Claude Code refresh and store its own token. This app never writes credentials itself.
enum LoginRenewer {
    private static let candidatePaths = [
        "~/.local/bin/claude",
        "~/.claude/local/claude",
        "/opt/homebrew/bin/claude",
        "/usr/local/bin/claude",
    ]

    static func renew() async throws {
        guard let claude = locateCLI() else { throw CredentialStoreError.claudeCLIMissing }
        let home = NSHomeDirectory()
        let result = try await ProcessRunner.run(
            claude,
            arguments: ["-p", "Reply with: ok", "--model", "haiku", "--no-session-persistence"],
            environment: [
                "HOME": home,
                "USER": NSUserName(),
                "PATH": "\(home)/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",
            ],
            workingDirectory: FileManager.default.temporaryDirectory,
            timeout: 90
        )
        guard result.status == 0 else { throw CredentialStoreError.refreshFailed }
    }

    private static func locateCLI() -> URL? {
        candidatePaths
            .map { URL(fileURLWithPath: NSString(string: $0).expandingTildeInPath) }
            .first { FileManager.default.isExecutableFile(atPath: $0.path) }
    }
}
