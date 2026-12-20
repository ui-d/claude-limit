import ClaudeLimitCore
import Foundation

// `ClaudeLimit --print` fetches the Claude and GPT limits once, writes them to stdout and exits
// (handy for scripts and for checking the app without looking at the menu bar).
if CommandLine.arguments.contains("--print") {
    let store = UsageStore(autoRefresh: false)
    await store.refresh()

    func lines(_ provider: String, _ limits: [UsageLimit]) -> [String] {
        limits.map { limit in
            let reset = UsageFormatter.resetDescription(limit.resetsAt, now: Date())
            return "\(provider) · \(limit.label): \(UsageFormatter.percentText(limit.percent)) (\(reset))"
        }
    }
    let report = (["Menu bar: \(store.menuBarTitle)"]
        + lines("Claude", store.claude.limits)
        + lines("GPT", store.gpt.limits)
        + store.visibleErrors)
        .joined(separator: "\n") + "\n"
    FileHandle.standardOutput.write(Data(report.utf8))
    exit(store.visibleErrors.isEmpty ? EXIT_SUCCESS : EXIT_FAILURE)
} else {
    ClaudeLimitApp.main()
}
