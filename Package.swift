// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FocusTimer",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "FocusTimer", targets: ["FocusTimer"])
    ],
    targets: [
        .target(
            name: "FocusCore",
            path: "Sources/FocusCore"
        ),
        .executableTarget(
            name: "FocusTimer",
            dependencies: ["FocusCore"],
            path: "Sources/FocusTimer",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "FocusCoreTests",
            dependencies: ["FocusCore"],
            path: "Tests/FocusCoreTests"
        )
    ]
)
