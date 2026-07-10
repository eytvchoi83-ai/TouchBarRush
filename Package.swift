// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TouchBarRush",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "TouchBarRush", path: "Sources")
    ]
)
