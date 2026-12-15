// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "ClassicgramCore",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "ClassicgramCore", targets: ["ClassicgramCore"]),
        .library(name: "ClassicgramCoreTesting", targets: ["ClassicgramCoreTesting"]),
    ],
    dependencies: [
        .package(path: "../TDLibSwift"),
    ],
    targets: [
        .target(
            name: "ClassicgramCore",
            dependencies: [
                .product(name: "TDLibSwift", package: "TDLibSwift"),
            ],
            resources: [
                .process("Resources"),
            ]
        ),
        .target(
            name: "ClassicgramCoreTesting",
            dependencies: [
                .product(name: "TDLibSwift", package: "TDLibSwift"),
            ]
        ),
        .testTarget(
            name: "ClassicgramCoreTests",
            dependencies: ["ClassicgramCore", "ClassicgramCoreTesting"]
        ),
    ]
)
