// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "ClassicgramCore",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "ClassicgramCore", targets: ["ClassicgramCore"]),
    ],
    dependencies: [
        .package(path: "../TDLibSwift"),
    ],
    targets: [
        .target(
            name: "ClassicgramCore",
            dependencies: [
                .product(name: "TDLibSwift", package: "TDLibSwift"),
            ]
        ),
        .testTarget(
            name: "ClassicgramCoreTests",
            dependencies: ["ClassicgramCore"]
        ),
    ]
)
