// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WaterKit",
    platforms: [
        .iOS(.v17),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "WaterKit", targets: ["WaterKit"])
    ],
    targets: [
        .target(name: "WaterKit")
    ]
)
