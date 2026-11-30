# 启动图 / Launch screen

| 中文 | English |
|:---|:---|
| 每个示例应用启动时都显示 iOS 根目录示例的 `LaunchImage` 图片（2016 年）。该方案由仓库所有者于 2026-11-30 选定。 | Every example app shows the artwork of the iOS root demo's `LaunchImage` set (2016) while it starts. The owner chose it on 2026-11-30. |

## 素材 / Assets

| 中文 | English |
|:---|:---|
| [竖屏图](assets/launch-art-portrait.png)（1242 × 2208）：iOS 用。 | [Portrait artwork](assets/launch-art-portrait.png) (1242 × 2208): for iOS. |
| [正方形图](assets/launch-art-square.png)（1024 × 1024）：完整图案，用于只能显示一个居中图标的系统。 | [Square artwork](assets/launch-art-square.png) (1024 × 1024): the whole artwork, for systems that show one centred icon. |
| 两种素材后面的背景色都是 `#FEE4C0`（图案顶部边缘的颜色）。浅色和深色模式外观相同。 | The background colour behind either asset is `#FEE4C0`, the artwork's top edge. Light and dark mode look the same. |

## 各平台做法 / How each platform does it

| 中文 | English |
|:---|:---|
| iOS（根目录示例、Example、Example-Swift、Flutter、React Native）：启动 storyboard 或 XIB，整张竖屏图按屏幕宽度等比显示、底部对齐，其余部分用背景色；屏幕较宽时改为按高度适配并居中。按比例铺满会在 19.5:9 的手机上裁掉大部分 @。 | iOS (root demo, Example, Example-Swift, Flutter, React Native): a launch storyboard or XIB with the whole portrait artwork, as wide as the screen and bottom aligned, the rest in the background colour; on a wider screen it fits the height, centred. Aspect fill would cut most of the @ off on a 19.5:9 phone. |
| Android 12 及以上：系统启动页用背景色，加正方形图作为 `windowSplashScreenAnimatedIcon`，图标留出内边距，避免圆形遮罩裁掉图案。 | Android 12 and later: the system splash has the background colour and the square artwork as `windowSplashScreenAnimatedIcon`, inset so the circular mask keeps the artwork. |
| Android 11 及以下：启动主题的 `windowBackground` 用背景色加居中图片，不拉伸。 | Android 11 and earlier: the launch theme's `windowBackground` is the background colour with the artwork centred, not stretched. |
| HarmonyOS：`startWindowIcon` 用正方形图，`startWindowBackground` 用该背景色，浅色深色相同。 | HarmonyOS: `startWindowIcon` is the square artwork and `startWindowBackground` is that colour, for light and dark. |
| 微信小程序：加载页由微信绘制，应用无法替换。 | WeChat Mini Program: WeChat draws the loading page; an app cannot replace it. |
| 限制：Android 12 及以上和 HarmonyOS 5.0（API 12，本仓库最低版本）只能在纯色背景上显示一个居中图标，无法用竖屏图铺满屏幕。 | Limit: Android 12 and later and HarmonyOS 5.0 (API 12, this repository's minimum) show one centred icon on a plain colour, so they cannot fill the screen with the portrait artwork. |

## 截图 / Screenshot

![iOS launch screens](assets/ios-launch-screens.png)

| 中文 | English |
|:---|:---|
| 已在模拟器上确认：Example 和 Example-Swift。根目录示例、Flutter 和 React Native 的 iOS 启动页只通过了 `ibtool` 编译检查，还没有在设备上看过。 | Seen on a simulator: Example and Example-Swift. The launch screens of the root demo and of the Flutter and React Native iOS examples passed an `ibtool` compile only; they have not been seen on a device. |
