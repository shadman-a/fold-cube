// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FoldCubeGeometry",
    products: [.library(name: "FoldCubeGeometry", targets: ["FoldCubeGeometry"])],
    targets: [
        .target(name: "FoldCubeGeometry", path: "Core"),
        .testTarget(name: "ProjectionTests", dependencies: ["FoldCubeGeometry"], path: "Tests")
    ]
)
