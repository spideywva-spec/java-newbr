// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BlackRussiaCore",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(name: "BlackRussiaCore", targets: ["BlackRussiaCore"])
    ],
    targets: [
        .target(name: "BlackRussiaCore"),
        .testTarget(
            name: "BlackRussiaCoreTests",
            dependencies: ["BlackRussiaCore"]
        )
    ]
)
