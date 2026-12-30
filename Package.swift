// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Swipewheel",
    platforms: [.macOS(.v15)],
    targets: [
        .target(name: "SwipewheelCore"),
        .executableTarget(name: "Swipewheel", dependencies: ["SwipewheelCore"]),
        .testTarget(name: "SwipewheelCoreTests", dependencies: ["SwipewheelCore"]),
    ],
    swiftLanguageModes: [.v5]
)
