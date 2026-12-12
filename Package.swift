// swift-tools-version:5.10
// Arpège — séquenceur arpégiateur transposable au clavier, app macOS native (SwiftUI).
import PackageDescription

let package = Package(
    name: "Arpege",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(name: "Arpege", path: "Sources/Arpege"),
    ]
)
