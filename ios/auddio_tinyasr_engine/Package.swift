// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "auddio_tinyasr_engine",
    platforms: [
        .iOS("16.4")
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
            url: "https://github.com/ketanchoyal/auddio_tinyasr_engine/releases/download/tinyasr-v0.0.1/libauddio_tinyasr_ios.xcframework.zip",
            checksum: "7639f9aaaafab7f965d319cc8f77932e5d20448cf556bc1903121e5aeb97d0c7"
        )
    ]
)
