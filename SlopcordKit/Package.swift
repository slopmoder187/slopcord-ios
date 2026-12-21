// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SlopcordKit",
    platforms: [.iOS(.v18), .macOS(.v15), .watchOS(.v11)],
    products: [
        .library(name: "SlopcordKit", targets: ["SlopcordKit"]),
        .library(name: "SlopcordKitShared", type: .dynamic, targets: ["SlopcordKit"]),
    ],
    targets: [
        .target(name: "SlopcordKit"),
        .testTarget(name: "SlopcordKitTests", dependencies: ["SlopcordKit"]),
    ]
)
