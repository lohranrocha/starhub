// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "StarHub",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "StarHub", targets: ["StarHub"])
    ],
    targets: [
        .target(name: "StarHubCore", resources: [.copy("Templates")]),
        .executableTarget(name: "StarHub", dependencies: ["StarHubCore"]),
        .testTarget(name: "StarHubCoreTests", dependencies: ["StarHubCore"]),
    ],
    swiftLanguageModes: [.v6]
)
