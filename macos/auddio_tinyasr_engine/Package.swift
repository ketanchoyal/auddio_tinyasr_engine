// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "auddio_tinyasr_engine",
    platforms: [
        .macOS("13.0")
    ],
    products: [
        .library(
            name: "auddio-tinyasr-engine",
            targets: ["auddio_tinyasr_engine"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "auddio_tinyasr_engine",
            dependencies: [
                .target(name: "auddio_tinyasr")
            ],
            path: "Sources"
        ),
        .binaryTarget(
            name: "auddio_tinyasr",
            url: "https://github.com/ketanchoyal/auddio_tinyasr_engine/releases/download/tinyasr-v0.0.1/libauddio_tinyasr_macos.xcframework.zip",
            checksum: "198b4462362635b01818554b687b179eb1d7d811761b9df63cf03333dff6eb6e"
        )
    ]
)
