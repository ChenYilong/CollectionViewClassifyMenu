# 支持的平台 / Supported platforms

| 中文 | English |
|:---|:---|
| 每个移植平台共用同一套概念：宿主提供数据源或配置，组件回传点击和选择变化，外观与 iOS 一致。 | Every ported platform shares one concept: the host provides a data source or a configuration, the component reports taps and selection changes, and the look matches iOS. |
| 图标是远程 favicon，图片不放进本仓库（见 [docs.md](instructions/docs.md) 的“Documentation assets”）。 | The icons are remote favicons: images never go into this repository (see "Documentation assets" in [docs.md](instructions/docs.md)). |

<p>
  <a href="swift-package-manager.md"><kbd><img src="https://www.google.com/s2/favicons?domain=apple.com&sz=64" alt="iOS logo" width="16" valign="middle" /> iOS (Swift Package Manager)</kbd></a> &nbsp;
  <a href="android.md"><kbd><img src="https://www.google.com/s2/favicons?domain=android.com&sz=64" alt="Android logo" width="16" valign="middle" /> Android</kbd></a> &nbsp;
  <a href="harmony.md"><kbd><img src="https://www.google.com/s2/favicons?domain=developer.huawei.com&sz=64" alt="HarmonyOS logo" width="16" valign="middle" /> HarmonyOS</kbd></a> &nbsp;
  <a href="cross-platform.md"><kbd><img src="https://www.google.com/s2/favicons?domain=weixin.qq.com&sz=64" alt="WeChat Mini Program logo" width="16" valign="middle" /> WeChat Mini Program</kbd></a> &nbsp;
  <a href="cross-platform.md"><kbd><img src="https://www.google.com/s2/favicons?domain=flutter.dev&sz=64" alt="Flutter logo" width="16" valign="middle" /> Flutter</kbd></a> &nbsp;
  <a href="cross-platform.md"><kbd><img src="https://www.google.com/s2/favicons?domain=reactnative.dev&sz=64" alt="React Native logo" width="16" valign="middle" /> React Native</kbd></a> &nbsp;
  <a href="h5.md"><kbd><img src="https://www.google.com/s2/favicons?domain=developer.mozilla.org&sz=64" alt="H5 logo" width="16" valign="middle" /> H5 (web)</kbd></a> &nbsp;
  <kbd>+ your platform</kbd>
</p>

## 增加一个新平台 / Add a new platform

| 中文 | English |
|:---|:---|
| 复制上面的任意一行 `<a ...><kbd>...</kbd></a> &nbsp;`，放在 `+ your platform` 之前。 | Copy any one line `<a ...><kbd>...</kbd></a> &nbsp;` above and put it before `+ your platform`. |
| `href` 指向该平台在 `docs/` 中的文档；先创建这份文档，且必须是中英双语（见 [Bilingual-Documentation.md](Bilingual-Documentation.md)）。 | Point `href` at the platform's document in `docs/`; create that document first, and it must be bilingual (see [Bilingual-Documentation.md](Bilingual-Documentation.md)). |
| 图标写 `https://www.google.com/s2/favicons?domain=<官方站点域名>&sz=64`，`alt` 写 `<名称> logo`，保留 `width="16" valign="middle"`。 | The icon is `https://www.google.com/s2/favicons?domain=<official site domain>&sz=64`, `alt` is `<Name> logo`, and `width="16" valign="middle"` stays. |
| 在下面的两张表里各加一行：包名和代码位置。 | Add one row to each of the two tables below: the package name and where the code lives. |
| 在 `docs/issue-progress.md` 记录任务，并为该平台建立对照表（AGENTS.md 的 `[workflow]` 和 `[testing]`）。 | Record the task in `docs/issue-progress.md` and give the platform a parity table (AGENTS.md `[workflow]` and `[testing]`). |

## 平台一览 / Platforms

| 平台 | 包 | 代码位置 | 文档 |
|:---|:---|:---|:---|
| iOS | `CollectionViewClassifyMenu`（SwiftPM、CocoaPods） | `CollectionViewClassifyMenu/` | [swift-package-manager.md](swift-package-manager.md) |
| Android | `io.github.chenyilong:cyl-collection-view-classify-menu` | `android/` | [android.md](android.md) |
| HarmonyOS | `harmony/` 下的模块 | `harmony/` | [harmony.md](harmony.md) |
| 微信小程序 | `cyl-collection-view-classify-menu-miniprogram` | `CrossPlatform/wechat-miniprogram/` | [cross-platform.md](cross-platform.md) |
| Flutter | `cyl_collection_view_classify_menu` | `flutter/` | [cross-platform.md](cross-platform.md) |
| React Native | `cyl-collection-view-classify-menu-react-native` | `react-native/` | [cross-platform.md](cross-platform.md) |
| H5 | 0.1.0，尚无发布任务 | `CrossPlatform/h5/` | [h5.md](h5.md) |

| Platform | Package | Code | Document |
|:---|:---|:---|:---|
| iOS | `CollectionViewClassifyMenu` (SwiftPM, CocoaPods) | `CollectionViewClassifyMenu/` | [swift-package-manager.md](swift-package-manager.md) |
| Android | `io.github.chenyilong:cyl-collection-view-classify-menu` | `android/` | [android.md](android.md) |
| HarmonyOS | modules under `harmony/` | `harmony/` | [harmony.md](harmony.md) |
| WeChat Mini Program | `cyl-collection-view-classify-menu-miniprogram` | `CrossPlatform/wechat-miniprogram/` | [cross-platform.md](cross-platform.md) |
| Flutter | `cyl_collection_view_classify_menu` | `flutter/` | [cross-platform.md](cross-platform.md) |
| React Native | `cyl-collection-view-classify-menu-react-native` | `react-native/` | [cross-platform.md](cross-platform.md) |
| H5 | 0.1.0, no publish job yet | `CrossPlatform/h5/` | [h5.md](h5.md) |

| 中文 | English |
|:---|:---|
| 包名来自 2026-12-16 的阅读笔记（[report.md](learn-codebase/notes/report.md)），尚未对照各发布仓库核实。 | Package names come from the 2026-12-16 reading notes ([report.md](learn-codebase/notes/report.md)) and are not yet checked against the registries. |
