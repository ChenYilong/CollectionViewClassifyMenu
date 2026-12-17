# 支持的平台 / Supported platforms

| 中文 | English |
|:---|:---|
| 每个移植平台共用同一套概念：宿主提供数据源或配置，组件回传点击和选择变化，外观与 iOS 一致。 | Every ported platform shares one concept: the host provides a data source or a configuration, the component reports taps and selection changes, and the look matches iOS. |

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
| 包名已对照各平台的清单核实（2026-12-17）：Android `build.gradle.kts` 的 `artifactId`、Flutter `pubspec.yaml`、React Native 与小程序的 `package.json` 都与上表一致；iOS 是 SwiftPM / CocoaPods 的库名；H5 没有发布任务。**但这些新名字在注册表里都还不存在**（2026-12-17 查询：pub.dev、npm 两个包和 Maven Central 都返回 404），要等 1.0.6 之后的发布。该文件是新文件，`bilingual-docs.py check` 无法与 `origin/master` 比较，所以用 `bilingual-docs.py check docs/supported-platforms.md`（不带 `--against`）核对。 | Package names were checked against each platform's manifest (2026-12-17): the Android `artifactId` in `build.gradle.kts`, Flutter `pubspec.yaml`, and the React Native and mini program `package.json` match the table; iOS is the SwiftPM / CocoaPods library name; H5 has no publish job. **None of these new names exists on its registry yet** (queried 2026-12-17: pub.dev, both npm packages and Maven Central answer 404); they wait for the release after 1.0.6. The file is new, so `bilingual-docs.py check` cannot compare it with `origin/master`; it was checked without `--against`. |
