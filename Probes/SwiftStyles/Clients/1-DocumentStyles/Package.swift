// swift-tools-version: 6.0
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

// Client 1: the isolated model client. Imports only DocumentStyles. Its own
// manifest stays on tools 6.0; the toolchain must still read the 6.1 Styles manifest.
let package = Package(
    name: "ModelClient",
    platforms: [.macOS(.v15), .iOS(.v18), .visionOS(.v2)],
    dependencies: [.package(path: "../../Styles")],
    targets: [
        .target(name: "ModelClient", dependencies: [.product(name: "DocumentStyles", package: "Styles")]),
        .testTarget(name: "ModelClientTests", dependencies: ["ModelClient"]),
    ],
    swiftLanguageModes: [.v6]
)
