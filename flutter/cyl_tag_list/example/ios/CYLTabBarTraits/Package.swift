// swift-tools-version: 6.1
//
// [EN] Flutter cannot pass traits to a plugin's dependency, and Swift Package Manager enables the union of the traits every
//      dependent asks for: this package only asks the tab bar mirror for the Rive and SVGA players (CYLTabBarController,
//      docs/Flutter-Component.md, step 3). The Runner target depends on it.
// [CN] Flutter 无法给插件的依赖传 trait，而 SwiftPM 取所有依赖方所要 trait 的并集：本包只向 tab bar 镜像要 Rive 与 SVGA 播放器
//      （CYLTabBarController 的 docs/Flutter-Component.md 第 3 步）。Runner target 依赖它。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.0")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.6",
                 traits: [.defaults, "Rive", "SVGA"])
    ],
    targets: [
        .target(name: "CYLTabBarTraits",
                dependencies: [.product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")])
    ]
)
