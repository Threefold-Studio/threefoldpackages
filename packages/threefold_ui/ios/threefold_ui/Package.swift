// swift-tools-version: 5.9
// Swift Package Manager manifest for threefold_ui's iOS side (the comfort
// signals, SOP R11.57). CocoaPods uses ../threefold_ui.podspec instead.

import PackageDescription

let package = Package(
    name: "threefold_ui",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "threefold-ui", targets: ["threefold_ui"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "threefold_ui",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                // Declares that the plugin collects nothing and tracks nothing.
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
