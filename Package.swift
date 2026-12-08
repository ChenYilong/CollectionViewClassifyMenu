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
        // required by version (`from: "1.100.2"`: SwiftPM resolves the newest release, no commit pin). Its Swift
        // package's `CYLAnimatedItem` product is the component on its own (the view, its resources and the animation
        // engine), without the tab bar.
        //
        // Why this URL: CYLTabBarController-Swift is the source mirror of CYLTabBarController (only Package.swift,
        // CYLTabBarController/, LICENSE and README.md, about 2.6 MB), so SwiftPM does not clone the whole repository
        // (about 291 MB). The requirement is a version, so an app that also uses the CYLTabBarController package
        // must use the same mirror URL and a version requirement too: SwiftPM rejects a graph where one package asks
        // for a revision and another for a version.
        //
        // Why `traits: []`: this library uses no animation engine, so no Lottie package (lottie-spm) is downloaded or
        // built because of it. An app that wants animated tags adds an engine through its own dependency on the
        // CYLTabBarController package (default trait `Lottie`); SwiftPM unions the traits of all requirements.
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git",
                 from: "1.100.2",
                 traits: []),
        // CYLTagButton pauses its animation while the user scrolls the list it is in (CYLLifecycleCenter's scroll events).
        // The thin mirror, the same URL as the tab bar mirror's own dependency: one URL per graph (never also
        // CYLDeallocBlockExecutor.git, which gives duplicate targets). Scroll events and `cylObserveScrolling(of:)`: 1.4.0.
        .package(url: "https://github.com/ChenYilong/CYLDeallocBlockExecutor-Swift.git", from: "1.4.0")
    ],
    targets: [
        .target(
            name: "CollectionViewClassifyMenu",
            dependencies: [
                .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift"),
                .product(name: "CYLDeallocBlockExecutor", package: "CYLDeallocBlockExecutor-Swift")
            ],
            path: "CollectionViewClassifyMenu",
            exclude: [
                "Class/ClassifyMenu/Controller/CYLDemoDataSource.swift",
                "Class/ClassifyMenu/Controller/CYLFilterDemoViewController.swift",
                "Class/ClassifyMenu/Controller/CYLMainViewController.swift",
                // The demo app's files (app delegate, Info.plist, launch screen and launch images): never library resources.
                // Its Images.xcassets is a resource (the filter icons cyl_filter_normal / cyl_filter_modified), as in the podspec.
                "Class/Other/Symtem/Base.lproj",
                "Class/Other/Symtem/CYLClassifyMenuDemo.bundle",
                "Class/Other/Symtem/CYLAppDelegate.swift",
                "Class/Other/Symtem/CYLDemoLocalization.swift",
                "Class/Other/Symtem/Info.plist",
                "Class/Other/Symtem/LaunchArt@3x.png",
                "Class/Other/Tool/CYLDBManager.swift",
                "Class/Other/data.json"
            ],
            resources: [
                .process("Resources/Localization"),
                // The core's asset catalog (filter icons and tag backgrounds; the podspec ships it too).
                .process("Class/Other/Symtem/Images.xcassets"),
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
