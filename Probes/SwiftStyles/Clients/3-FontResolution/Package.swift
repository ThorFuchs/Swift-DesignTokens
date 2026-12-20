// swift-tools-version: 6.1
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// Client 3: the compatibility facade with FontResolution explicitly enabled.
// Enabling a trait on a dependency needs tools 6.1 in this manifest.
let package = Package(
    name: "FontClient",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    dependencies: [.package(path: "../../Styles", traits: ["FontResolution"])],
    targets: [
        .target(name: "FontClient", dependencies: [.product(name: "DesignTokens", package: "Styles")]),
        .testTarget(name: "FontClientTests", dependencies: ["FontClient"]),
    ],
    swiftLanguageModes: [.v6]
)
