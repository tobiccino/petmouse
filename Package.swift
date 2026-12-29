// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PetMouse",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "PetMouse"),
        .testTarget(name: "PetMouseTests", dependencies: ["PetMouse"])
    ]
)
