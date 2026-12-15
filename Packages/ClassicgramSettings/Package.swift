// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "ClassicgramSettings",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "ClassicgramSettings", targets: ["ClassicgramSettings"]),
    ],
    dependencies: [
        .package(path: "../TDLibSwift"),
        .package(path: "../ClassicgramCore"),
        .package(path: "../ClassicgramStyle"),
    ],
    targets: [
        .target(
            name: "ClassicgramSettings",
            dependencies: [
                .product(name: "TDLibSwift", package: "TDLibSwift"),
                .product(name: "ClassicgramCore", package: "ClassicgramCore"),
                .product(name: "ClassicgramStyle", package: "ClassicgramStyle"),
            ]
        ),
        .testTarget(
            name: "ClassicgramSettingsTests",
            dependencies: [
                "ClassicgramSettings",
                .product(name: "TDLibSwift", package: "TDLibSwift"),
                .product(name: "ClassicgramCore", package: "ClassicgramCore"),
                .product(name: "ClassicgramCoreTesting", package: "ClassicgramCore"),
            ]
        ),
    ]
)
