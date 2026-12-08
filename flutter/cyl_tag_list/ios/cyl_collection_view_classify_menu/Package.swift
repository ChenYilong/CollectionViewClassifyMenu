// swift-tools-version: 5.9
//
//  Package.swift
//  cyl_collection_view_classify_menu
//
//  The plugin under Swift Package Manager: Flutter's FlutterFramework and the core library, this repository's
//  Package.swift (the repository root is four folders up). CocoaPods users keep cyl_collection_view_classify_menu.podspec.
//

import Foundation
import PackageDescription

// [local core] Flutter reaches this package through a symbolic link (ios/Flutter/ephemeral/Packages/.packages/), where
// "../../../.." is not this repository: resolve the link first. scripts/flutter-release.sh removes these lines.
let repositoryRoot = URL(fileURLWithPath: Context.packageDirectory).resolvingSymlinksInPath()
    .appendingPathComponent("../../../..").standardized.path
// [local core end]

let package = Package(
    name: "cyl_collection_view_classify_menu",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "cyl-collection-view-classify-menu", targets: ["cyl_collection_view_classify_menu"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        .package(name: "CollectionViewClassifyMenu", path: repositoryRoot)
    ],
    targets: [
        .target(
            name: "cyl_collection_view_classify_menu",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
