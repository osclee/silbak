// swift-tools-version: 6.0
import PackageDescription

// The game layer (docs/IOS-PLAN.md phase 2): the observable game model,
// streak and played history, persistence, stats and share text. It replaces
// apps/web's useGameStore.ts and lib/. Foundation and Observation only, no
// UI imports, so it builds and tests on Linux like the engine.
let package = Package(
    name: "SilbakGame",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "SilbakGame", targets: ["SilbakGame"]),
    ],
    dependencies: [
        .package(path: "../SilbakEngine"),
    ],
    targets: [
        .target(name: "SilbakGame", dependencies: ["SilbakEngine"], resources: [.copy("Resources/items.json")]),
        .testTarget(name: "SilbakGameTests", dependencies: ["SilbakGame"]),
    ]
)
