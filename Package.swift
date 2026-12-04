// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TinycapTouches",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "TinycapTouches", targets: ["TinycapTouches"]),
    ],
    targets: [
        .target(name: "TinycapTouches"),
        .testTarget(name: "TinycapTouchesTests", dependencies: ["TinycapTouches"]),
    ]
)
