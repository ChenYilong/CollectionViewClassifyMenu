---
title: HarmonyOS in the Flutter and React Native components
date: 2026-12-18
tags: [harmonyos, flutter, react-native, assessment]
---

# Flutter 与 React Native 的 HarmonyOS 适配评估 / HarmonyOS in the Flutter and React Native components

| 中文 | English |
|:---|:---|
| 本文评估 HarmonyOS 的适配现状。第一步：查看 Flutter 和 React Native 组件目前在本仓库里怎样处理 HarmonyOS。第二步：我们已经独立完成了 HarmonyOS 端（ArkTS 核心 `harmony/classifymenu`），评估把它作为组件集成进 Flutter 和 React Native 的可行性、优点和缺点。 | This document assesses the HarmonyOS adaptation. Step 1: how the Flutter and React Native components in this repository handle HarmonyOS today. Step 2: we have finished the HarmonyOS side on its own (the ArkTS core `harmony/classifymenu`); assess whether, and at what cost, it can be integrated as a component into Flutter and React Native. |
| 结论先说：这条路已经走通，并且是两个平台现在的做法，不是待评估的新方案。可行性已被模拟器验证；事件已补齐，两个桥接已编译，缺的是发布、模拟器上的事件验证和性能验证（见“差距”和“建议”）。证据来自 2026-12-18 对源码的阅读、同日在 Windows 上的主机单元测试、jest 和两个 HAP 构建，以及 [cross-platform.md](cross-platform.md) 里 2026-11-16 的模拟器记录；模拟器没有重新运行。 | The conclusion first: this route is already built and is what both platforms do now; it is not a new option still to be assessed. Feasibility was shown on the emulator; the events are now forwarded and both bridges compile, and what is missing is publishing, seeing the events on an emulator and performance checks (see "Gaps" and "Recommendation"). The evidence is a 2026-12-18 reading of the sources, the host unit tests, jest and both HAP builds run on Windows the same day, and the 2026-11-16 emulator records in [cross-platform.md](cross-platform.md); no emulator was re-run. |

## 第一步：现状 / Step 1: how it is handled today

| 中文 | English |
|:---|:---|
| Flutter：组件 `CylTagListView`（`flutter/cyl_tag_list/lib/cyl_collection_view_classify_menu.dart`）在 iOS 和 Android 上是平台视图，宿主传入配置字典，事件和方法走 `MethodChannel`。HarmonyOS 是一个单独的联合插件 `flutter/cyl_tag_list_ohos`（`implements: cyl_collection_view_classify_menu`），只有 HarmonyOS 构建会引入它，所以 iOS 和 Android 不会编译它。 | Flutter: the widget `CylTagListView` (`flutter/cyl_tag_list/lib/cyl_collection_view_classify_menu.dart`) is a platform view on iOS and Android: the host passes a configuration map and events and methods go over a `MethodChannel`. HarmonyOS is a separate federated plugin, `flutter/cyl_tag_list_ohos` (`implements: cyl_collection_view_classify_menu`); only a HarmonyOS build pulls it in, so iOS and Android never compile it. |
| Flutter 的 HarmonyOS 插件分两半：Dart 半（`lib/cyl_collection_view_classify_menu_ohos.dart`，38 行）把 `platformViewBuilder` 换成 `OhosView`，把配置序列化成 JSON，并把 `asset:<key>` 改成 `asset:flutter_assets/<key>`；ArkTS 半（`CylTagListOhosPlugin.ets`，280 行）注册视图工厂，创建 `PlatformView`，里面直接放核心的 `CYLTagListView`。 | The Flutter HarmonyOS plugin has two halves: the Dart half (`lib/cyl_collection_view_classify_menu_ohos.dart`, 38 lines) swaps `platformViewBuilder` for an `OhosView`, serializes the configuration to JSON and rewrites `asset:<key>` to `asset:flutter_assets/<key>`; the ArkTS half (`CylTagListOhosPlugin.ets`, 280 lines) registers the view factory and creates a `PlatformView` that holds the core's `CYLTagListView` directly. |
| React Native：组件 `CylTagListView`（`react-native/react-native-cyl-tag-list/src`）是 Fabric 原生组件，规格在 `CylTagListViewNativeComponent.ts`，配置作为 JSON 字符串属性传入。HarmonyOS 使用 React Native for OpenHarmony（RNOH）：`CylTagListRNView.ets`（130 行）是一个 ArkTS 组件，包装核心的 `CYLTagListView`，属性来自描述符，事件和 `playAll` 命令经 `codegen-harmony` 生成的类传递。 | React Native: the component `CylTagListView` (`react-native/react-native-cyl-tag-list/src`) is a Fabric native component whose spec is `CylTagListViewNativeComponent.ts`; the configuration is a JSON string prop. HarmonyOS uses React Native for OpenHarmony (RNOH): `CylTagListRNView.ets` (130 lines) is an ArkTS component that wraps the core's `CYLTagListView`; props come from the descriptor, and events and the `playAll` command go through the classes `codegen-harmony` generates. |
| 两个平台的共同点：没有为 HarmonyOS 重写任何布局、绘制或选择逻辑，它们都直接复用 `harmony/classifymenu`（Flutter 通过 `oh-package.json5` 的 `file:../../../harmony/classifymenu` 依赖，RN 示例通过 `setup.sh` 把该库放进工程）。配置格式与 iOS/Android 相同，由 ArkTS 的 `parseConfiguration` 解析。 | What both have in common: no layout, drawing or selection logic was rewritten for HarmonyOS; both reuse `harmony/classifymenu` (Flutter through the `file:../../../harmony/classifymenu` dependency in `oh-package.json5`; the RN example through `setup.sh`, which copies the library into the project). The configuration format is the same as on iOS and Android and is parsed by ArkTS `parseConfiguration`. |

| 项目 | Flutter | React Native |
|:---|:---|:---|
| 宿主方式 | `OhosView` 平台视图 + `MethodChannel` | RNOH 的 ArkTS 自定义组件 + 生成的事件类 |
| 配置 | JSON 文本（`configurationJSON`），启动后可 `applyConfiguration` 增量更新 | JSON 字符串属性，整体替换 |
| 已转发的事件 | `onTap`、`onSelectionChanged`、`onContentHeight`、`onLongPress`、`onDelete`、`onExpandedChanged` | `tagTap`、`selectionChange`、`contentHeightChange`、`tagLongPress`、`tagDelete`、`expandedChange` |
| 已转发的方法 | `playAll`、`setSpeed`、`setLoops`、`setBottomOverlayInset`、`setAnimationContentMode`、`contentHeight`、`state` | `playAll` |
| 代码所在 | 插件 `flutter/cyl_tag_list_ohos`（可被应用依赖） | 库的 `harmony/CylTagListRNView.ets`（示例的 `setup.sh` 复制它） |
| 已验证 | 2026-11-16 模拟器：两个集成测试通过 | 2026-11-16 模拟器：点击、2x、Loop 可见 |

| Item | Flutter | React Native |
|:---|:---|:---|
| How it is hosted | `OhosView` platform view + `MethodChannel` | RNOH ArkTS custom component + generated event classes |
| Configuration | JSON text (`configurationJSON`); later changes through `applyConfiguration` | JSON string prop, replaced as a whole |
| Events forwarded | `onTap`, `onSelectionChanged`, `onContentHeight`, `onLongPress`, `onDelete`, `onExpandedChanged` | `tagTap`, `selectionChange`, `contentHeightChange`, `tagLongPress`, `tagDelete`, `expandedChange` |
| Methods forwarded | `playAll`, `setSpeed`, `setLoops`, `setBottomOverlayInset`, `setAnimationContentMode`, `contentHeight`, `state` | `playAll` |
| Where the code is | the plugin `flutter/cyl_tag_list_ohos` (an app can depend on it) | the library's `harmony/CylTagListRNView.ets` (the example's `setup.sh` copies it) |
| Verified | 2026-11-16 emulator: both integration tests pass | 2026-11-16 emulator: tap, 2x and Loop seen |

## 第二步：把 HarmonyOS 端作为组件集成的可行性 / Step 2: feasibility of hosting the HarmonyOS core as the component

| 中文 | English |
|:---|:---|
| 可行性：高，且已被证明。ArkTS 核心是自包含的 HAR 模块（有主机测试，iOS 对应评分见 [harmony.md](harmony.md)），对外只有 `CYLTagListView` 组件、`CYLTagListState`、`CYLTagListController` 和 `parseConfiguration`；两个宿主都只需要一层几十到几百行的桥接。 | Feasibility: high, and already shown. The ArkTS core is a self-contained HAR module (with host tests; the parity score is in [harmony.md](harmony.md)) whose public surface is the `CYLTagListView` component, `CYLTagListState`, `CYLTagListController` and `parseConfiguration`; each host needs only a bridge of tens to a few hundred lines. |
| 这也是唯一合理的做法：Flutter 和 RN 在 HarmonyOS 上都没有可复用的 Android 或 iOS 视图（不像在 Android 上可以用 Kotlin 核心），所以要么用 ArkTS 核心，要么用 Dart/JS 重写一遍。 | It is also the only sensible way: on HarmonyOS neither Flutter nor RN can reuse an Android or iOS view (unlike on Android, which hosts the Kotlin core), so the choice is the ArkTS core or a rewrite in Dart/JS. |

| 优点 | 缺点 |
|:---|:---|
| 一份实现：布局、折叠、选择、动效（Lottie、Rive、PAG、GIF）、无障碍、本地化都来自 ArkTS 核心，和 iOS/Android 保持一致，修一次 bug 三个宿主受益。 | 每个宿主多一层桥接，要在 Dart/JS 规格、方法通道和 ArkTS 三处保持同步；新增 API 时要改三处。 |
| 桥接很薄，改动面小，已经有证据：Flutter 插件 280 + 38 行，RN 组件 130 行。 | 事件已补齐（长按、删除、展开，见“已核对的说法”）；两个桥接都已编译（2026-12-18），但还没有在设备上运行，见“差距”。 |
| 配置是同一份 JSON，iOS、Android、HarmonyOS 的 Dart/JS 调用代码不用分支。 | 依赖第三方运行时：Flutter 需要 flutter_ohos 分支（示例用 `3.41.9+ohos-1.0.2`），RN 需要 RNOH 0.86.1；它们落后于 iOS/Android 的 Flutter 和 RN 版本（RN 示例 0.88 对 0.86.3）。 |
| 动效引擎走 CYLTabBarController 的 HarmonyOS 引擎，与原生示例一致。 | 构建链脆弱：Flutter 需要 `tool/patch_embedding_api21.py` 给 flutter_ohos 打补丁才能在 API 21 编译；RNOH 在 Windows 上 ninja 打不开超过 260 字符的路径，要在短路径副本里构建。 |
| 不用在 Dart/JS 里重做文字测量、折叠动画等 HarmonyOS 已经做好的东西。 | 平台视图（Flutter）和原生组件（RN）的合成成本、手势冲突、无障碍树的穿透都没有在 HarmonyOS 上测过。 |
| Flutter 插件是联合插件，iOS 和 Android 用户不受影响。 | x86_64 模拟器装不了默认 HAP（Rive、PAG 只有 arm64 库），需要 `emulator` 目标；真机只能用 arm64。 |

| Advantages | Disadvantages |
|:---|:---|
| One implementation: layout, folding, selection, animation engines (Lottie, Rive, PAG, GIF), accessibility and localization all come from the ArkTS core and match iOS and Android; a bug fixed once helps all three hosts. | Each host adds a bridge, and the Dart/JS spec, the method channel and ArkTS must be kept in step: a new API changes three places. |
| The bridge is thin and the change surface small, with evidence: the Flutter plugin is 280 + 38 lines, the RN component 130 lines. | Events are now complete (long press, delete, expand; see "Checked claims"); both bridges compiled on 2026-12-18, but neither has run on a device yet; see "Gaps". |
| The configuration is the same JSON, so the Dart/JS call code does not branch between iOS, Android and HarmonyOS. | Third-party runtimes: Flutter needs the flutter_ohos fork (the example uses `3.41.9+ohos-1.0.2`) and RN needs RNOH 0.86.1; both trail the Flutter and RN versions on iOS/Android (RN example 0.88 against 0.86.3). |
| Animation engines come from CYLTabBarController's HarmonyOS engines, the same as the native example. | The build chain is fragile: Flutter needs `tool/patch_embedding_api21.py` to patch flutter_ohos so it compiles on API 21; on Windows RNOH's ninja cannot open paths over 260 characters, so the build runs from a short-path copy. |
| No need to redo text measuring, fold animation and the like in Dart/JS, which HarmonyOS already has. | The compositing cost of a platform view (Flutter) or native component (RN), gesture conflicts and how the accessibility tree passes through were not measured on HarmonyOS. |
| The Flutter plugin is federated, so iOS and Android users are unaffected. | The x86_64 emulator cannot install the default HAP (Rive and PAG have arm64 libraries only): the `emulator` target is needed, and a real device must be arm64. |

## 差距 / Gaps found in the sources

| 中文 | English |
|:---|:---|
| 事件（已补齐）：Flutter 插件 `CylTagListOhosPlugin.ets` 第 193–244 行把 `onTap`、`onLongPress`、`onDelete`、`onExpandedChanged`、`onSelectionChanged`、`onContentHeight` 发给 Dart；RN 组件 `CylTagListRNView.ets` 发出 `tagTap`、`tagLongPress`、`tagDelete`、`expandedChange`、`selectionChange`、`contentHeightChange`。展开和折叠来自核心 `CYLTagListState.setExpanded` 经 `menuDelegate.menuDidChangeExpanded(state, expanded, section)`（`CYLTagListState.ets` 第 2518–2530 行）。两个桥接都已用 hvigor 编译（2026-12-18，见“已核对的说法”）。仍缺：在模拟器上看到事件到达 Dart 和 JS。 | Events (closed): the Flutter plugin `CylTagListOhosPlugin.ets` lines 193–244 send `onTap`, `onLongPress`, `onDelete`, `onExpandedChanged`, `onSelectionChanged` and `onContentHeight` to Dart; the RN component `CylTagListRNView.ets` emits `tagTap`, `tagLongPress`, `tagDelete`, `expandedChange`, `selectionChange` and `contentHeightChange`. Expand and fold come from the core's `CYLTagListState.setExpanded` through `menuDelegate.menuDidChangeExpanded(state, expanded, section)` (`CYLTagListState.ets`, lines 2518–2530). Both bridges compiled with hvigor (2026-12-18, see "Checked claims"). Still missing: seeing the events arrive in Dart and JS on an emulator. |
| RN 的库现在带 HarmonyOS 部分：`harmony/CylTagListRNView.ets`、`harmony/README.md` 和 `package.json` 的 `harmony.codegenConfig.specPaths` 块（形状取自 RNOH CLI 0.86.1 的源码；示例的 `setup.sh` 现在靠它生成胶水代码，不再复制规格，2026-12-18 在 Windows 上验证）；示例的 `setup.sh` 复制组件。Flutter 的插件是 `publish_to: none`（`pubspec.yaml` 第 4 行），依赖 `path:`，所以不能从 pub.dev 安装。 | The RN library now has a HarmonyOS part: `harmony/CylTagListRNView.ets`, `harmony/README.md` and the `harmony.codegenConfig.specPaths` block of `package.json` (shape read from the RNOH CLI 0.86.1 sources; the example's `setup.sh` now generates the glue from it and keeps no copy of the spec, verified on Windows on 2026-12-18); the example's `setup.sh` copies the component. The Flutter plugin is `publish_to: none` (`pubspec.yaml`, line 4) with a `path:` dependency, so it cannot be installed from pub.dev. |
| RN 的方法和配置：RN 只有 `playAll` 命令，没有 Flutter 那样的 `applyConfiguration`；`bottomOverlayInset` 和 `animationContentMode` 现在作为属性传给核心，配置每次整体替换，核心会重新加载。 | RN methods and configuration: RN has only the `playAll` command, without Flutter's `applyConfiguration`; `bottomOverlayInset` and `animationContentMode` are now passed to the core as props, and the configuration is replaced as a whole so the core reloads. |
| 没有测过的东西：大量标签（issue #9）在 HarmonyOS 的 Flutter 和 RN 里的帧率、平台视图内的无障碍、深色模式切换、真机（只在模拟器上验证）。 | Not measured: the many-tags frame rate (issue #9) in Flutter and RN on HarmonyOS, accessibility inside the platform view, dark-mode switching, and a real device (only the emulator was used). |
| 数字来自源码和 [cross-platform.md](cross-platform.md)；2026-12-18 先在 Linux 上做了源码核对、双语检查和 parity 检查；之后在 Windows 上运行了 HarmonyOS 主机单元测试、jest 和两个 HAP 构建（见“已核对的说法”）；模拟器没有运行。 | The numbers come from the sources and from [cross-platform.md](cross-platform.md); on 2026-12-18 a source check, the bilingual check and the parity check ran on Linux first; the HarmonyOS host unit tests, jest and both HAP builds then ran on Windows (see "Checked claims"); no emulator ran. |

## 备选方案 / Alternatives

| 方案 | 说明 |
|:---|:---|
| A（现状） | 在宿主里放 ArkTS 核心。成本最低，行为与原生一致；风险在运行时分支和构建链。 |
| B | 用 Dart 和 JS 各重写一遍布局和绘制（像 H5 的 `<cyl-tag-list>` 那样自己画）。不依赖 flutter_ohos 和 RNOH 的原生视图，但要维护两份新的实现，还要重做折叠、动效和无障碍，和 ArkTS 核心逐步分叉。 |
| C | 只把 ArkTS 核心作为独立 HAR 发布（ohpm），让 Flutter 和 RN 的 HarmonyOS 插件依赖它，而不是依赖仓库内的 `file:` 路径。这是 A 的发布形态，不改行为。 |

| Option | Description |
|:---|:---|
| A (today) | Host the ArkTS core. Lowest cost and the same behaviour as native; the risk is the runtime forks and the build chain. |
| B | Rewrite layout and drawing in Dart and in JS (drawing it ourselves, as the H5 `<cyl-tag-list>` does). It avoids native views of flutter_ohos and RNOH but means two new implementations to maintain, with fold, animation and accessibility redone, drifting from the ArkTS core. |
| C | Publish the ArkTS core as its own HAR (ohpm) and let the Flutter and RN HarmonyOS plugins depend on it instead of the in-repository `file:` path. This is the distribution form of A and changes no behaviour. |

## 建议 / Recommendation

| 中文 | English |
|:---|:---|
| 继续用方案 A，并按顺序补齐（第 1 步已写完代码并编译但未上设备，第 2 步已移进库并编译，第 3–5 步未做）：1. 转发长按、删除、展开事件（展开用核心的 `menuDidChangeExpanded`），Flutter 和 RN 各加测试；2. 把 RN 的 ArkTS 组件移进库（带 HarmonyOS 的 codegen 配置和 README），让应用不必复制示例文件；3. 发布 HarmonyOS 核心 HAR（方案 C），再让两个插件按版本依赖；4. 在 arm64 真机或 arm64 模拟器上测 issue #9 的 10000 标签场景、无障碍和深色模式；5. 记录 flutter_ohos 和 RNOH 的版本，每次 iOS/Android 升级 Flutter 或 RN 时检查它们是否跟上。 | Keep option A and close the gaps in this order (step 1 is coded and compiled but not on a device, step 2 is moved into the library and compiled, steps 3–5 are not done): 1. forward the long-press, delete and expand events (expand through the core's `menuDidChangeExpanded`), with tests in Flutter and RN; 2. move the RN ArkTS component into the library (with the HarmonyOS codegen configuration and a README) so an app need not copy example files; 3. publish the HarmonyOS core HAR (option C) and have both plugins depend on it by version; 4. test the issue #9 case of 10,000 tags, accessibility and dark mode on an arm64 device or arm64 emulator; 5. record the flutter_ohos and RNOH versions and check, whenever iOS/Android move Flutter or RN, whether they have caught up. |
| 不建议方案 B，除非 flutter_ohos 或 RNOH 停止维护。 | Option B is not recommended unless flutter_ohos or RNOH stops being maintained. |

## 已核对的说法 / Checked claims (2026-12-18, file:line; line numbers re-checked 2026-12-19 on 540e3f2b)

| 中文 | English |
|:---|:---|
| Flutter ohos 插件是联合插件，不发布：`flutter/cyl_tag_list_ohos/pubspec.yaml:18` (`implements`), `:4` (`publish_to: none`), `:14` (`path:`)，✔ | Flutter ohos plugin is federated and unpublished: `flutter/cyl_tag_list_ohos/pubspec.yaml:18` (`implements`), `:4` (`publish_to: none`), `:14` (`path:`), ✔ |
| 依赖核心 HAR 的 `file:` 路径：`ohos/oh-package.json5:9`，✔ | depends on the core HAR by `file:`: `ohos/oh-package.json5:9`, ✔ |
| Dart 半把视图换成 `OhosView`，`asset:` 加前缀（38 行）：`lib/cyl_collection_view_classify_menu_ohos.dart:15`, `:31-32`，✔ | Dart half uses `OhosView` and prefixes `asset:` (38 lines): `lib/cyl_collection_view_classify_menu_ohos.dart:15`, `:31-32`, ✔ |
| ArkTS 半转发六个事件（280 行）：`CylTagListOhosPlugin.ets:193, 207, 214, 221, 234, 244`，✔ | ArkTS half forwards six events (280 lines): `CylTagListOhosPlugin.ets:193, 207, 214, 221, 234, 244`, ✔ |
| Flutter 方法：contentHeight、state、applyConfiguration、playAll、setSpeed、setLoops、setBottomOverlayInset、setAnimationContentMode：same file `:138-182`，✔ | Flutter methods: contentHeight, state, applyConfiguration, playAll, setSpeed, setLoops, setBottomOverlayInset, setAnimationContentMode: same file `:138-182`, ✔ |
| RN 组件（130 行）发出六个事件和 `playAll`，并传 `bottomOverlayInset`、`animationContentMode`：`react-native/react-native-cyl-tag-list/harmony/CylTagListRNView.ets`，✔ | RN component (130 lines) emits six events and `playAll`, and passes `bottomOverlayInset` and `animationContentMode`: `react-native/react-native-cyl-tag-list/harmony/CylTagListRNView.ets`, ✔ |
| RN 规格有三个额外事件：`src/CylTagListViewNativeComponent.ts` (`onTagLongPress`, `onTagDelete`, `onExpandedChange`)，✔ | the RN spec declares three extra events: `src/CylTagListViewNativeComponent.ts` (`onTagLongPress`, `onTagDelete`, `onExpandedChange`), ✔ |
| 核心展开钩子：`harmony/classifymenu/src/main/ets/components/CYLTagListState.ets:2518-2530`; `core/CYLMenuDataSource.ets:126-130`，✔ | core expand hook: `harmony/classifymenu/src/main/ets/components/CYLTagListState.ets:2518-2530`; `core/CYLMenuDataSource.ets:126-130`, ✔ |
| 版本：flutter_ohos `3.41.9+ohos-1.0.2`，RNOH 0.86.1，RN 0.86.3：`flutter/cyl_tag_list_ohos/README.md:30`, `harmony-example/package.json:15,18`，✔ | versions: flutter_ohos `3.41.9+ohos-1.0.2`, RNOH 0.86.1, RN 0.86.3: `flutter/cyl_tag_list_ohos/README.md:30`, `harmony-example/package.json:15,18`, ✔ |
| 2026-11-16 模拟器记录（未重跑）：`docs/cross-platform.md`，引用 | 2026-11-16 emulator records (not re-run): `docs/cross-platform.md`, quoted |
| RNOH hvigor 编译：2026-12-18 在 Windows 的短路径副本里完整运行 `setup.sh`、`ohpm install`、`assembleHap`，BUILD SUCCESSFUL（8 分 51 秒，产出 `entry-default-unsigned.hap`），✔ 只是编译 | RNOH hvigor compile: on 2026-12-18 on Windows, in a short-path copy, the full `setup.sh`, `ohpm install` and `assembleHap`: BUILD SUCCESSFUL (8 min 51 s, `entry-default-unsigned.hap`), ✔ compile only |
| Flutter 插件编译：2026-12-18 在 Windows 上用 flutter_ohos `3.41.9+ohos-1.0.2`（API 21 SDK，`tool/patch_embedding_api21.py` 加两处类型转换）把 `cyl_tag_list_ohos` 构建进 HAP：带 Flutter 任务的 hvigor `assembleHap`，BUILD SUCCESSFUL；`flutter build hap` 本身在 hvigor 的 `ohpm install` 处中止（ohpm.bat 批处理递归），所以直接运行了同一条 hvigor 命令，✔ 只是编译 | Flutter plugin compile: on 2026-12-18 on Windows, flutter_ohos `3.41.9+ohos-1.0.2` (API 21 SDK, `tool/patch_embedding_api21.py` plus two casts) built `cyl_tag_list_ohos` into a HAP: hvigor `assembleHap` with the Flutter task, BUILD SUCCESSFUL; `flutter build hap` itself aborts at hvigor's `ohpm install` (ohpm.bat batch recursion), so the same hvigor command was run directly, ✔ compile only |
| 两个宿主的模拟器事件：没有运行（需要 HarmonyOS 模拟器；Rive 和 PAG 播放需要 arm64），✘ 未做 | the emulator events of both hosts: not run (needs a HarmonyOS emulator; Rive and PAG playback needs arm64), ✘ not done |
