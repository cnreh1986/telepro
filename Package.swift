// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PromptPilot",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "PromptPilotCore", targets: ["PromptPilotCore"]),
        .executable(name: "PromptPilot", targets: ["PromptPilot"])
    ],
    targets: [
        .target(
            name: "PromptPilotCore",
            path: "Sources/PromptPilotCore"
        ),
        .executableTarget(
            name: "PromptPilot",
            dependencies: ["PromptPilotCore"],
            path: "Sources/PromptPilot",
            exclude: ["Resources"],
            swiftSettings: [
                .unsafeFlags(["-parse-as-library"])
            ]
        ),
        .testTarget(
            name: "PromptPilotTests",
            dependencies: ["PromptPilotCore"],
            path: "Tests"
        )
    ]
)
