# Prompt for the CYLTabBarController session: what CollectionViewClassifyMenu needs in 1.100.6 (2026-12-06)

```text
Hi, CYLTabBarController: 以下是 CollectionViewClassifyMenu（CVCM）在 1.100.5 上测试后，希望 1.100.6 支持的内容。
合并、打 tag、发布到任何仓库按你仓库的规则向 owner 确认；这段文字本身不代表 owner 对这些发布动作的批准。

1.100.5 实测结果（macOS 27 / Xcode 27.2 / iOS 27.2 模拟器）：CocoaPods（静态库）Example 258 个测试通过；React Native iOS
Release、Debug 构建通过，Lottie/Rive/SVGA 图标显示；Android assembleDebug 通过；小程序 367/367；Flutter 示例改走 SwiftPM
后构建和 2 个集成测试通过，三种图标显示。没有发现阻塞性回归。

需求（按优先级）：

1. [SwiftPM，CI] lottie-spm + rive-ios 解析失败（老问题 A2）。
   现象：镜像包只经 Rive trait 引用 rive-ios 时解析不到它。证据：CVCM 的 CI run 47261375370、47259216669；
   Linux Swift 6.2.1 复现过，本机 macOS 未复现；1.100.5 上没有复测。
   CVCM 现在的绕过：Example/CYLMenuExampleDependencies 直接依赖 lottie-spm 和 rive-ios（提交 d70906e9）。
   验收：删掉这两个直接依赖后，CI 的 “SwiftPM build” 冷解析和构建通过。

2. [发布] 确保 1.100.6 用 PR #830 的发布脚本发布：镜像 tag 与主仓库 tag 都存在后再通知集成方。
   验收：git ls-remote 两个仓库都有 1.100.6。

3. [Flutter SwiftPM，可选] 开 Rive/SVGA 需要在 App 里手写本地包 ios/CYLTabBarTraits，再把它加到 Runner target
   （只试过用 Ruby xcodeproj 改工程文件，Xcode 界面步骤未试）。希望提供一个脚本或模板自动完成这两步。
   参考实现：CVCM 分支 feat/flutter-example-spm 的 flutter/cyl_tag_list/example/ios/CYLTabBarTraits。

4. [分发，可选，需要 owner 的账号] react-native-cyltabbar（npm）、flutter_cyltabbar（pub.dev）、
   io.github.chenyilong:cyltabbarcontroller（Maven Central）查询都是未发布。CVCM 现在靠克隆整个仓库
   （React Native、Android）和 git 依赖（Flutter）。

完成后请回复：tag、两个仓库的提交号、每一项的状态。
```

Not asked of the tab bar: copying the HarmonyOS modules again (this repository's, Windows session), the headings in the
Flutter example.
