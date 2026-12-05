// swift-tools-version: 6.1
//
//  [EN] The native iOS examples' tab bar dependency (CollectionViewClassifyMenu.xcodeproj, Example-Swift), declared in a manifest (docs/instructions/examples.md, "iOS examples and CI use
//       Swift Package Manager"): the mirror CYLTabBarController-Swift by version, with its default trait Lottie on, as the old
//       Podfile's CYLAnimatedItem/LottieSwift subspec. Same URL as the root Package.swift: one URL per dependency graph.
//  [CN] 原生 iOS 示例（CollectionViewClassifyMenu.xcodeproj、Example-Swift）的 TabBar 依赖，写在清单里（docs/instructions/examples.md「iOS examples and CI use Swift Package
//       Manager」）：按版本依赖镜像 CYLTabBarController-Swift，开启默认 trait Lottie，对应旧 Podfile 的 CYLAnimatedItem/LottieSwift
//       子库。与根目录 Package.swift 使用同一个 URL：同一依赖图里只有一个 URL。
//
import PackageDescription

let package = Package(
    name: "CYLExampleDependencies",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "CYLExampleTabBar", targets: ["CYLExampleTabBar"])
    ],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.2")
    ],
    targets: [
        .target(name: "CYLExampleTabBar", dependencies: [
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")
        ])
    ],
    swiftLanguageModes: [.v5]
)
