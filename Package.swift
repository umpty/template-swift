// swift-tools-version: 6.4

import PackageDescription

let settings: [SwiftSetting] = [
  .treatAllWarnings(as: .error),
  .strictMemorySafety(),
  .enableUpcomingFeature("ExistentialAny"),
  .enableUpcomingFeature("ImmutableWeakCaptures"),
  .enableUpcomingFeature("InferIsolatedConformances"),
  .enableUpcomingFeature("InternalImportsByDefault"),
  .enableUpcomingFeature("MemberImportVisibility"),
  .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
]

let package = Package(
  name: "template-swift",
  platforms: [.macOS(.v15)],
  products: [
    .library(
      name: "TemplateSwift",
      targets: ["TemplateSwift"]
    ),
    .executable(
      name: "template-swift",
      targets: ["TemplateSwiftCLI"]
    ),
  ],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.2"),
    .package(url: "https://github.com/apple/swift-system", from: "1.9.1"),
  ],
  targets: [
    .target(
      name: "TemplateSwift",
      swiftSettings: settings
    ),
    .executableTarget(
      name: "TemplateSwiftCLI",
      dependencies: [
        "TemplateSwift",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "SystemPackage", package: "swift-system"),
      ],
      swiftSettings: settings
    ),
    .testTarget(
      name: "TemplateSwiftTests",
      dependencies: ["TemplateSwift"],
      swiftSettings: settings
    ),
    .testTarget(
      name: "TemplateSwiftCLITests",
      dependencies: ["TemplateSwiftCLI"],
      swiftSettings: settings
    ),
  ],
  swiftLanguageModes: [.v6]
)
