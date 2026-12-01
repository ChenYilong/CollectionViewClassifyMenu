//
//  CYLSPMExample.swift
//  CYLSPMExample
//
//  [EN] Uses the library's public API through `import CollectionViewClassifyMenu`, so a broken SwiftPM integration
//       (a missing product, a module that does not compile, a dependency that does not resolve) fails the build.
//  [CN] 通过 `import CollectionViewClassifyMenu` 使用本库的公开 API；SwiftPM 集成出错（缺少 product、模块无法编译、
//       依赖无法解析）时编译失败。
//

import UIKit
import CollectionViewClassifyMenu

/**
 [EN] Creates a tag button from the package, the smallest use of its public API.
 [CN] 用本包创建一个标签按钮，即对其公开 API 的最小使用。
 */
@MainActor
public func cylMakeSPMExampleTagButton() -> UIView {
    CYLTagButton(frame: CGRect(x: 0, y: 0, width: 80, height: 32))
}
