// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TeleprompterKit",
    platforms: [.iOS("27.0"), .macOS("26.0")],
    products: [
        .library(name: "TeleprompterCore", targets: ["TeleprompterCore"]),
        .library(name: "SpeechEngines", targets: ["SpeechEngines"]),
        .library(name: "TeleprompterBench", targets: ["TeleprompterBench"]),
        .executable(name: "tpbench", targets: ["tpbench"]),
    ],
    dependencies: [
        // ASR only: no TTS, diarization or text-normalization engine.
        .package(url: "https://github.com/FluidInference/FluidAudio.git", from: "0.18.8", traits: []),
        .package(url: "https://github.com/moonshine-ai/moonshine-swift.git", from: "0.1.6"),
    ],
    targets: [
        .target(
            name: "TeleprompterCore",
            resources: [.copy("Resources/teleprompter-core.js"), .copy("Resources/SOURCE")]
        ),
        .target(
            name: "SpeechEngines",
            dependencies: [
                "TeleprompterCore",
                "FluidAudio",
                .product(name: "MoonshineVoice", package: "moonshine-swift"),
            ]
        ),
        .target(name: "TeleprompterBench", dependencies: ["TeleprompterCore", "SpeechEngines"]),
        .executableTarget(name: "tpbench", dependencies: ["TeleprompterBench"]),
        .testTarget(
            name: "TeleprompterCoreTests",
            dependencies: ["TeleprompterCore"],
            resources: [.copy("Resources/fixtures.json")]
        ),
        .testTarget(name: "SpeechEnginesTests", dependencies: ["SpeechEngines", "TeleprompterBench"]),
    ]
)
