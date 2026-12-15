// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CrochetRay",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "CrochetRayCore", targets: ["CrochetRayCore"]),
        .executable(name: "CrochetRayApp", targets: ["CrochetRayApp"])
    ],
    targets: [
        .target(
            name: "CrochetRayCore",
            path: "Sources/CrochetRayCore"
        ),
        .executableTarget(
            name: "CrochetRayApp",
            dependencies: ["CrochetRayCore"],
            path: "Sources/CrochetRayApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
                .linkedFramework("QuartzCore")
            ]
        ),
        .testTarget(
            name: "CrochetRayCoreTests",
            dependencies: ["CrochetRayCore"],
            path: "Tests/CrochetRayCoreTests"
        )
    ]
)
