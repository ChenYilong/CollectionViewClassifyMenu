# 启动图 / Launch screen

| 中文 | English |
|:---|:---|
| 每个示例应用启动时都显示 iOS 根目录示例的 `LaunchImage` 图片（2016 年）。该方案由仓库所有者于 2026-11-30 选定。 | Every example app shows the artwork of the iOS root demo's `LaunchImage` set (2016) while it starts. The owner chose it on 2026-11-30. |

## 素材 / Assets

| 中文 | English |
|:---|:---|
| [竖屏图](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/launch-art-portrait.png)（1242 × 2208）：2016 年的原图，现在没有启动页直接使用它，保留作参考。 | [Portrait artwork](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/launch-art-portrait.png) (1242 × 2208): the 2016 original; no launch screen uses it now, kept for reference. |
| [正方形图](../Example-Shared/LaunchArt/launch-art-square.png)（1024 × 1024）：完整图案，所有平台的启动页都用它。 | [Square artwork](../Example-Shared/LaunchArt/launch-art-square.png) (1024 × 1024): the whole artwork, used by every platform's launch screen. |
| 两种素材后面的背景色都是 `#FEE4C0`（图案顶部边缘的颜色）。浅色和深色模式外观相同。 | The background colour behind either asset is `#FEE4C0`, the artwork's top edge. Light and dark mode look the same. |

## 各平台做法 / How each platform does it

| 中文 | English |
|:---|:---|
| iOS（根目录示例、Example、Example-Swift、Flutter、React Native）：启动 storyboard 或 XIB，在背景色屏幕正中放 136 pt 见方的正方形图，与 Android 的 136dp 一致。所有者于 2026-11-30 选定居中显示。 | iOS (root demo, Example, Example-Swift, Flutter, React Native): a launch storyboard or XIB with the square artwork, 136 pt, in the middle of a screen in the background colour, the size of Android's 136dp. The owner chose the centred layout on 2026-11-30. |
| Android 12 及以上：系统启动页用背景色，加正方形图作为 `windowSplashScreenAnimatedIcon`，图标留出内边距，避免圆形遮罩裁掉图案。 | Android 12 and later: the system splash has the background colour and the square artwork as `windowSplashScreenAnimatedIcon`, inset so the circular mask keeps the artwork. |
| Android 11 及以下：启动主题的 `windowBackground` 用背景色加居中图片，不拉伸。 | Android 11 and earlier: the launch theme's `windowBackground` is the background colour with the artwork centred, not stretched. |
| HarmonyOS：`startWindowIcon` 用[缩到 476 像素的正方形图](../Example-Shared/LaunchArt/launch-art-square-476.png)，`startWindowBackground` 用该背景色，浅色深色相同。系统按原始像素显示启动图标：476 像素在像素密度 3.5 时是 136 vp（原图 1024 像素曾占屏幕宽度的 78%）；其他密度下大小略有差别。 | HarmonyOS: `startWindowIcon` is the [square artwork scaled to 476 px](../Example-Shared/LaunchArt/launch-art-square-476.png) and `startWindowBackground` is that colour, for light and dark. The system shows the start icon at its own pixel size: 476 px is 136 vp at density 3.5 (the 1024 px original covered 78 % of the screen width); at other densities the size differs a little. |
| 微信小程序：加载页由微信绘制，应用无法替换。 | WeChat Mini Program: WeChat draws the loading page; an app cannot replace it. |
| Android 12 及以上和 HarmonyOS 5.0（API 12，本仓库最低版本）只能在纯色背景上显示一个居中图标，所以所有平台都用居中布局。 | Android 12 and later and HarmonyOS 5.0 (API 12, this repository's minimum) can only show one centred icon on a plain colour, so every platform uses the centred layout. |

## 截图 / Screenshot

![iOS launch screens](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-launch-screens.png)

| 中文 | English |
|:---|:---|
| 已在模拟器上确认：Example 和 Example-Swift。根目录示例、Flutter 和 React Native 的 iOS 启动页只通过了 `ibtool` 编译检查，还没有在设备上看过。 | Seen on a simulator: Example and Example-Swift. The launch screens of the root demo and of the Flutter and React Native iOS examples passed an `ibtool` compile only; they have not been seen on a device. |

![Android launch screen, merged example](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/android-37-launch-screen-merged-example.png)

| 中文 | English |
|:---|:---|
| Android 原生合并版示例和 Flutter Android 示例：已在 API 37 模拟器上用冷启动录像确认（浅色和深色，录到的帧里没有空白帧）。鸿蒙原生示例：在 Mate 70 Pro 模拟器上录了两次冷启动，启动图居中，约占屏幕宽度的 35%（约 133 vp），录到的帧里没有空白帧。React Native 的 Android 示例只确认了资源能编译，React Native OpenHarmony 示例未构建，两者都没有在设备上看过。Android 11 及以下未验证。React Native 两端在 JavaScript 加载期间的画面未验证（OpenHarmony 端可能出现空白页）。 | Native merged Android example and Flutter Android example: confirmed on an API 37 emulator from cold start recordings (light and dark, no blank frame in the recorded frames). Native HarmonyOS example: two cold starts recorded on a Mate 70 Pro emulator; the artwork is centred, about 35 % of the screen width (about 133 vp), with no blank frame in the recorded frames. The React Native Android example only had its resources compiled and the React Native OpenHarmony example was not built; neither has been seen on a device. Android 11 and earlier are not verified. What both React Native examples show while the JavaScript loads is not verified (the OpenHarmony one may show a blank page). |
