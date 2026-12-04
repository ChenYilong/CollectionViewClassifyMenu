// swift-tools-version: 6.1
//
//  [EN] The SwiftPM dependencies of Example/CYLMenuExample, prepared for its move from CocoaPods (docs/instructions/examples.md,
//       "Example/CYLMenuExample waits for mirror 1.100.3"). Not used by the Xcode project yet; `scripts/spm-build.sh` builds it
//       (step `override`) so the clash fix is checked on macOS now:
//       - CYLSearchViewController-Swift depends on the mirror CollectionViewClassifyMenu-Swift. This repository comes in through
//         `.example-packages/CollectionViewClassifyMenu-Swift`, a committed symbolic link to the repository root: a local package
//         whose folder name equals the mirror's repository name has the same identity and replaces the remote one, so the build
//         has one CollectionViewClassifyMenu module, from this checkout (the CYLDeallocBlockExecutor approach).
//       - The tab bar mirror with Lottie and Rive (1.100.2). When 1.100.3 is published: `from: "1.100.3"` and add "PAG" and
//         "SVGA" (traits replace the defaults; PAG clones about 365 MB of pag-ios), then the Xcode project uses this package and
//         the Podfile goes.
//  [CN] Example/CYLMenuExample 的 SwiftPM 依赖，为其从 CocoaPods 迁出而准备（docs/instructions/examples.md「Example/CYLMenuExample
//       waits for mirror 1.100.3」）。Xcode 工程尚未使用；`scripts/spm-build.sh` 编译它（`override` 步骤），从而现在就在 macOS 上
//       检查包冲突的解决办法：
//       - CYLSearchViewController-Swift 依赖镜像 CollectionViewClassifyMenu-Swift。本仓库经 `.example-packages/CollectionViewClassifyMenu-Swift`
//         （提交到仓库、指向仓库根目录的符号链接）引入：目录名与镜像仓库名相同的本地包身份相同，会替换远程包，因此构建中只有一个
//         来自本 checkout 的 CollectionViewClassifyMenu 模块（与 CYLDeallocBlockExecutor 的做法相同）。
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
        .package(path: "../../.example-packages/CollectionViewClassifyMenu-Swift"),
        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.2", traits: ["Lottie", "Rive"]),
        .package(url: "https://github.com/ChenYilong/CYLSearchViewController-Swift.git", from: "0.1.0")
    ],
    targets: [
        .target(name: "CYLMenuExampleKit", dependencies: [
            .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift"),
            .product(name: "CYLTabBarController", package: "CYLTabBarController-Swift"),
            .product(name: "CYLSearchViewController", package: "CYLSearchViewController-Swift")
        ])
    ],
    swiftLanguageModes: [.v5]
)
