# Prompt for the CYLTabBarController session: CI blockers and open requests (2026-12-05)

**Correction (2026-12-05, after the reply):** the "default bar height is still 49 dp" line in B1 is wrong. It was copied
from a 2026-11-19 record; the pinned `543073de` already defaults to 64 dp (`21d2189f`). Do not forward that line.

Replaces nothing: it adds today's state to section 9 of the handover. Forward the block below.

```text
CVCM（CollectionViewClassifyMenu）session 请 CYLTabBarController session 协助。按优先级，A 组阻塞 CI 改造，请先做。

现状（2026-12-05）：PR #53（build/examples-spm，head 4bc7e74c）CI 全绿，master 必需检查已从 pod lib lint 换成 SwiftPM lint。
CVCM 的 CI 里仍有 CocoaPods（pod install 和 Pods 缓存），所有者要求“CI 不保留任何 cocoapods 指令”，卡在下面 A1。

A. 阻塞 CI
A1. 发布镜像 CYLTabBarController-Swift 1.100.3（目前最新 tag 仍是 1.100.2）：增加 PAG、SVGA trait；保持 tools 6.1；
    traits: [] 时不下载任何引擎包。pag-ios 克隆约 365 MB，如太大请评估 binaryTarget 镜像（zip 约 62.8 MB）。
    被它阻塞的 CVCM 项：Example/CYLMenuExample 迁 SwiftPM；删除 Example/Podfile；ios.yml 里 Unit tests (example) 和
    Example screenshots 两个 job 的 pod install 与 CocoaPods 缓存（screenshots.yml 同一脚本）。本地脚本
    scripts/swift-api-check.sh 也用 pod install（不在 CI 里）。请说明 GIF 在 SwiftPM 下用哪个 product。
A2. 镜像 1.100.2 的 trait 依赖解析：只经带 trait 条件的 product 引入的包不解析，报
    "exhausted attempts to resolve the dependencies graph ... 'rive-ios'"（lottie-spm 同样；CI macos-26-arm64 与 Linux Swift 6.2.1）。
    CVCM 现在靠在 Example/CYLMenuExampleDependencies 里直接依赖 lottie-spm、rive-ios 绕过（d70906e9）。请在镜像里修复。
    交接记录里提到的 Xcode 26.6 "binary target 'Lottie' could not be mapped" 如相关请一并处理（CVCM 没有亲眼看到过这个错误）。
A3. 确认 CVCM 该固定哪个提交：scripts/cyl-tabbar-latest-commit.sh --check 报告有更新的 4792b8ce（2026-12-05 14:42，
    （feat/harmony-animated-item-engines），Example/Podfile 和 flutter/cyl_tag_list/example/pubspec.yaml 未跟上。
    CI 的 shellcheck job 对此只发 warning。1.100.3 发布前 CVCM 不动 pin；请给出 1.100.3 对应的源码提交。

B. 不阻塞 CI，但阻塞发布质量
B1. Android（核心优先）：页面拿不到 tab bar 的底部 inset，最后几行滚不到 bar 上方，FullScreenTest.kt 失败，严重度高；
    默认 bar 高度仍是 49 dp，应使用系统高度。修好后请通知 CVCM 的 Windows session 去掉 edge-to-edge opt-out。
B2. Flutter：flutter_cyltabbar 需支持 SwiftPM 并依赖镜像（SwiftPM 下相对路径和头文件失败）；需要 HarmonyOS 平台。
B3. react-native-cyltabbar：bar 实测高度只在组件内部，没有对外回调。CVCM 示例改用 onLayout 取高度（未验证）；
    请确认 onLayout 在 iOS、Android 上给出的就是 bar 的实际高度，或提供高度回调。

C. 低优先级
C1. 选中镜片下加号按钮的 "+" 发白（先试关闭 cyl_updateLiquidGlassMask）。
C2. menu.riv 关闭 Loop 时单次播放不结束。
C3. HarmonyOS：libpag 循环约 80 秒后 eglMakeCurrent 卡死；CYLAnimatedItemView 缺 animationRestingProgress。

回复要求：每项给提交号、验证命令和输出；镜像改动给“源码提交 → 镜像提交”。git cz 英文提交，作者行
By @ChenYilong <luohanchenyilong@163.com>。不要改 CVCM 的代码。
验收：1.100.3 发布后，CVCM 的 CI 全绿且不含任何 pod 命令。
```
