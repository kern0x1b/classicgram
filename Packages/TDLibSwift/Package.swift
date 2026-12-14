// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "TDLibSwift",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    products: [
        .library(name: "TDLibSwift", targets: ["TDLibSwift"]),
    ],
    dependencies: [
        .package(name: "tl2swift", path: "../../tools/tl2swift"),
    ],
    targets: [
        .plugin(
            name: "TDLibCodegen",
            capability: .buildTool(),
            dependencies: [
                .product(name: "tl2swift", package: "tl2swift"),
            ]
        ),
        .target(
            name: "TDLibSwift",
            plugins: [
                .plugin(name: "TDLibCodegen"),
            ]
        ),
        .testTarget(
            name: "TDLibSwiftTests",
            dependencies: ["TDLibSwift"]
        ),
    ]
)
