// swift-tools-version: 5.7
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "WebViewInspector",
    platforms: [
        .iOS(.v15),
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "WebViewInspector",
            targets: ["WebViewInspector"]
        ),
    ],
    dependencies: [
        // No external dependencies - pure Swift with WebKit only
    ],
    targets: [
        .target(
            name: "WebViewInspector",
            dependencies: [],
            path: "Sources/WebViewInspector",
            resources: [
                // Future: add resources if needed for UI assets
            ]
        ),
        .testTarget(
            name: "WebViewInspectorTests",
            dependencies: ["WebViewInspector"],
            path: "Tests/WebViewInspectorTests"
        ),
    ]
)
