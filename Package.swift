// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MacGoRightClicks",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "MacGoRightClicks",
            targets: ["MacGoRightClicks"]),
    ],
    dependencies: [
        .package(url: "https://github.com/tmandry/AXSwift.git", from: "0.3.0")
    ],
    targets: [
        .target(
            name: "MacGoRightClicks",
            dependencies: ["AXSwift"],
            path: "MacGoRightClicks"),
        .testTarget(
            name: "MacGoRightClicksTests",
            dependencies: ["MacGoRightClicks"]),
    ]
)
