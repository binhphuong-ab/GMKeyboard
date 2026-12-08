// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "GMKeyboard",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "VietEngine"),
        .executableTarget(name: "GMKeyboard", dependencies: ["VietEngine"]),
        // Kiểm thử engine không cần Xcode: `swift run EngineCheck`
        .executableTarget(name: "EngineCheck", dependencies: ["VietEngine"]),
    ]
)
