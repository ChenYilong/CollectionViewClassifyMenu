# Liquid Glass tag list: how each platform does it, and how it moves from the tab bar to `CYLAnimatedItemView`

This table explains, per platform, how CYLTabBarController's Liquid Glass tab bar is implemented and how that same scheme is carried
into the tag list through `CYLAnimatedItemView` (the view a tag is built on; its `itemBackgroundStyle = liquidGlass` is what the tag
list sets). One row per platform. **A row is appended when a platform's Liquid Glass tag list is finished**: glass tags, glass board and glass tail fold control in the core, tests green, and one capture over a high-contrast plate that shows blur, not only tint If a platform's tag list
does NOT use the tab bar's scheme, the reason is written in the row and the advisor's assessment of that reason is in
"Deviations and the advisor's assessment" below. Contract of the tag list's own glass options (`backgroundStyle`,
`sectionBackgroundStyle`, the unset-background rule): [tag-liquid-glass.md](tag-liquid-glass.md) and
[tag-section-style.md](tag-section-style.md).

| Platform | How the Liquid Glass tab bar is implemented | How the scheme moves to `CYLAnimatedItemView` (the tag list) |
| --- | --- | --- |
| iOS | The system. On iOS 26 the tab bar is the system `UITabBar`: the glass material, the blur and the lensing of what is behind it are drawn by the system, which always knows what is behind the view. Below iOS 26 the bar is a flat bar (`CYLFlatDesignTabBar` uses a `UIVisualEffectView` blur). | The tag is not a `UITabBar`, so the item draws the SAME system material itself: `CYLAnimatedItemView.itemBackgroundStyle = .liquidGlass` puts a glass effect view (`CYLLiquidGlassView`, a `UIVisualEffectView` with a `UIGlassEffect`: CYLTabBarController `CYLAnimatedItem/Swift/CYLLiquidGlass.swift:60,106`, tinted with the tag's EXPLICIT background color, default frosted tint when unset) behind the tag content; the system samples whatever is behind it (a gradient page shows through, no source is passed). Below iOS 26 the tag is flat. Nothing to expose: no backdrop parameter exists or is needed. The tag list sets `itemBackgroundStyle` from `CYLMenuStyle.backgroundStyle`, and draws the section board the same way from `sectionBackgroundStyle`. |
| HarmonyOS | A blur imitation drawn with ArkUI: `CYLLiquidGlassCapsuleModifier` / `CYLLiquidGlassContainerModifier` (`cyltabbar/CYLLiquidGlass.ets`; API 12 to 21 have no system glass material, so the glass is a blur with a light or dark tint) use the shared constants of `cylanimateditem`'s `CYLLiquidGlass` (blur radius, saturation, light/dark brightness) and ArkUI's `backgroundEffect` / `backgroundBlurStyle`, which sample what is rendered behind the component (the pages) with no source to pass; `CYLLiquidGlass.isActive()` is true on every supported API. | The same constants and the same ArkUI call, through the item: `CYLAnimatedItemBackgroundModifier` (`cylanimateditem/CYLAnimatedItemBackground.ets`) applies `backgroundEffect({radius, saturation, brightness})`, the tint as `backgroundColor`, the corner radius and `clip`, when `itemBackgroundStyle = liquidGlass`; the tag list sets it from `CYLMenuStyle.backgroundStyle` (tags) and `sectionBackgroundStyle` (the board). ArkUI samples what is behind the component, so no backdrop parameter is needed. |
| Mini program | CSS: the tab bar's lens is `backdrop-filter: blur(16px) saturate(180%)` over a translucent tint with a faint top highlight; the browser samples what is painted behind the element in the same stacking context. Where the WebView does not support `backdrop-filter` only the tint stays, as in the tab bar. | The same helper through the item: `cylAnimatedItemBackground` (`cyl-animated-item/cyl_animated_item_model.js`) emits the tint, `backdrop-filter:blur(16px) saturate(180%)` and the highlight when `itemBackgroundStyle = 'liquidGlass'`; `cyl-tag-list` uses it for the tags and for the board (`sectionBackgroundStyle`). Nothing is passed; the list's own background must not be opaque (the example sets a clear list background), or the blur samples that. |
| Android | The tab bar draws its glass ITSELF in its own `draw`: `CYLLiquidGlassTabBarStyle` calls `CYLGlassBackdrop.draw(canvas, pages, ...)` with `pages = tabBarController.pagesContainer`, a SIBLING of the bar (the pages extend under the floating bar): the sibling's views are recorded into a `RenderNode` and a `RenderEffect` blur (API 31+) and a `RuntimeShader` refraction (API 33+) are applied inside the capsule, plus a surface tint, a highlight and an outside shadow. A source that is not an ancestor is what makes the sampling legal. | `CYLAnimatedItemView.itemGlassBackdropSource: View?` (public, default null = the window root) is passed to the item's glass layer (`CYLLiquidGlassView.backdropSource`), so a tag can sample a view that is behind it and is not its ancestor; the stack (`CYLAnimatedItemStackView.itemGlassBackdropSource`) forwards it to the items it hosts. The tag list adds `CYLTagListView.backdropSource: View?` and forwards it to every tag, the tail fold cell and every section board. With no source (null) or an ancestor, the glass draws the frosted tint and a hairline rim only (never invisible); below API 31 the item is flat. See "Deviations" item 2 for the one difference with the tab bar. **Status: pending** (tests green; the striped-plate capture on an API 31+ device and the scroll check below are not done). |

Verified by: iOS compile only so far (the Mac session; no capture in this table); HarmonyOS 180 host tests, 14 emulator UI tests and an emulator capture of the Flows tab (the tail fold control is NOT yet a glass tag there: open); mini program 284 tests, never seen in WeChat DevTools; Android 245 unit tests (8 new for `backdropSource`).

**The board and the tag are one glass.** The section board (`sectionBackgroundStyle = liquidGlass`) is drawn by the same
`CYLAnimatedItemView` glass as a tag capsule, so it has the same blur, the same frosted default tint and the same lit edge (the rim /
top highlight); only the corner radius and the size differ. With no `sectionBackgroundColor` the board hands NO tint (exactly as an unset
glass tag does), so the tag's default frosted tint applies to it. HarmonyOS and the mini program used to give the board a tint of its own
(`cyl_section_glass_tint`, `SECTION_COLORS.*.glassTint`); both are removed (`CYLSectionStyleColors.glassTint` is now the "no color" value;
mini: `resolvedSectionBackgroundColor` is `''` under unset glass). iOS drew an unset board with a plain `UIGlassEffect` view
(`CYLTagListCardView.plainGlassView`); that path is to be removed so the board goes through `CYLAnimatedItemView` too (Mac session).
Android already did. Tests: Android `anUnsetGlassBoardIsTheSameGlassAsAGlassTagNoTintOfItsOwn`, mini `the board shares the glass tag's
tint, blur and edge highlight`, HarmonyOS `theGlassCardTintIsTheAppColorElseTheModeAwareDefault`. Edge-glow capture over a dark, high
contrast plate: still to be taken on each platform.

Platforms not yet in the table: React Native (see "Deviations" item 3). Flutter on Android is in the next section.

## Flutter on Android: the wrapper's `backdrop` (2026-11-30)

Flutter draws its own picture, which the native glass cannot sample. The wrapper takes one configuration key,
`backdrop: {"colors": ["#RRGGBB", ...], "stops": [...], "spansWindow": true}` (at least two colors; `stops` and
`spansWindow` are optional; an empty map removes it; a configuration without the key keeps it). Its Android side draws
the gradient as a view **behind** the native list, in the same `FrameLayout`, and names it as
`CYLTagListView.backdropSource`; with `spansWindow` the gradient runs down the whole window, so it continues the one
the app paints in Dart. Set `style.backgroundColor` to `#00000000` so the list lets it show. The core is unchanged.
iOS ignores the key.

The example (`example/lib/glass_style.dart`) follows the system's appearance with a diagonal gradient, `#A6FFE7` to
`#B8B9CA` in light mode and `#00033F` to `#005B6B` in dark mode ([the rule](instructions/examples-liquid-glass.md#the-backdrop-behind-cyltabbar)),
sets no tag or title colour, and has one "Liquid Glass" switch that restyles the tag lists in place and sets the tab
bar's `styleType` to `liquidGlass` or `flatDesign`.

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/android-flutter-light-dark-backdrop.png" width="720" alt="Flutter on Android in light and dark mode, Liquid Glass and flat">

Seen on an API 37 emulator: both modes and both looks on the tag page, the classify page and the filter sheet; the
system's mode changed while the app ran, and the backdrop and the list followed; the Dart and native gradients meet
without a visible seam. A blur is hard to see on a smooth gradient: the glass shows as its rim, highlight and tint.
Not checked: scrolling (the tag page did not scroll), API 31 and 32, below API 31. With the library's own colours, the
black Lottie icons are nearly invisible in dark mode and the light grey SVGA icons are faint in light mode.

**The tab bar.** On Android the glass bar samples the native controller's own pages, which are empty in a Flutter app,
so it does not blur Flutter content under it (CYLTabBarController's to change). It follows the system's dark mode. A
static icon keeps its own colours unless a rendering mode or an icon colour is set (CYLTabBarController's rule), so the
example sets `iconRenderingMode: 'template'`: both states then take the bar's tint colours (seen light and dark, glass
and flat).

## Deviations and the advisor's assessment

Where a tag list does not simply reuse the tab bar's way of getting the sample, this section says why, and the advisor's assessment of
the reason is recorded here (a platform's row is not final until its assessment is in).

1. **iOS: the tab bar is a system tab bar, the tag is a custom view with the same material.** Reason: tags cannot be `UITabBar` items,
   and the system exposes the glass material to custom views through `UIGlassEffect`. Same system sampling, different container.
2. **Android: the tab bar knows its source, the tag list gets it from the app.** Reason: the tab bar sits beside a known sibling
   (`pagesContainer`); a tag list lives INSIDE the page, so every view that contains it (the window root, the pages) is an ancestor and
   sampling an ancestor is illegal (`isInside()`: it would redraw views that are recording right now). The only legal sources are views
   behind the list that are not ancestors: only the app can name sibling content behind the list, so the library takes it as one parameter and does not guess.
   Follow-up (needs a CYLTabBarController change, the glass view takes a View, not a Drawable): the nearest ancestor's background
   `Drawable` is a legal source (drawing it redraws no recording view) and would cover "a gradient set as the page background" with no wiring.
   Scroll: a tag moves with its list, the tab bar does not. The check on an API 31+ emulator (CYLTabBarController `afc59d1c`, a plate
   behind a `ListView` with the list as its header) showed the glass at rest samples the plate but is NOT resampled after a 600 px swipe
   (the glass samples in `onDraw` only and the child display lists are cached). Fixed in `CYLTagListView` (a pre-draw listener that
   invalidates the glass layers when the list's place in the window or its scroll offsets change); the capture after the fix is still to be taken.
3. **React Native (not done) and Flutter (Android: see "Flutter on Android" below), four cases, not one:** React Native renders real native views, so the gradient behind an RN
   tag list is a native view: RN-iOS should already work through the system glass with a clear list background (to verify on the Mac),
   RN-Android needs the bridge to name that view (for example a `nativeID` or ref resolved natively to `backdropSource`). Flutter draws
   its own surface: Flutter-Android cannot record it into a `RenderNode` when the example uses a SurfaceView composition (check which
   mode it uses: a real blocker if so); Flutter-iOS likely samples the Flutter layer beneath (to verify on the Mac). Earlier messages
   saying "Flutter/RN blocked" were too broad.

### Advisor assessment (recorded)

- Item 1 (iOS): sound; cite the code (done above); the below-iOS-26 fallback must be stated as it is (flat for the tag).
- Item 2 (Android): acceptable for v1, but "only the app knows" was too strong (see the ancestor-background follow-up) and the scroll
  behaviour is unverified: the row stays **pending** until the API 31+ capture after the scroll fix is in.
- Item 3 (RN, Flutter): not sound as first written (RN renders native views); rewritten as four cases above.
- HarmonyOS: a possible fourth deviation, checked: tab bar and item both use ArkUI `backgroundEffect` with the shared tokens, so no
  deviation; but the tail fold control is not glass on HarmonyOS yet (open, the examples rule needs it).

## HarmonyOS capture (example page `CYLTagGlassDemoViewController`, 2026-11-26)

`https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/harmonyos-emulator-glass-demo-light.jpeg` and `harmonyos-emulator-glass-demo-dark.jpeg` (emulator, tab bar pin `98966c43`, taken after the example set `cyl_colorMode`):
glass tags, the glass section board and the glass tail fold cell on a black / white / red / blue / green plate. Seen: the board and the tags
both have the lit edge, the tail chevron is now a glass capsule like the tags (it was an opaque capsule), and in dark mode the long header
title "滚动隐藏：模拟意外情况（issue #13）" wraps to two lines with the "More ⌄" fold control in full at the right end (the header-room model).
Not seen: the More and clear icon buttons next to the fold control (the page's data source does not enable them), and the light-mode header
text on the black band and the dark-mode tags on the white band are unreadable, because the plate is a fixed colour set in both modes (a
property of the demo plate, not of the library). No "before" capture was taken.

Dark mode needs the app's color mode: `cylanimateditem` reads AppStorage `cyl_colorMode` ('dark' / 'light'; CYLTabBarController's
`cyl_updateColorMode` sets it, light when unset). An app that uses the tag list without the tab bar module must set the key itself, or
every glass is drawn in its light variant in dark mode (grey, bright tags and board; this is what the first dark captures showed). The
ClassifyMenu example sets it in `EntryAbility` (`syncGlassColorMode`, `onConfigurationUpdate`). Whether `cylanimateditem` should fall back
to the system mode by itself is the owner's decision (tab bar repo); the recaptured dark page now has dark translucent tags and board, the
uniform rim, and the long header title wrapped with "More ⌄" in full.

## 2026-11-30: React Native 的 iOS 验证（db5cab17） / React Native on iOS (db5cab17)

| 中文 | English |
|:---|:---|
| React Native 示例（iOS）：默认液态玻璃，一个开关同时切换标签列表和 CYLTabBar；渐变背景带两层波浪动画。扁平标签栏需要 `CYLTabBarController/CYLFlatDesignTabBar`，它依赖 Swift 版 Lottie 引擎，因此示例改用 `CYLAnimatedItem/LottieSwift`（lottie-ios 4.6.1）。UI 测试通过。安卓未验证；原生 iOS 示例尚未实现。 | React Native example on iOS: Liquid Glass first, one switch changes the tag lists and CYLTabBar; the gradient backdrop has two animated waves. The flat tab bar needs `CYLTabBarController/CYLFlatDesignTabBar`, which depends on the Swift Lottie engine, so the example now uses `CYLAnimatedItem/LottieSwift` (lottie-ios 4.6.1). The UI test passes. Android is not verified; the native iOS examples are not done yet. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-rn-glass-wave-backdrop.png" width="900" alt="React Native on iOS: Liquid Glass, a later frame, and flat">

## 2026-11-30: Flutter 的 iOS 验证（721d530b） / Flutter on iOS (721d530b)

| 中文 | English |
|:---|:---|
| Flutter 示例（iOS）：开关可切换标签列表与 CYLTabBar 的液态玻璃与扁平样式；集成测试 2/2 通过。需要在 iOS Podfile 中加入扁平标签栏子库和 Swift 版 Lottie 引擎。渐变目前是静态的。已知问题：标签页状态栏文字在深色顶部显示为黑色。React Native 的静止模式对照：两帧差异为 0。 | Flutter example on iOS: the switch changes the tag lists and CYLTabBar between Liquid Glass and flat; integration tests 2 / 2. The iOS Podfile needs the flat tab bar subspec and the Swift Lottie engine. The gradient is still. Known: the status bar text on the tag page is black on the dark top. React Native still-mode control: two frames differ by 0 samples. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-flutter-glass-flat.png" width="800" alt="Flutter on iOS: Liquid Glass and flat">

## 2026-11-30: 浅色与深色背景分开（React Native iOS，50d10f4d） / Separate light and dark backdrops

| 中文 | English |
|:---|:---|
| 仓库所有者决定：浅色模式 `#A6FFE7`→`#B8B9CA`，深色模式 `#00033F`→`#005B6B`，从左上到右下；示例跟随系统外观，组件保持自己的深浅色样式。取代当天较早的单一深色渐变。React Native iOS 已完成，UI 测试通过。已知：部分单色演示图标在其中一种模式下偏淡。 | Owner's decision: light `#A6FFE7`→`#B8B9CA`, dark `#00033F`→`#005B6B`, top-left to bottom-right; examples follow the system appearance and components keep their own light and dark looks. It replaces the single dark gradient of earlier the same day. Done on React Native iOS; the UI test passes. Known: some one-colour demo icons are faint in one of the modes. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-rn-light-dark-backdrop.png" width="900" alt="React Native on iOS in light and dark mode">

## 2026-11-30: 原生 iOS 示例（dfb2cdba） / Native iOS examples

| 中文 | English |
|:---|:---|
| 两个原生示例共用 `Example/Shared/CYLExampleAppearance.swift`：每个页面带浅色或深色背景和波浪，一个本地化开关切换液态玻璃与扁平。CYLMenuExample 的 CYLTabBar 随开关切换（链接 `CYLFlatDesignTabBar`，Lottie 引擎改为 Swift 版）。CYLTagEditorExample 有开关和背景，但它按设计不链接任何动画引擎，而扁平标签栏子库会带入 Lottie 引擎，所以它的标签栏暂时没有扁平样式（待仓库所有者决定）。测试：menu 37、example 257、swift 23 项全部通过，库编译无警告，pod lib lint 通过。未单独截图：CYLTagEditorExample。 | Both native examples share `Example/Shared/CYLExampleAppearance.swift`: every page has the light or dark backdrop with waves, and one localized switch changes Liquid Glass and flat. In CYLMenuExample CYLTabBar follows the switch (it links `CYLFlatDesignTabBar`; its Lottie engine is now the Swift one). CYLTagEditorExample has the switch and the backdrop, but by design it links no animation engine, and the flat tab bar subspec brings the Lottie engine, so its tab bar has no flat style yet (owner's decision pending). Tests: menu 37, example 257 and swift 23 all pass, the library builds without warnings, pod lib lint passes. No screenshot of its own yet: CYLTagEditorExample. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-native-light-dark-glass.png" width="900" alt="Native iOS example: light and dark, Liquid Glass and flat">

## 2026-11-30: Flutter iOS 浅色与深色（40a0a0df） / Flutter on iOS, light and dark

| 中文 | English |
|:---|:---|
| Flutter 示例（iOS）在浅色和深色模式下都使用各自的背景；深色模式状态栏文字为白色（此前深色顶部上的黑字问题已解决）；标签栏的 SF Symbols 图标显示正常；集成测试 2/2 通过。波浪动画尚未实现。 | The Flutter example on iOS uses each mode's own backdrop; the status bar text is white in dark mode (the earlier black text on the dark top is fixed); the tab bar's SF Symbols look right; integration tests 2 / 2. The wave is not done yet. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-flutter-light-dark.png" width="900" alt="Flutter on iOS in light and dark mode">

## 2026-11-30: CYLTagEditorExample 的扁平标签栏（cb2a8feb） / Flat tab bar in CYLTagEditorExample

| 中文 | English |
|:---|:---|
| 仓库所有者选择让该示例链接动画引擎，从而支持扁平 CYLTabBar（取代上文“待决定”）。“没有动画引擎时只显示静态图”的测试已删除，其中在有引擎时仍成立的断言保留。Swift 测试 22 项全部通过。 | The owner chose to link the animation engine so that this example has the flat CYLTabBar (replaces "decision pending" above). The tests of an app without an engine were removed; the checks that still hold with an engine are kept. All 22 Swift tests pass. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-tag-editor-light-dark-glass.png" width="900" alt="CYLTagEditorExample: Liquid Glass and flat, light and dark">

## 2026-12-01: React Native iOS 胶囊标签复测（40c27c79） / React Native on iOS, capsule tags (40c27c79)

| 中文 | English |
|:---|:---|
| 在固定版本 `e4647950` 上重拍浅色与深色模式：默认液态玻璃、胶囊标签、波浪在动，开关同时切换标签列表和标签栏。iOS UI 测试 1/1 通过，Flutter iOS 集成测试 2/2 通过。缺口：深色扁平样式下，Lottie 一组的 Search 和 Me 图标看不见。TODO。 | Retaken in light and dark on pin `e4647950`: Liquid Glass first, capsule tags, moving waves, and the switch changes the tag lists and the tab bar. The iOS UI test passes 1 / 1 and Flutter's iOS integration tests 2 / 2. Gap: in the dark flat look the Lottie group's Search and Me icons cannot be seen. TODO. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-rn-glass-wave-backdrop.png" width="900" alt="React Native on iOS in light and dark: Liquid Glass, a later frame, and flat"> 2026-12-01, `40c27c79`.

## 2026-12-01: Flutter iOS 波浪（1616c0cd） / Flutter on iOS, waves (1616c0cd)

| 中文 | English |
|:---|:---|
| Flutter 示例在 iOS 上有移动的波浪（浅色与深色）；开启“减弱动态效果”后静止。集成测试 2/2 通过。 | The Flutter example has moving waves on iOS, light and dark; they stand still with Reduce Motion. Integration tests 2 / 2. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-flutter-wave.png" width="900" alt="Flutter on iOS: waves in light and dark, still with Reduce Motion"> 2026-12-01, `1616c0cd`.

## 2026-12-01: 标签栏下的页面全屏（bb80041a） / Full screen under the tab bar (bb80041a)

| 中文 | English |
|:---|:---|
| 此前 Flutter 标签页在标签栏顶部被截断。现在列表延伸到屏幕底部，在标签栏下方绘制和滚动，最后一行可滚到标签栏上方。 | The Flutter tag page was cut off at the top of the tab bar. The list now reaches the bottom of the screen, draws and scrolls under the bar, and its last row scrolls above it. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-flutter-full-screen-tab-bar.png" width="900" alt="Flutter on iOS: full screen under the tab bar, the last row above it"> 2026-12-01, `bb80041a`.

## 2026-12-01: CYLTabBarController 固定到 a707c1ff / CYLTabBarController pinned at a707c1ff

| 中文 | English |
|:---|:---|
| 换版本前后对比 iOS 示例的标签栏，没有看到可见变化。选中加号页时，选中框下的“+”号发虚，换版本前后相同。标签栏只比较了浅色模式的这两个画面。标签按钮的玻璃有变化：更透明，边缘高光更亮（上游 `1e1b0963`，`CYLAnimatedItem` 默认透明玻璃），浅色下文字清楚。深色模式没有检查。 | The iOS example's tab bar before and after the repin shows no visible change. With the plus page selected, the + under the selection lens looks soft, the same before and after. For the tab bar only these two screens, light, were compared. The tags' glass did change: clearer, with brighter edges (upstream `1e1b0963`, clear glass by default in `CYLAnimatedItem`); titles are readable in light. Dark mode was not checked. |

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-repin-a707c1ff-tab-bar.png" width="900" alt="The iOS tab bar before and after the repin, plus page and Reviews selected"> 2026-12-01, `f862e740`.

<img src="https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-repin-a707c1ff-tag-glass.png" width="900" alt="Liquid Glass tags before and after the repin"> 2026-12-01, `f862e740`.
