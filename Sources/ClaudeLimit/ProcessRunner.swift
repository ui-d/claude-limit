import Foundation

struct ProcessResult {
    let status: Int32
    let output: Data
}

enum ProcessRunnerError: Error {
    case timedOut
}

enum ProcessRunner {
    /// Runs a command off the main thread and returns its stdout. Kills it after `timeout` seconds.
    static func run(
        _ executable: URL,
        arguments: [String],
        environment: [String: String]? = nil,
        workingDirectory: URL? = nil,
        timeout: TimeInterval
    ) async throws -> ProcessResult {
        try await Task.detached(priority: .utility) {
            let process = Process()
            process.executableURL = executable
            process.arguments = arguments
            process.environment = environment
            process.currentDirectoryURL = workingDirectory

            let stdout = Pipe()
            process.standardOutput = stdout
            process.standardError = FileHandle.nullDevice
            process.standardInput = FileHandle.nullDevice

            try process.run()

            let killer = DispatchWorkItem { if process.isRunning { process.terminate() } }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: killer)

            // Drain the pipe before waiting, so large output cannot block the child.
            let output = stdout.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            killer.cancel()

            if process.terminationReason == .uncaughtSignal { throw ProcessRunnerError.timedOut }
            return ProcessResult(status: process.terminationStatus, output: output)
        }.value
    }
}
