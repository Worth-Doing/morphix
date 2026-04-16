// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Morphix",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Morphix", targets: ["Morphix"])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-markdown.git", from: "0.4.0")
    ],
    targets: [
        .target(name: "Utilities"),
        .target(
            name: "ConversionDomain",
            dependencies: ["Utilities"]
        ),
        .target(
            name: "FileInspectionEngine",
            dependencies: ["ConversionDomain", "Utilities"]
        ),
        .target(
            name: "URLImportEngine",
            dependencies: ["ConversionDomain", "Utilities"]
        ),
        .target(
            name: "JobQueueEngine",
            dependencies: ["ConversionDomain", "Utilities"]
        ),
        .target(
            name: "PersistenceStores",
            dependencies: ["ConversionDomain", "Utilities"]
        ),
        .target(
            name: "ConversionAdapters",
            dependencies: [
                "ConversionDomain",
                "Utilities",
                "FileInspectionEngine",
                "URLImportEngine",
                .product(name: "Markdown", package: "swift-markdown")
            ]
        ),
        .target(
            name: "ConversionEngine",
            dependencies: [
                "ConversionDomain",
                "ConversionAdapters",
                "JobQueueEngine",
                "FileInspectionEngine",
                "URLImportEngine",
                "Utilities"
            ]
        ),
        .target(
            name: "DesignSystem",
            dependencies: ["Utilities"]
        ),
        .target(
            name: "AppCore",
            dependencies: [
                "ConversionDomain",
                "ConversionEngine",
                "ConversionAdapters",
                "JobQueueEngine",
                "FileInspectionEngine",
                "URLImportEngine",
                "PersistenceStores",
                "Utilities"
            ]
        ),
        .executableTarget(
            name: "Morphix",
            dependencies: ["AppCore", "DesignSystem", "ConversionDomain", "Utilities"]
        )
        // Tests target intentionally omitted: Command Line Tools–only installs
        // don't ship XCTest/Testing modules. Add back with `.testTarget(...)`
        // if you have a full Xcode install and want to run `swift test`.
        // See Tests/MorphixTests/DomainTests.swift for a Swift Testing starter.
    ]
)
