// swift-tools-version: 6.1
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// Disposable probe of the Swift-Styles product cut (Swift-DesignTokens issue #7).
// Not a release line: nothing here replaces the published DesignTokens product.
//
// Swift tools 6.1 is the floor: package traits (SE-0450) and trait conditions on
// target dependencies first exist in PackageDescription 6.1.
//
//   DocumentStyles            no dependency at all (sources fetched unchanged from
//                             Swift-DocStudio 4b0fbc6 by ../fetch-document-styles.sh)
//   DesignTokensCore          portable DTCG reader            → Swift-Color
//   DocumentStyleTokens       token path → DocumentStyleRole  → DocumentStyles, DesignTokensCore
//   DesignTokens              compatibility facade            → DesignTokensCore
//                             + trait FontResolution          → Swift-Typography → Swift-Fonts
let package = Package(
    name: "Swift-Styles-Probe",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    products: [
        .library(name: "DesignTokensCore", targets: ["DesignTokensCore"]),
        .library(name: "DesignTokens", targets: ["DesignTokens"]),
        .library(name: "DocumentStyles", targets: ["DocumentStyles"]),
        .library(name: "DocumentStyleTokens", targets: ["DocumentStyleTokens"]),
    ],
    traits: [
        .trait(name: "FontResolution",
               description: "Typography edge: TokenValue.font(FontReference), FontBindings and exact-face resolution."),
        .default(enabledTraits: []),
    ],
    dependencies: [
        .package(url: "https://github.com/ThorFuchs/Swift-Color.git", from: "0.1.0"),
        // The CT-D01 candidate (Swift-DesignTokens PR #6) pins the same revision: the public FaceResolver.
        .package(url: "https://github.com/ThorFuchs/Swift-Typography.git",
                 revision: "65d86b515fd4461f658757a0da6f73ff8c0497b3"),
    ],
    targets: [
        .target(name: "DocumentStyles"),
        .target(name: "DesignTokensCore", dependencies: [
            .product(name: "ColorKit", package: "Swift-Color"),
            .product(name: "Paint", package: "Swift-Color"),
        ], resources: [.copy("Resources")]),
        .target(name: "DocumentStyleTokens", dependencies: ["DocumentStyles", "DesignTokensCore"]),
        .target(name: "DesignTokens", dependencies: [
            "DesignTokensCore",
            .product(name: "ColorKit", package: "Swift-Color"),
            .product(name: "Paint", package: "Swift-Color"),
            .product(name: "Typography", package: "Swift-Typography", condition: .when(traits: ["FontResolution"])),
        ], resources: [.copy("Resources")]),
        .testTarget(name: "DocumentStylesTests", dependencies: ["DocumentStyles"]),
        .testTarget(name: "DesignTokensCoreTests", dependencies: ["DesignTokensCore"]),
        .testTarget(name: "DocumentStyleTokensTests", dependencies: ["DocumentStyleTokens"]),
        .testTarget(name: "DesignTokensCompatibilityTests", dependencies: [
            "DesignTokens",
            .product(name: "ColorKit", package: "Swift-Color"),
            .product(name: "Paint", package: "Swift-Color"),
            .product(name: "Typography", package: "Swift-Typography", condition: .when(traits: ["FontResolution"])),
        ]),
    ],
    swiftLanguageModes: [.v6]
)
