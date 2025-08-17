// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MenuCLI",
    platforms: [
        .macOS(.v10_15)
    ],
    products: [
        .executable(
            name: "menu",
            targets: ["MenuCLI"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser", from: "1.2.0")
    ],
    targets: [
        .executableTarget(
            name: "MenuCLI",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ]
        )
    ]
)