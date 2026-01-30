// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ProductRoadmap",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Product Roadmap", targets: ["ProductRoadmap"])
    ],
    dependencies: [
        .package(url: "https://github.com/stephencelis/SQLite.swift.git", from: "0.15.0"),
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.0.0")
    ],
    targets: [
        .executableTarget(
            name: "ProductRoadmap",
            dependencies: [
                .product(name: "SQLite", package: "SQLite.swift"),
                .product(name: "Supabase", package: "supabase-swift")
            ],
            path: "Sources"
        )
    ]
)
