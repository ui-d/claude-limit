// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ClaudeLimit",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ClaudeLimitCore"),
        .executableTarget(name: "ClaudeLimit", dependencies: ["ClaudeLimitCore"]),
        .testTarget(name: "ClaudeLimitCoreTests", dependencies: ["ClaudeLimitCore"]),
    ]
)
