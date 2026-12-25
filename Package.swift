// swift-tools-version: 6.4
import PackageDescription

let ui: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
]

let package = Package(
    name: "TrackpadKit",
    platforms: [.macOS(.v27)],
    products: [
        .library(
            name: "TrackpadKit",
            targets: [
                "PadModel", "PadEngine", "ConfigStore", "TouchInput", "Actions", "PadViews", "Overlay", "SettingsUI",
            ]
        ),
        .executable(name: "padrecord", targets: ["padrecord"]),
    ],
    targets: [
        .target(name: "PadModel", resources: [.copy("Resources")]),
        .target(name: "PadEngine", dependencies: ["PadModel"]),
        .target(name: "ConfigStore", dependencies: ["PadModel"]),
        .target(name: "TouchInput", dependencies: ["PadModel"]),
        .target(name: "Actions", dependencies: ["PadModel"]),
        .target(name: "PadViews", dependencies: ["PadModel"], swiftSettings: ui),
        .target(name: "Overlay", dependencies: ["PadModel", "PadViews"], swiftSettings: ui),
        .target(
            name: "SettingsUI",
            dependencies: ["PadModel", "PadEngine", "ConfigStore", "PadViews"],
            swiftSettings: ui
        ),
        .executableTarget(name: "padrecord", dependencies: ["PadModel", "TouchInput"]),

        .target(
            name: "PadTesting",
            dependencies: ["PadModel"],
            path: "Tests/PadTesting",
            resources: [.copy("sample.json")]
        ),
        .testTarget(name: "PadModelTests", dependencies: ["PadModel", "PadTesting"]),
        .testTarget(name: "PadEngineTests", dependencies: ["PadEngine", "PadTesting"]),
        .testTarget(name: "ConfigStoreTests", dependencies: ["ConfigStore"]),
        .testTarget(name: "TouchInputTests", dependencies: ["TouchInput", "PadTesting"]),
        .testTarget(name: "ActionsTests", dependencies: ["Actions"]),
        .testTarget(name: "PadViewsTests", dependencies: ["PadViews"], swiftSettings: ui),
        .testTarget(name: "OverlayTests", dependencies: ["Overlay"], swiftSettings: ui),
        .testTarget(
            name: "SettingsUITests",
            dependencies: ["SettingsUI", "PadEngine", "PadTesting"],
            swiftSettings: ui
        ),
        .testTarget(
            name: "ReplayTests",
            dependencies: ["PadModel", "PadEngine", "PadTesting"],
            resources: [.copy("Traces")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
