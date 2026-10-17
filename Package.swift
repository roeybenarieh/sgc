// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "sgc",
    platforms: [
        .iOS(.v15),
    ],
    products: [
        .library(
            name: "sgc",
            targets: ["sgc"]
        ),
    ],
    targets: [
        .target(
            name: "sgc",
            path: "sgc",
            exclude: ["Assets.xcassets", "DexcomApi/api responses formaing.rtf", "Info.plist"]
        ),
    ]
)
