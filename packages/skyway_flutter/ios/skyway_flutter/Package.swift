// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "skyway_flutter",
    platforms: [
        .iOS("14.0")
    ],
    products: [
        .library(name: "skyway-flutter", targets: ["skyway_flutter"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(url: "https://github.com/skyway/ios-sdk.git", exact: "3.3.0")
    ],
    targets: [
        .target(
            name: "skyway_flutter",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "SkyWayRoom", package: "ios-sdk")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)