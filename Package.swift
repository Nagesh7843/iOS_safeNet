// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SafeNetCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "SafeNetCore",
            targets: ["SafeNetCore"]
        )
    ],
    targets: [
        .target(
            name: "SafeNetCore",
            path: "SafeNet",
            sources: [
                "Models/DomainModels.swift",
                "Services/DomainPolicyEngine.swift"
            ]
        ),
        .testTarget(
            name: "SafeNetCoreTests",
            dependencies: ["SafeNetCore"],
            path: "SafeNetTests",
            sources: [
                "DomainPolicyEngineTests.swift",
                "StrictLockAndCooldownTests.swift"
            ]
        )
    ]
)
