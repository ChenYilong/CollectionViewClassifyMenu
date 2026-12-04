// swift-tools-version: 6.1
//
//  [EN] The SwiftPM dependencies of Example/CYLMenuExample, prepared for its move from CocoaPods (docs/instructions/examples.md,
//       "Example/CYLMenuExample waits for mirror 1.100.3"). Not used by the Xcode project yet; `scripts/spm-build.sh` builds it
//       (step `override`) so the clash fix is checked on macOS now:
//       - CYLSearchViewController-Swift depends on the mirror CollectionViewClassifyMenu-Swift, and so does this package (by URL).
//         A package by URL is replaced by a local root package of the same identity (the last path component, lowercased:
//         `collectionviewclassifymenu-swift`), which an Xcode workspace or project provides; a path dependency of a
//         non-root package is not enough (SwiftPM: "Conflicting identity", seen on CI 2026-12-04). So the build has one
//         CollectionViewClassifyMenu module, from this checkout. `scripts/spm-build.sh` (step `override`) checks it with a
//         generated workspace; the Example's Xcode project will add `.example-packages/CollectionViewClassifyMenu-Swift`.
//       - The tab bar mirror with Lottie and Rive (1.100.2). When 1.100.3 is published: `from: "1.100.3"` and add "PAG" and
//         "SVGA" (traits replace the defaults; PAG clones about 365 MB of pag-ios), then the Xcode project uses this package and
//         the Podfile goes.
//  [CN] Example/CYLMenuExample 的 SwiftPM 依赖，为其从 CocoaPods 迁出而准备（docs/instructions/examples.md「Example/CYLMenuExample
//       waits for mirror 1.100.3」）。Xcode 工程尚未使用；`scripts/spm-build.sh` 编译它（`override` 步骤），从而现在就在 macOS 上
//       检查包冲突的解决办法：
//       - CYLSearchViewController-Swift 与本包都按 URL 依赖镜像 CollectionViewClassifyMenu-Swift。按 URL 的包会被身份相同
//         （路径最后一段的小写：`collectionviewclassifymenu-swift`）的本地根包替换，根包由 Xcode workspace 或工程提供；非根包的
//         路径依赖不行（SwiftPM 报 "Conflicting identity"，2026-12-04 CI）。因此构建中只有一个来自本 checkout 的
//         CollectionViewClassifyMenu 模块。`scripts/spm-build.sh`（`override` 步骤）用生成的 workspace 检查；Example 的 Xcode 工程将加入
//         `.example-packages/CollectionViewClassifyMenu-Swift`。
//       - TabBar 镜像开启 Lottie 与 Rive（1.100.2）。1.100.3 发布后：改为 `from: "1.100.3"` 并加上 "PAG"、"SVGA"（trait 会替换默认值；
//         PAG 会多克隆约 365 MB 的 pag-ios），然后 Xcode 工程改用本包并删除 Podfile。
//
import PackageDescription

let package = Package(
    name: "CYLMenuExampleDependencies",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "CYLMenuExampleKit", targets: ["CYLMenuExampleKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", from: "1.0.1"),
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.2", traits: ["Lottie", "Rive"]),
        .package(url: "https://github.com/ChenYilong/CYLSearchViewController-Swift.git", from: "0.1.0"),
        // [EN] The engines of the traits above, also as direct dependencies: with mirror 1.100.2, a package reached only through a
        //      trait-conditioned product stays unresolved ("exhausted attempts ... 'rive-ios'"; CI and Swift 6.2.1, 2026-12-04).
        //      Same requirements as the mirror. Remove them once the mirror resolves its trait dependencies by itself.
        // [CN] 上面 trait 对应的引擎也作为直接依赖：镜像 1.100.2 中只经带 trait 条件的 product 引入的包无法解析（"exhausted attempts ...
        //      'rive-ios'"；2026-12-04 CI 与 Swift 6.2.1）。版本要求与镜像相同。镜像能自行解析 trait 依赖后删除。
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.5.1"),
        .package(url: "https://github.com/rive-app/rive-ios.git", from: "6.29.0")
    ],
    targets: [
        .target(name: "CYLMenuExampleKit", dependencies: [
            .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift"),
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
            .product(name: "CYLSearchViewController", package: "CYLSearchViewController-Swift"),
            .product(name: "Lottie", package: "lottie-spm"),
            .product(name: "RiveRuntime", package: "rive-ios")
        ])
    ],
    swiftLanguageModes: [.v5]
)
