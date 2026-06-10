// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MatrixCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "MatrixCore", targets: ["MatrixCore"])
    ],
    targets: [
        .target(
            name: "MatrixCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "MatrixCoreTests",
            dependencies: ["MatrixCore"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
