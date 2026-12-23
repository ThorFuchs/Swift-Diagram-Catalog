// swift-tools-version: 6.2
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

let package = Package(
    name: "Swift-Diagram-Catalog",
    platforms: [.macOS(.v15), .iOS(.v18), .tvOS(.v18), .watchOS(.v11), .visionOS(.v2)],
    products: [
        .library(name: "DiagramProfiles", targets: ["DiagramProfiles"]),
    ],
    dependencies: [
        .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", from: "2.0.0"),
    ],
    targets: [
        .target(
            name: "DiagramProfiles",
            dependencies: [
                .product(name: "JSON", package: "Swift-JSON"),
                .product(name: "JSONSchema", package: "Swift-JSON"),
            ],
            resources: [.copy("Catalog")]
        ),
        .testTarget(
            name: "DiagramProfilesTests",
            dependencies: ["DiagramProfiles", .product(name: "JSON", package: "Swift-JSON"),
                           .product(name: "JSONSchema", package: "Swift-JSON")]
        ),
    ],
    swiftLanguageModes: [.v6]
)
