// swift-tools-version: 6.1
//
// [EN] The animation engines of the React Native example under Swift Package Manager. A library cannot choose its app's
//      players, and Swift Package Manager enables the union of the traits every dependent asks for: this package asks the
//      tab bar mirror for Lottie (its default trait) plus the Rive and SVGA players, the engines the example's animated tags
//      use (CocoaPods pulled the same three). React Native's autolinker adds it to the app (package.json
//      `swiftpmConfig.modules`), as the Flutter example's CYLTabBarTraits does for Flutter.
// [CN] React Native 示例在 Swift Package Manager 下的动画引擎。库不能替 App 选择播放器，而 Swift Package Manager 启用所有依赖方
//      所要 trait 的并集：本包向 tab bar 镜像要 Lottie（默认 trait）以及 Rive 与 SVGA 播放器，即示例动效标签使用的引擎（CocoaPods
//      时也是这三个）。React Native 的 autolinker 把它加入 App（package.json 的 `swiftpmConfig.modules`），与 Flutter 示例的
//      CYLTabBarTraits 相同。
import PackageDescription

let package = Package(
    name: "CYLTabBarTraits",
    platforms: [.iOS("15.1")],
    products: [.library(name: "CYLTabBarTraits", targets: ["CYLTabBarTraits"])],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.101.2",
                 traits: [.defaults, "Rive", "SVGA"])
    ],
    targets: [
        .target(name: "CYLTabBarTraits",
                dependencies: [.product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift")])
    ]
)
