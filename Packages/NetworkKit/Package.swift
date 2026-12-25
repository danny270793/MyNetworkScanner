// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "NetworkKit",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [
        .library(name: "NetworkKit", targets: ["NetworkKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/supabase/supabase-swift.git", from: "2.5.0"),
    ],
    targets: [
        .target(
            name: "NetworkKit",
            dependencies: [.product(name: "Supabase", package: "supabase-swift")],
            resources: [.copy("Resources/oui.tsv")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "NetworkKitTests",
            dependencies: ["NetworkKit"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
