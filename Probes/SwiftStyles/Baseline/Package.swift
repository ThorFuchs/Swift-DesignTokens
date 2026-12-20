// swift-tools-version: 6.0
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// Control consumer on Swift tools 6.0: the published DesignTokens product at the
// main revision the probe started from. It writes the golden Codable samples the
// compatibility facade must reproduce byte for byte.
let package = Package(
    name: "BaselineGolden",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    dependencies: [
        .package(url: "https://github.com/ThorFuchs/Swift-DesignTokens.git",
                 revision: "c8b2f105cb5439fea97fb23048e5b6461308c345"),
        // Named only so the sample file can import the public types it spells.
        .package(url: "https://github.com/ThorFuchs/Swift-Typography.git", from: "0.1.0"),
        .package(url: "https://github.com/ThorFuchs/Swift-Color.git", from: "0.1.0"),
    ],
    targets: [
        .executableTarget(name: "BaselineGolden", dependencies: [
            .product(name: "DesignTokens", package: "Swift-DesignTokens"),
            .product(name: "Typography", package: "Swift-Typography"),
            .product(name: "ColorKit", package: "Swift-Color"),
            .product(name: "Paint", package: "Swift-Color"),
        ]),
    ],
    swiftLanguageModes: [.v6]
)
