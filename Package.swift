// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AdventCalendar",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "AdventCalendar",
            path: "Sources/AdventCalendar"
        )
    ]
)
