// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "GoScope",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .library(name: "GoScopeCore", targets: ["GoScopeCore"]),
        .library(name: "GoScopeData", targets: ["GoScopeData"]),
        .executable(name: "GoScope", targets: ["GoScopeApp"])
    ],
    targets: [
        .target(name: "GoScopeCore"),
        .target(name: "GoScopeData", dependencies: ["GoScopeCore"]),
        .target(
            name: "GoScopeTestSupport",
            dependencies: ["GoScopeCore"],
            resources: [.process("Resources")]
        ),
        .executableTarget(
            name: "GoScopeApp",
            dependencies: ["GoScopeCore", "GoScopeData"]
        ),
        .testTarget(
            name: "GoScopeCoreTests",
            dependencies: ["GoScopeCore", "GoScopeTestSupport"]
        ),
        .testTarget(
            name: "GoScopeDataTests",
            dependencies: ["GoScopeData", "GoScopeTestSupport"]
        )
    ],
    swiftLanguageModes: [.v5]
)
