// swift-tools-version: 6.0
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// Swift-DesignTokens is the semantic bridge of the Swift diagram family:
// W3C design tokens (DTCG), themes and the resolver. Tokens refer by id to
// font families in Swift-Fonts (through Swift-Typography) and to colours,
// gradients and patterns in Swift-Color. It holds no assets itself.
//
//   Swift-Fonts → Swift-Typography ─┐
//                 Swift-Color ──────┴→ Swift-DesignTokens → Swift-DiagramKit → engines → Swift-Diagrams
let package = Package(
    name: "Swift-DesignTokens",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    products: [
        .library(name: "DesignTokens", targets: ["DesignTokens"]),
    ],
    dependencies: [
        // CT-D01 candidate: Swift-Typography main with the public FaceResolver (CT-T01F/H), which pins
        // Swift-Fonts 3c2d246. Revision pin for integration only; return to semver after the release train.
        .package(url: "https://github.com/ThorFuchs/Swift-Typography.git", revision: "65d86b515fd4461f658757a0da6f73ff8c0497b3"),
        .package(url: "https://github.com/ThorFuchs/Swift-Color.git", from: "0.1.0"),
    ],
    targets: [
        .target(name: "DesignTokens", dependencies: [
            .product(name: "Typography", package: "Swift-Typography"),
            .product(name: "ColorKit", package: "Swift-Color"),
            .product(name: "Paint", package: "Swift-Color"),
        ], resources: [.copy("Resources")]),
        .testTarget(name: "DesignTokensTests", dependencies: ["DesignTokens"]),
    ],
    swiftLanguageModes: [.v6]
)
