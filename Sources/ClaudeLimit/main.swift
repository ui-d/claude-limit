import ClaudeLimitCore
import Foundation

// `ClaudeLimit --print` fetches the limits once, writes them to stdout and exits
// (handy for scripts and for checking the app without looking at the menu bar).
if CommandLine.arguments.contains("--print") {
    let store = UsageStore(autoRefresh: false)
    await store.refresh()

    let lines = store.limits.map { limit in
        let reset = UsageFormatter.resetDescription(limit.resetsAt, now: Date())
        return "\(limit.label): \(UsageFormatter.percentText(limit.percent)) (\(reset))"
    }
    let report = (["Menu bar: \(store.menuBarTitle)"] + lines + [store.errorMessage].compactMap { $0 })
        .joined(separator: "\n") + "\n"
    FileHandle.standardOutput.write(Data(report.utf8))
    exit(store.errorMessage == nil ? EXIT_SUCCESS : EXIT_FAILURE)
} else {
    ClaudeLimitApp.main()
}
