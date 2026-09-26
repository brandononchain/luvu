// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LuvuCore",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "LuvuCore", targets: ["LuvuCore"])
    ],
    targets: [
        .target(name: "LuvuCore"),
        .testTarget(name: "LuvuCoreTests", dependencies: ["LuvuCore"])
    ]
)
