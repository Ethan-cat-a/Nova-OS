// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NovaOS",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "NovaOS", targets: ["NovaOS"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.10.0")
    ],
    targets: [
        .executableTarget(
            name: "NovaOS",
            dependencies: [.product(name: "Sparkle", package: "Sparkle")],
            path: "Sources",
            sources: ["InsightWeb.swift", "InsightPanel.swift", "Insight.swift", "FlowTools.swift", "CheckpointPicker.swift", "Continuity.swift", "ReadingTracker.swift", "SpaceHome.swift", "Research.swift", "ResearchCanvas.swift", "Recall.swift", "EssentialsUI.swift", "BrowserImport.swift", "LoginVault.swift", "LiveSplit.swift", "ContentBlocker.swift", "DesktopBridge.swift", "Caelvyr.swift", "CaelvyrClient.swift", "Velocity.swift", "Intelligence.swift", "Discovery.swift", "NovaOSApp.swift", "NovaNavigation.swift", "OrbitBrowserTools.swift", "FlowBrowserUI.swift", "FlowState.swift", "MorphDimensionState.swift", "MorphDimensionUI.swift"]
        ),
        .testTarget(name: "NovaOSTests", dependencies: ["NovaOS"], path: "Tests/NovaOSTests")
    ]
)
