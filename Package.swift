// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "OfflineKit",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [
        .library(name: "OfflineKit", targets: ["OfflineKit"]),
        .executable(name: "outbox", targets: ["Demo"])
    ],
    targets: [
        .target(name: "OfflineKit"),
        .executableTarget(name: "Demo", dependencies: ["OfflineKit"]),
        .testTarget(name: "OfflineKitTests", dependencies: ["OfflineKit"])
    ]
)
