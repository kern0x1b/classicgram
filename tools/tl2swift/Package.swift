// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "tl2swift",
    products: [
        .executable(name: "tl2swift", targets: ["tl2swift"]),
    ],
    targets: [
        .target(name: "TlParserLib"),
        .executableTarget(name: "tl2swift", dependencies: ["TlParserLib"]),
        .testTarget(name: "TlParserLibTests", dependencies: ["TlParserLib"]),
    ]
)
