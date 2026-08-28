// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "NoRobloxOnTheGo",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .target(
            name: "NoRobloxCore",
            path: "Sources/NoRobloxCore"
        ),
        .executableTarget(
            name: "NoRobloxHelper",
            dependencies: ["NoRobloxCore"],
            path: "Sources/NoRobloxHelper"
        ),
        .executableTarget(
            name: "NoRobloxOnTheGo",
            dependencies: ["NoRobloxCore"],
            path: "Sources/NoRobloxOnTheGo"
        ),
    ]
)