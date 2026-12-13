// swift-tools-version: 6.1
//
//  [EN] The SwiftPM dependencies of Example/CYLMenuExample (product CYLMenuExampleKit; the Xcode project links it since
//       2026-12-09, docs/instructions/examples.md). CYLSearchViewController-Swift depends on the mirror
//       CollectionViewClassifyMenu-Swift, and so does this package (by URL); the Xcode project also adds the local root package
//       `.example-packages/CollectionViewClassifyMenu-Swift` (a link to the repository root) of the same identity, which
//       replaces the remote mirror, so the build has one CollectionViewClassifyMenu module, from this checkout (a path
//       dependency of a non-root package is not enough: "Conflicting identity", CI 2026-12-04). The tab bar mirror brings
//       every engine of the Animations tab as traits (traits replace the defaults; PAG clones about 365 MB of pag-ios).
//  [CN] Example/CYLMenuExample 的 SwiftPM 依赖（产品 CYLMenuExampleKit；自 2026-12-09 起 Xcode 工程链接它，见
//       docs/instructions/examples.md）。CYLSearchViewController-Swift 与本包都按 URL 依赖镜像 CollectionViewClassifyMenu-Swift；
//       Xcode 工程另加身份相同的本地根包 `.example-packages/CollectionViewClassifyMenu-Swift`（指向仓库根目录的链接），替换远程镜像，
//       因此构建中只有一个来自本 checkout 的 CollectionViewClassifyMenu 模块（非根包的路径依赖不行：2026-12-04 CI 报
//       "Conflicting identity"）。TabBar 镜像以 trait 提供“动效”Tab 的全部引擎（trait 会替换默认值；PAG 会多克隆约 365 MB 的 pag-ios）。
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
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.101.2", traits: ["Lottie", "Rive", "PAG", "SVGA"]),
        .package(url: "https://github.com/ChenYilong/CYLSearchViewController-Swift.git", from: "0.1.0"),
        // [EN] The engines of the traits above, also as direct dependencies: with mirror 1.100.2, a package reached only through a
        //      trait-conditioned product stays unresolved ("exhausted attempts ... 'rive-ios'"; CI and Swift 6.2.1, 2026-12-04).
        //      Same requirements as the mirror. Remove them once the mirror resolves its trait dependencies by itself.
        // [CN] 上面 trait 对应的引擎也作为直接依赖：镜像 1.100.2 中只经带 trait 条件的 product 引入的包无法解析（"exhausted attempts ...
        //      'rive-ios'"；2026-12-04 CI 与 Swift 6.2.1）。版本要求与镜像相同。镜像能自行解析 trait 依赖后删除。
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.5.1"),
        .package(url: "https://github.com/rive-app/rive-ios.git", from: "6.29.0"),
        // [EN] The same for PAG and SVGA (2026-12-09): with the pins and a 3-attempt resolve retry, Xcode 26.6 still could not resolve
        //      pag-ios and SVGAPlayer-Lite in the override step (run 48251644163). [CN] PAG 与 SVGA 同理（2026-12-09）：即使有版本锁定和
        //      3 次解析重试，Xcode 26.6 在 override 步骤中仍无法解析 pag-ios 与 SVGAPlayer-Lite（run 48251644163）。
        .package(url: "https://github.com/libpag/pag-ios.git", from: "4.5.106"),
        .package(url: "https://github.com/jfyGiveMeFive/SVGAPlayer-Lite.git", from: "1.0.8")
    ],
    targets: [
        .target(name: "CYLMenuExampleKit", dependencies: [
            .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift"),
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
            .product(name: "CYLAnimatedItem", package: "CYLTabBarController-Swift"),
            .product(name: "CYLSearchViewController", package: "CYLSearchViewController-Swift"),
            .product(name: "Lottie", package: "lottie-spm"),
            .product(name: "RiveRuntime", package: "rive-ios"),
            .product(name: "libpag", package: "pag-ios"),
            .product(name: "SVGAPlayerLite", package: "SVGAPlayer-Lite")
        ])
    ],
    swiftLanguageModes: [.v5]
)
