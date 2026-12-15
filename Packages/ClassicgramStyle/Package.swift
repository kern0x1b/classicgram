// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "ClassicgramStyle",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "ClassicgramStyle", targets: ["ClassicgramStyle"]),
    ],
    targets: [
        .target(
            name: "ClassicgramStyle",
            resources: [
                .process("Resources"),
            ]
        ),
        .testTarget(
            name: "ClassicgramStyleTests",
            dependencies: ["ClassicgramStyle"]
        ),
    ]
)
