// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacArchiveActions",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "archive-tool", targets: ["ArchiveTool"])
    ],
    targets: [
        .executableTarget(
            name: "ArchiveTool",
            path: "Sources/ArchiveTool"
        )
    ]
)
