// swift-tools-version: 6.0
//
//  Package.swift
//  react-native-cyl-tag-list
//
//  [EN] The component under Swift Package Manager, for an app set up with React Native's `npx react-native spm` (React Native
//       0.88; CocoaPods users keep CylTagList.podspec). React Native's autolinker finds this hand-written manifest in `ios/`,
//       links it as `build/generated/autolinking/libs/CylTagList` in the app, and adds the product `CylTagList` to the app.
//       Swift Package Manager compiles no Swift and Objective-C++ in one target, so: `CylTagListBridge` (Swift, the core's
//       CYLTagListView behind an Objective-C API), `CylTagList` (Objective-C++, the Fabric component view, which calls the
//       bridge; the bridge never calls back, so there is no cycle) and `CylTagListBridgeAPI` (the protocol
//       `CylTagListBridging` between them: an Objective-C++ file cannot import a Swift module without C++ modules).
//       React Native's packages are the app's: paths relative to the `libs/CylTagList` link, where Swift Package Manager
//       resolves them (`npx react-native spm` writes the same paths into the manifests it scaffolds).
//  [CN] 组件的 Swift Package Manager 接入，供用 React Native 的 `npx react-native spm` 配置的 App 使用（React Native 0.88；CocoaPods
//       用户继续用 CylTagList.podspec）。React Native 的 autolinker 在 `ios/` 找到这份手写清单，在 App 中链接为
//       `build/generated/autolinking/libs/CylTagList`，并把产品 `CylTagList` 加入 App。分两个 target，因为 Swift Package Manager
//       不能在一个 target 中编译 Swift 与 Objective-C++，因此分为：`CylTagListBridge`（Swift，以 Objective-C API 包装核心的
//       CYLTagListView）、`CylTagList`（Objective-C++，Fabric 组件视图，调用桥接；桥接从不反向调用，因此没有循环依赖）与
//       `CylTagListBridgeAPI`（二者之间的协议 `CylTagListBridging`：Objective-C++ 文件不开启 C++ modules 就不能导入 Swift 模块）。
//       React Native 的包属于 App：路径相对于 `libs/CylTagList` 链接，Swift Package Manager 在那里解析它们（`npx react-native spm`
//       生成的清单写的也是这些路径）。
//
import Foundation
import PackageDescription

// Inside this repository (the example), the core is the repository's own Package.swift, three folders above this file's real
// folder (the autolinker reaches the file through a link, so resolve it first). Installed from npm, there is no such folder:
// the core comes from its source mirror. 1.0.6 is the first release with `tagItemAnimationViewContentMode()`.
// `CYL_CLASSIFY_MENU_SWIFT_URL` replaces the mirror's URL (a fork or a mirror on another host); SwiftPM names the package
// after the URL's last part.
let coreMirrorURL = Context.environment["CYL_CLASSIFY_MENU_SWIFT_URL"] ?? {
    var mirror = URLComponents()
    mirror.scheme = "https"
    mirror.host = "github.com"
    mirror.path = "/" + ["ChenYilong", "CollectionViewClassifyMenu-Swift.git"].joined(separator: "/")
    return mirror.string ?? ""
}()
let repositoryRoot = URL(fileURLWithPath: Context.packageDirectory).resolvingSymlinksInPath()
    .appendingPathComponent("../../..").standardized.path
let inRepository = FileManager.default.fileExists(
    atPath: URL(fileURLWithPath: repositoryRoot).appendingPathComponent("CollectionViewClassifyMenu.podspec").path)
let core: (dependency: Package.Dependency, package: String) = inRepository
    ? (.package(name: "CollectionViewClassifyMenu", path: repositoryRoot), "CollectionViewClassifyMenu")
    : (.package(url: coreMirrorURL, from: "1.0.6"),
       URL(fileURLWithPath: coreMirrorURL).deletingPathExtension().lastPathComponent)

let package = Package(
    name: "CylTagList",
    platforms: [.iOS("15.1")],
    products: [
        .library(name: "CylTagList", targets: ["CylTagList"]),
    ],
    dependencies: [
        .package(name: "ReactNative", path: "../../../xcframeworks"),
        .package(name: "React-GeneratedCode", path: "../../ios"),
        core.dependency,
    ],
    targets: [
        .target(name: "CylTagListBridgeAPI", path: "BridgeAPI", publicHeadersPath: "include"),
        .target(
            name: "CylTagListBridge",
            dependencies: [
                "CylTagListBridgeAPI",
                .product(name: "CollectionViewClassifyMenu", package: core.package),
            ],
            path: "Bridge",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .target(
            name: "CylTagList",
            dependencies: [
                "CylTagListBridgeAPI",
                "CylTagListBridge",
                .product(name: "ReactHeaders", package: "ReactNative"),
                .product(name: "ReactNativeHeaders", package: "ReactNative"),
                .product(name: "ReactNativeDependenciesHeaders", package: "ReactNative"),
                .product(name: "ReactAppHeaders", package: "React-GeneratedCode"),
            ],
            path: "Component",
            publicHeadersPath: ".",
            cxxSettings: [
                // The prebuilt React framework's configuration-gated C++ layout (as React Native's own manifests).
                .define("DEBUG", .when(configuration: .debug)),
                .define("NDEBUG", .when(configuration: .release)),
            ],
            linkerSettings: [.linkedFramework("UIKit")]
        ),
    ],
    cxxLanguageStandard: .cxx20
)
