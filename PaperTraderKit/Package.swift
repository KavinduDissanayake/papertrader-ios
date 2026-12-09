// swift-tools-version: 6.2
//
// PaperTraderKit
//
// Local Swift package that holds everything that is NOT UI-screen code.
// It is split into three modules so the compiler enforces the layering:
//
//   Domain       → pure business logic. Imports Foundation only.
//   Data         → networking + persistence. Depends on Domain.
//   DesignSystem → reusable SwiftUI components + formatters. No Data access.
//   Utils        → shared helpers with no app knowledge (logging, input patterns). Foundation only.
//
// The App target imports all of them and wires them together in AppContainer.
// `Domain` + `Data` together form the boundary that could move into a
// Kotlin Multiplatform shared module without touching the SwiftUI layer.

import PackageDescription

let package = Package(
    name: "PaperTraderKit",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17)          // SwiftData + @Observable require iOS 17
    ],
    products: [
        .library(name: "Domain",       targets: ["Domain"]),
        .library(name: "Data",         targets: ["Data"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        .library(name: "Utils",        targets: ["Utils"]),
    ],
    dependencies: [
        // HTTP networking. Used ONLY inside Data, behind the `HTTPClient` protocol.
        .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.10.0"),
    ],
    targets: [
        // MARK: - Domain (pure Swift, no frameworks)
        .target(
            name: "Domain",
            resources: [.process("Resources")],   // Localizable.xcstrings for error messages
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")]
        ),
        .testTarget(
            name: "DomainTests",
            dependencies: ["Domain"]
        ),

        // MARK: - Data (REST, WebSocket, SwiftData) → depends on Domain only
        .target(
            name: "Data",
            dependencies: [
                "Domain",
                "Utils",
                .product(name: "Alamofire", package: "Alamofire"),
            ],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")]
        ),
        .testTarget(
            name: "DataTests",
            dependencies: ["Data", "Domain"],
            resources: [.copy("Fixtures")]
        ),

        // MARK: - Utils (logging, input patterns; no app knowledge) → depends on nothing
        .target(
            name: "Utils",
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")]
        ),
        .testTarget(
            name: "UtilsTests",
            dependencies: ["Utils"]
        ),

        // MARK: - DesignSystem (SwiftUI components) → no dependency on Data
        .target(
            name: "DesignSystem",
            dependencies: ["Domain"],     // value types only (ConnectionState, Candle) — never Data
            resources: [.process("Resources")],
            swiftSettings: [.enableUpcomingFeature("ApproachableConcurrency")]
        ),
        .testTarget(
            name: "DesignSystemTests",
            dependencies: ["DesignSystem", "Domain"]
        ),
    ]
)
