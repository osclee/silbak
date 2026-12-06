// swift-tools-version: 6.0
import PackageDescription

// The puzzle engine, ported from packages/engine (docs/IOS-PLAN.md phase 1).
// No UI imports and no Foundation in the library itself, so it builds and
// tests anywhere Swift runs, Linux included.
let package = Package(
    name: "SilbakEngine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SilbakEngine", targets: ["SilbakEngine"]),
        .executable(name: "silbak-playtest", targets: ["SilbakPlaytest"]),
    ],
    targets: [
        .target(name: "SilbakEngine"),
        .executableTarget(name: "SilbakPlaytest", dependencies: ["SilbakEngine"]),
        .testTarget(
            name: "SilbakEngineTests",
            dependencies: ["SilbakEngine"],
            resources: [.copy("Fixtures")]
        ),
    ]
)
