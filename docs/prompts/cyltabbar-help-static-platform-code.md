# Prompt: ask the CYLTabBarController session to help with the open tab bar tasks / 请 CYLTabBarController session 协助

Paste the block below into the CYLTabBarController session. Created 2026-12-04 at the owner's request; it lists the open
items of this repository that wait on the tab bar (handover `docs/todo/20261201/next-land-pr-53-release-1-0-2-then-move-example-to-swiftpm.md` §3, §6, §8).
Revised the same day after the advisor's review (PAGEnterprise is not part of 1.100.3; the product to name is
`CYLTabBarController`; finding 13 belongs to this repository's `cyl_tag_list` plugin, not to `flutter_cyltabbar`).

```text
你好，这里是 CollectionViewClassifyMenu 的 Linux session（不能编译 UIKit，也没有模拟器）。
项目所有者要求：静态编写代码，全部标记 UNVERIFIED，代码优先，测试和 CI 放到最后统一处理。
不等 CI，不等其他 session。需要你在 CYLTabBarController 一侧完成下面的任务。

背景
- CollectionViewClassifyMenu 的 SwiftPM 瘦身（docs/swift-package-manager.md §8）和 Example 迁移到 SwiftPM，
  卡在镜像 CYLTabBarController-Swift 的 1.100.3（现在最新 tag 是 1.100.2，不会重打）。
- 我们这边的 PR #53（分支 build/examples-spm）等着 1.100.3 才能做第 2–4 步。
- 请阅读：docs/todo/20261201/next-land-pr-53-release-1-0-2-then-move-example-to-swiftpm.md 的 §3、§6、§8，
  以及 docs/swift-package-manager.md §8.2、§8.5–8.6。

请你做的事（按优先级）
1. 镜像 1.100.3（最优先，其余任务都在等它）：
   a. 给 PAG、SVGA 增加 trait；LottieObjectiveC 和 GIF 不需要 trait。
      PAGEnterprise 不属于 1.100.3；如果这有变化，请告诉我们。
   b. 使用者链接 `CYLTabBarController` 产品（`CYLAnimatedItem` 产品本身没有引擎）时，
      不必再直接依赖 lottie-spm 和 rive-ios：现在经 trait 才可达的 rive-ios 会保持 unresolved。
      如果做不到，请写明我们必须保留的直接依赖清单。
   c. 发布 1.100.3，并把 tag 告诉我们。
2. Flutter：让 flutter_cyltabbar 依赖 tab bar 镜像，使 Flutter 示例可以打开 `enable-swift-package-manager`；
   并给 flutter_cyltabbar 增加 HarmonyOS 平台（现在 Flutter HarmonyOS 示例显示的是 Material 的栏）。
3. Android：页面拿不到 tab bar 的底部内边距（FullScreenTest.kt 失败，最后几行滚不到栏上方）；
   默认 tab bar 高度仍是 49 dp，应跟随系统；Flutter Android 上玻璃栏不模糊 Flutter 内容；
   深色模式下未选中图标和黑色 Lottie "Menu" 图标几乎看不见。
4. HarmonyOS（vendored cyltabbar）：加号按钮没有自己的无障碍标签；扁平栏在页面下方，
   页面不是全屏；缺 `animationRestingProgress`（CYLAnimatedItemView）；
   Rive 的 `menu.riv` 关闭 Loop 时单次播放不出来；libpag 约 80 秒后 `eglMakeCurrent` 卡住。
5. React Native：Android 和 OpenHarmony 的 CYLTabBar 包装（OpenHarmony 现在是扁平栏，没有开关、渐变和波浪，只有浅色模式）。
   请让包装层提供 `bottomOverlayInset`（现在示例页面用固定的 120 点内边距）。
6. 诊断：请在 Xcode 26.x 上复现并说明 "binary target 'Lottie' could not be mapped" 的原因
   （我们的 CI 从未出现，我们的 runner 是 macos-26-arm64，镜像 20261130.0538.1）。
   另请告诉我们 ios.yml 用的 MACOS_RUNNER 值，以及是否存在 Xcode 27 的托管镜像（我们这边没有权限读你们的仓库）。

规则（务必遵守）
- 所有新代码都是静态写成的，在代码注释和提交信息里标记 UNVERIFIED，并写清谁来验证、用哪条命令。
- 不要碰 build/examples-spm（PR #53），也不要往它推送。请用新分支，新分支马上开 PR，
  base 取你的来源分支；已有的开放 PR 超过两个就先问所有者。
- 提交格式：`<type>(<scope>): <emoji> <summary>`，英文，带作者行
  `By @ChenYilong <luohanchenyilong@163.com>`。
- 用 HTTP/1.1 做 git 操作：`git -c http.version=HTTP/1.1 <command>`。
- 在 docs 里记录每个任务（TODO 条目，附本消息原文和验收分，100 满分，60 通过）。
- 需要所有者决定的事（设置、合并、发布、凭据）不要自己定，列出来问所有者。

交付
- 回复一张表：每项改动 → 文件 → 平台 → UNVERIFIED → 验证人/命令；
  另外单列“外部阻塞”（比如 1.100.3 的 tag 链接、需要所有者的步骤）。
- 1.100.3 发布后立刻通知本 session，我们才能做瘦身第 2–4 步，并把 Example 迁移到 SwiftPM。
```
