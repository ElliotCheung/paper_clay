// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "paper_clay",
  platforms: [.macOS("12.0")],
  products: [
    .library(name: "paper-clay", targets: ["paper_clay"])
  ],
  dependencies: [
    .package(name: "FlutterFramework", path: "../FlutterFramework")
  ],
  targets: [
    .target(
      name: "paper_clay",
      dependencies: [
        .product(name: "FlutterFramework", package: "FlutterFramework")
      ]
    )
  ]
)
