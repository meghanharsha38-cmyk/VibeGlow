// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "VibeGlow",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "VibeGlow", targets: ["VibeGlow"])
    ],
    targets: [
        .executableTarget(
            name: "VibeGlow",
            path: "Sources",
            resources: [
                .process("Resources")
            ]
        )
    ]
)
