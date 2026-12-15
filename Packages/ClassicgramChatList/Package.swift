// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "ClassicgramChatList",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "ClassicgramChatList", targets: ["ClassicgramChatList"]),
    ],
    dependencies: [
        .package(path: "../TDLibSwift"),
        .package(path: "../ClassicgramCore"),
        .package(path: "../ClassicgramStyle"),
    ],
    targets: [
        .target(
            name: "ClassicgramChatList",
            dependencies: [
                .product(name: "TDLibSwift", package: "TDLibSwift"),
                .product(name: "ClassicgramCore", package: "ClassicgramCore"),
                .product(name: "ClassicgramStyle", package: "ClassicgramStyle"),
            ],
            resources: [
                .process("Resources"),
            ]
        ),
        .testTarget(
            name: "ClassicgramChatListTests",
            dependencies: [
                "ClassicgramChatList",
                .product(name: "TDLibSwift", package: "TDLibSwift"),
                .product(name: "ClassicgramCore", package: "ClassicgramCore"),
                .product(name: "ClassicgramCoreTesting", package: "ClassicgramCore"),
            ]
        ),
    ]
)
