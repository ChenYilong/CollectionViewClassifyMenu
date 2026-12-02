// swift-tools-version: 6.1
//
//  [EN] Example-SPM's tab bar dependency, declared in a manifest so it can say `traits: []`: an Xcode project's package
//       reference cannot name traits, so a direct reference to the mirror would turn on its default trait `Lottie` and
//       download lottie-spm (the example step measured 136 MB of repositories instead of 43 MB). Same URL and revision as
//       the root Package.swift: one URL per dependency graph. The demo uses no animation engine.
//  [CN] Example-SPM 的 TabBar 依赖，写在清单里以便声明 `traits: []`：Xcode 工程的包引用不能指定 trait，直接引用镜像会开启
//       默认 trait `Lottie` 并下载 lottie-spm（example 步骤实测 repositories 为 136 MB，而不是 43 MB）。URL 与 revision 与根目录
//       Package.swift 相同：同一依赖图里只有一个 URL。本示例不使用动效引擎。
//
import PackageDescription

let package = Package(
    name: "CYLSPMExampleDependencies",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "CYLSPMExampleTabBar", targets: ["CYLSPMExampleTabBar"])
    ],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git",
                 revision: "65c6160c24d3fe58b4c4ba5645d1471832d9eaca",
                 traits: [])
    ],
    targets: [
        .target(name: "CYLSPMExampleTabBar", dependencies: [
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift")
        ])
    ],
    swiftLanguageModes: [.v5]
)
