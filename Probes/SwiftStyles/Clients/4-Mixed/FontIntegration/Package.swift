// swift-tools-version: 6.1
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// A dependency of client 4 that switches FontResolution on for the shared Styles package.
let package = Package(
    name: "FontIntegration",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    products: [.library(name: "FontIntegration", targets: ["FontIntegration"])],
    dependencies: [.package(path: "../../../Styles", traits: ["FontResolution"])],
    targets: [
        .target(name: "FontIntegration", dependencies: [.product(name: "DesignTokens", package: "Styles")]),
    ],
    swiftLanguageModes: [.v6]
)
