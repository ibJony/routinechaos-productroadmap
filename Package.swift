// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RMLABRoadmap",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "RMLABRoadmap", targets: ["RMLABRoadmap"])
    ],
    dependencies: [
        .package(url: "https://github.com/stephencelis/SQLite.swift.git", from: "0.15.0")
    ],
    targets: [
        .executableTarget(
            name: "RMLABRoadmap",
            dependencies: [
                .product(name: "SQLite", package: "SQLite.swift")
            ],
            path: "Sources"
        )
    ]
)
