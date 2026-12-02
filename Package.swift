// swift-tools-version: 6.1
//
//  Package.swift
//  CollectionViewClassifyMenu
//
//  The core library as a Swift package: the sources and resources of CollectionViewClassifyMenu.podspec under
//  CollectionViewClassifyMenu/, without the demo app's files. The resources are the package's bundle (Bundle.module),
//  which CYLMenuResources.bundle returns under SwiftPM. TagCollectionView's CYLTagView is CocoaPods only for now.
//
//  Tools version 6.1 is needed for package traits: the CYLTabBarController dependency below is written with
//  `traits: []` (see there). A Swift 5.9 manifest cannot do that, so Xcode 16.3 / Swift 6.1 is the minimum. Tools
//  6.x would switch the target to the Swift 6 language mode, which the sources are not written for, so the package
//  keeps `swiftLanguageModes: [.v5]` (the podspec's `swift_version` is 5.9).
//

import PackageDescription

let package = Package(
    name: "CollectionViewClassifyMenu",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(name: "CollectionViewClassifyMenu", targets: ["CollectionViewClassifyMenu"])
    ],
    dependencies: [
        // CYLTagButton subclasses CYLTabBarController's CYLAnimatedItemView (the CocoaPods subspec
        // CYLTabBarController/CYLAnimatedItem; guide:
        // https://github.com/ChenYilong/CYLTabBarController/blob/feat/cross-platform-components/docs/Animated-Item.md),
        // pinned to source commit e700ee145b8c2d6f4d140b141ff595d4eb6955cb. The Podfiles pin 543073de, whose package
        // sources are the same (it changed only upstream's own pins); this moves to 543073de once the mirror syncs it. Its Swift
        // package's `CYLAnimatedItem` product is the component on its own (the view, its resources and the animation
        // engine), without the tab bar.
        //
        // Why this URL: CYLTabBarController-Swift is the source mirror of CYLTabBarController (only Package.swift,
        // CYLTabBarController/, LICENSE and README.md, about 2.6 MB), so SwiftPM does not clone the whole repository
        // (about 291 MB). The revision is the mirror's commit "Sync from CYLTabBarController@e700ee14", not the
        // main repository's commit ID. An app that also uses the CYLTabBarController package must use the same
        // mirror URL and revision, or SwiftPM reports two different revision-based requirements.
        //
        // Why `traits: []`: this library uses no animation engine, so no Lottie package (lottie-spm) is downloaded or
        // built because of it. An app that wants animated tags adds an engine through its own dependency on the
        // CYLTabBarController package (default trait `Lottie`); SwiftPM unions the traits of all requirements.
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git",
                 revision: "e7819427f7fd5e978274bb33235eaae1bc8de10d",
                 traits: [])
    ],
    targets: [
        .target(
            name: "CollectionViewClassifyMenu",
            dependencies: [
                .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift")
            ],
            path: "CollectionViewClassifyMenu",
            exclude: [
                "Class/ClassifyMenu/Controller/CYLDemoDataSource.swift",
                "Class/ClassifyMenu/Controller/CYLFilterDemoViewController.swift",
                "Class/ClassifyMenu/Controller/CYLMainViewController.swift",
                "Class/Other/Symtem/CYLAppDelegate.swift",
                "Class/Other/Symtem/CYLDemoLocalization.swift",
                "Class/Other/Symtem/CYLClassifyMenuDemo.bundle",
                "Class/Other/Symtem/Base.lproj",
                "Class/Other/Symtem/Info.plist",
                "Class/Other/Tool/CYLDBManager.swift",
                "Class/Other/data.json"
            ],
            resources: [
                .process("Resources/Localization"),
                // The core's images as a folder bundle (CYLMenuResources.imagesBundle).
                .copy("Resources/CYLClassifyMenuImages.bundle"),
                .copy("Resources/Privacy/PrivacyInfo.xcprivacy"),
                // The license and the third-party notices, in the package's bundle (AGENTS.md).
                .copy("Resources/License")
            ],
            linkerSettings: [
                .linkedFramework("UIKit"),
                .linkedFramework("Accelerate"),
                // The tag list cache's database store (CYLTagListCachePolicyDatabase) uses the system SQLite.
                .linkedLibrary("sqlite3")
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
