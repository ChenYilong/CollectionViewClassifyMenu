// swift-tools-version: 5.9
//
//  Package.swift
//  CYLSPMExample
//
//  [EN] A build check for the Swift Package Manager integration: an app-side package that depends on this repository's
//       Package.swift (by path) and calls its public API, the way an app adds CollectionViewClassifyMenu through SwiftPM.
//       It has no UI; CI builds it for the iOS Simulator (scripts/spm-build.sh).
//  [CN] Swift Package Manager 集成方式的编译检查：一个以路径依赖本仓库 Package.swift 并调用其公开 API 的包，
//       与 App 通过 SwiftPM 接入 CollectionViewClassifyMenu 的方式相同。没有界面；CI 为 iOS 模拟器编译它
//       （scripts/spm-build.sh）。
//

import PackageDescription

let package = Package(
    name: "CYLSPMExample",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(name: "CYLSPMExample", targets: ["CYLSPMExample"])
    ],
    dependencies: [
        .package(name: "CollectionViewClassifyMenu", path: "..")
    ],
    targets: [
        .target(
            name: "CYLSPMExample",
            dependencies: [
                .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu")
            ]
        )
    ]
)
