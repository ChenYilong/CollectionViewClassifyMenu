# Example demo rules

Tag: `examples`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[examples] Example demo rules`; read this file when a task touches the tag. Moved from AGENTS.md word for word on 2026-11-22, when
AGENTS.md was limited to 200 lines; section names are unchanged, so a reference such as AGENTS.md "Example demo rules" now
means the section of that name here.


## Example demo rules

- **Animation playback controls.** Every example screen that shows animations (Lottie, PAG, Rive, GIF, symbol
  effects), on every platform (iOS, Android, React Native, Flutter, Mini Program, HarmonyOS), offers three controls
  that combine and act in real time: **Play all** (restart every animation from progress 0, once), a **speed slider**
  and a **loop switch**. Change the core library (and CYLTabBarController's animation engine) when an engine lacks
  the speed or loop API; never work around it in the example. Details, status per platform and the TODO:
  `docs/example-demo-rules.md`. The same rule, with the library-side notes, is in CYLTabBarController's
  `docs/Tab-Icon-Animation-Quick-Start.md` ("Playback controls in the animation examples").


## iOS examples and CI use Swift Package Manager, not CocoaPods

Owner's rule (2026-12-03): "要求iOS example 以及CI 使用SPM 替换cocoa pods 防止进行版本管理。CI和example 以及readme 需要移除cocoa pods
演示。改用spm" (the iOS examples and CI use SwiftPM instead of CocoaPods, so no Podfile pins need managing; CI, the examples and
README no longer demonstrate CocoaPods).

- Every native iOS example (`CollectionViewClassifyMenu.xcodeproj`, `Example/CYLMenuExample`, `Example-Swift/CYLTagEditorExample`,
  `Example-SPM`) adds the library as a local Swift package (the repository root, `Package.swift`), and CYLTabBarController through
  the source mirror `CYLTabBarController-Swift` by version (`from:`), declared in a manifest so it can say `traits: []`
  (`Example-SPM/CYLSPMExampleDependencies` is the pattern). No Podfile, no `Pods/`, no `.xcworkspace` for a native example.
- CI builds and tests them with `xcodebuild -project … -scheme …` (no `pod install`); it has no CocoaPods job.
- README shows SwiftPM only (the mirror `CollectionViewClassifyMenu-Swift`); it does not show a Podfile.
- `CollectionViewClassifyMenu.podspec` stays so existing CocoaPods users keep working, but nothing in CI lints or demonstrates it
  (owner's choice, 2026-12-03). The required check `pod lib lint` leaves the workflow; the owner removes it from master's ruleset. Its SwiftPM counterpart is
  the job `SwiftPM lint` (`scripts/spm-lint.sh`: manifest, files and license, resolve, device and simulator builds). CI keeps no
  CocoaPods command at all (owner, 2026-12-04, verbatim: "CI 的 pod lib lint 任务会失败。先修它。应该改为spm对应的指令，而ci不应该保留任何cocoapods相关指令。").
- **Flutter and React Native** (owner, 2026-12-03, verbatim: "Try Flutter's Swift Package Manager support and leave React Native
  as is (RN has no SwiftPM path yet)."): try Flutter's Swift Package Manager support for the Flutter example's iOS app (the
  plugin gets a `Package.swift`, `flutter build ios` migrates the Runner project; keep the Podfile only while Flutter still needs
  it); leave the React Native example as it is, on its tool-generated Podfile, because React Native has no SwiftPM path yet.
- **Flutter status (checked 2026-12-04):** the plugin `cyl_tag_list` already has `ios/cyl_collection_view_classify_menu/Package.swift` (FlutterFramework
  plus this repository as a local package), and the example's Runner project already contains Flutter's
  `FlutterGeneratedPluginSwiftPackage`; `example/pubspec.yaml` keeps `enable-swift-package-manager: false` because the tab bar's
  plugin `cyl_tab_bar_controller` (CYLTabBarController repository, `CrossPlatform/flutter_cyltabbar/ios/cyl_tab_bar_controller/Package.swift`)
  depends on the full CYLTabBarController repository by path (`../../../..`), while this repository's package uses the mirror
  `CYLTabBarController-Swift`: two packages would provide `CYLTabBarController` / `CYLAnimatedItem` (the 21 duplicate symbols the
  comment records). It moves when `cyl_tab_bar_controller` depends on the mirror by URL and version and the mirror has the SVGA trait
  the example uses (Rive exists); then: `enable-swift-package-manager: true`, the CYLTabBarController pods leave the Podfile.
- **Done 2026-12-06 (PR #55):** the Flutter example builds with `enable-swift-package-manager: true` and has no Podfile; the
  paragraph above is history. Rive and SVGA come through `example/ios/CYLTabBarTraits`.
- **Example/CYLMenuExample waits for mirror 1.100.3** (owner, 2026-12-04): CYLTabBarController-Swift 1.100.2 has Rive (trait
  `"Rive"`); PAG and SVGA arrive as traits (off by default) in 1.100.3. Then the Example moves in one go, with every animation
  playing (no still images). Traits replace the defaults: `traits: ["Lottie", "Rive", "PAG", "SVGA"]` (PAG clones about 365 MB of
  pag-ios). The clash with CYLSearchViewController-Swift (it brings the mirror `CollectionViewClassifyMenu-Swift`, the Example uses
  this repository as a local package) is to be solved by a local package in a folder named `CollectionViewClassifyMenu-Swift`,
  which overrides the remote one (as CYLDeallocBlockExecutor PR #54); verify it on macOS.
  Prepared (2026-12-04): the committed link `.example-packages/CollectionViewClassifyMenu-Swift` (to the repository root) and
  `Example/CYLMenuExampleDependencies/Package.swift` (this checkout, the tab bar mirror with Lottie and Rive, CYLSearchViewController-Swift);
  `scripts/spm-build.sh` builds it in its `override` step and fails if SwiftPM still clones the remote mirror. Only a root
  package overrides: a path dependency inside `CYLMenuExampleDependencies` failed on CI with "Conflicting identity" (2026-12-04), so
  that package depends on the mirror by URL and the `override` step builds it in a generated workspace next to a local package
  folder named `CollectionViewClassifyMenu-Swift`; the Example's Xcode project adds the link the same way. Mirror 1.100.2 leaves
  rive-ios unresolved when it is reached only through the `Rive` trait (CI and Swift 6.2.1, 2026-12-04), so the package also
  depends on lottie-spm and rive-ios directly (TODO for the tab bar session: fix it in the mirror, then drop them). With 1.100.3: bump it,
  add `"PAG", "SVGA"`, point the Xcode project at it, delete `Example/Podfile`, and drop the CocoaPods steps of `scripts/unit-tests.sh`,
  `scripts/example-screenshots.sh` and the two CI caches.
- **Done 2026-12-09 (PR #74, owner: "Example uses spm"):** `Example/CYLMenuExample.xcodeproj` uses the local package
  `.example-packages/CollectionViewClassifyMenu-Swift` and `Example/CYLMenuExampleDependencies` (tab bar mirror `from: "1.101.2"`,
  traits Lottie, Rive, PAG, SVGA, plus the product `CYLAnimatedItem`). `Example/Podfile`, the workspace and every CocoaPods phase are
  gone; `scripts/unit-tests.sh` and `scripts/example-screenshots.sh` build the project and run
  `scripts/fetch-animation-resources.py PAGResources` first (it was the Podfile's pre_install); the two CI CocoaPods caches are removed.
  Open the Example with `open Example/CYLMenuExample.xcodeproj` (no `pod install`). The paragraphs above and below are history.
- **Dependency problems during the migration** (owner, 2026-12-03): when a dependency has no usable SwiftPM version, ask the
  advisor first; if it is needed, a new repository that provides a SwiftPM version may be created (example given by the owner:
  the SVGA demo does not animate under SwiftPM because the mirror lacks SVGAPlayer and no SwiftPM version exists, so a new
  repository with a SwiftPM SVGAPlayer). Creating the repository is the owner's step (sessions cannot create repositories);
  record the advisor's recommendation and the new repository in this document.
- **Advisor's recommendation for the missing engines (2026-12-04)**: no new repository is needed yet.
  PAG: the official SwiftPM package `https://github.com/libpag/libpag-ios` `from: "4.5.106"` (Apache-2.0, a binary XCFramework,
  the same binary as the CocoaPods `libpag`, iOS 15 and both simulator architectures). SVGA: `https://github.com/jfyGiveMeFive/SVGAPlayer-Lite`
  `from: "1.0.8"` (the source of the CocoaPods `SVGAPlayerLite`, Apache-2.0, `Package.swift` since tag `v1.0.8`); risks: a bundled
  static Protobuf (duplicate symbols if an app also links Protobuf), ZipArchive pinned `exact: "2.4.3"`, the SwiftPM header is
  `SVGAPlayerLite.h`, one maintainer; ship its LICENSE and NOTICE. Fallback only if those risks bite: a new `CYLSVGAPlayer`
  repository built from the Apache-2.0 SVGAPlayer-iOS sources. GIF: no third-party package (ImageIO and QuartzCore only). Each
  engine becomes a trait of `CYLTabBarController-Swift` (the tab bar session's work).
- **Exception until upstream catches up (owner's choice, 2026-12-03): `Example/CYLMenuExample` keeps CocoaPods.** Its PAG, SVGA and
  GIF animation screens need engines that `CYLTabBarController-Swift` does not offer yet (only Lottie and Rive), and
  `CYLSearchViewController-Swift` depends on the mirror `CollectionViewClassifyMenu-Swift`, which clashes with the local package
  (the same `CollectionViewClassifyMenu` module from two packages). It moves when the tab bar mirror has those engines and the
  clash is solved; the tab bar session has been asked.

## Sectioned lists in demos use the tag list

- **Rule (owner's request, 2026-11-25).** When an example (demo) screen needs a list with section groups, such as a
  table view with sections, a list with section headers or an inset-grouped list, build it with
  CollectionViewClassifyMenu's tag list (`CYLTagListView`, `CYLTagListState` on HarmonyOS) instead of the platform's own
  grouped list. Use the tag list's section style:
  - One tag list; one section per group; the section title is the section header.
  - A tag shows only the **main title and the icon**. The secondary line (detail, subtitle) is not drawn in the tag.
  - **Colourful page, library plate.** The page behind the list is colourful (a gradient or an image, set in one shared place per example). The library draws the plate itself, one Liquid Glass card per section (sectionStyle insetGrouped, the default, with sectionBackgroundStyle = liquidGlass); the example draws no plate.
  - **Headers and icon colours.** Long headers use headerMaxLines 2 (a named constant); icon colours are static colours passed through the item style (menuStyleForItem + setIconColor), template images, never .alwaysOriginal.
  - **The tail fold control is itself a Liquid Glass tag**, icon only (the same tag background style as the other tags).
  - **Fold with the tail control, icon only.** Sections that have more rows than `defaultVisibleRows` fold with the core's **tail**
    fold control: the last tag of the section is the expand / collapse button and shows only the chevron icon, no More / Less text
    (`foldControl` position `tail`, content `icon`; JSON `"foldControl": {"position": "tail", "content": "icon"}`). Never use the
    header trailing More / Less control in an example.
  - Other positions and contents (`footer`, `headerTrailing`, `title`, `iconAndTitle`) stay available in the core; only the fold-styles demo screen
    (`CYLFoldStylesViewController`) shows them, because that screen exists to demo every variant. (Replaces the earlier rule "More / Less, header trailing", 2026-11-25.)
  - A tap on a tag does exactly what a tap on the replaced cell did (open the screen, select the row). The tag does not
    stay selected unless the cell did.
  - A **long press** on a tag shows the secondary line in a small floating callout with an arrow, through the tag list's
    long-press action API: data source `menuSubtitleForItem` (item key `subtitle`, `CYLTag.subtitle`) and
    `longPressAction` `"callout"` / `CYLTagLongPressActions.callout` (contract:
    [docs/tag-long-press-action.md](../tag-long-press-action.md)). Do not draw a popup in the example.
  - A title that does not fit one line wraps through the style's `titleMaxLines` (default 1; any number; every line
    shown with the named constant `CYLTagTitleMaxLinesUnlimited`, never a literal such as 0 or 999). The tag list leaves
    the number to the app; an example picks its own (the placeholder example uses 3).
  - If the tag list lacks an API the example needs, add it to CollectionViewClassifyMenu first (core first, every
    platform, documented), then use it from the example.
- **After such a change, re-test the contact-list long-press reordering.** Reordering is the tag list's built-in
  `reorder` long-press action; it must behave exactly as before (host tests, ui-test and a look on the emulator).
- Where the example lives in another repository, that repository vendors the library at a pinned commit (see
  [dependencies.md](dependencies.md)); update the pin instead of copying the code by hand.

## Search bars

- A search bar never covers any view, at any time: not the view controller's view, not a sibling, not a background
  view, not a bar item, in every state (scrolling, editing, Cancel shown) and at every Dynamic Type size. A screen
  whose navigation bar holds the search bar removes `.top` from `edgesForExtendedLayout`; a `CYLSearchBarView` is
  laid out against the safe area beside the content, and a colored area behind the status bar ends where the bar
  begins. `CYLSearchBarPlacementTests` checks every screen with a search bar through `CYLViewOverlapInspecting`;
  add a test there for each new one.


## Tab bars

- Tab bars are always at the bottom of the screen, including tab bars nested in
  a screen (such as scenario 2's category tabs); never move a tab bar to the top.
- A screen pushed from a tab sets `hidesBottomBarWhenPushed = YES`, so the
  parent tab bar is hidden after the push.
- Do not set a tab's root view controller `title`; set `navigationItem.title`,
  otherwise it replaces the tab item's title.
- Every example uses CYLTabBarController's tab bar (on each platform, its CYLTabBarController component), never a
  system tab bar. Owner, 2026-11-30: "截图二的example应使用ctltabbar 禁止使用系统tabbar" ("the example in screenshot two
  must use CYLTabBarController's tab bar; system tab bars are forbidden"). **No exception** (owner,
  2026-11-30: "不允许例外"). CYLTabBarController has a HarmonyOS implementation: the HarmonyOS build of the Flutter
  example calls that HarmonyOS core directly (see
  [HarmonyOS: the Flutter example calls the HarmonyOS tab bar core](harmonyos.md#harmonyos-the-flutter-example-calls-the-harmonyos-tab-bar-core)).
  While it still shows Material's bar, the pull request that carries this rule (#32) does not merge.

## Mini Program: AppID and who develops it

Owner's rule, 2026-12-01.

- The repository's `CrossPlatform/wechat-miniprogram/project.config.json` keeps `"appid": "touristappid"`, which WeChat
  DevTools rejects (`APPID_ERROR`).
- The WeChat Mini Program AppID is stored locally on the Windows computer, in
  `C:\w\cvcm-b\CrossPlatform\wechat-miniprogram\project.private.config.json` (git-ignored, outside this checkout; this
  rule authorizes reading that one file). **Use the `appid` value in that file.**
- Put the AppID only into a local copy of the project (for example a temporary folder with a short path), and delete
  the copy when the work is done. Never commit the AppID, and never write it into documents, logs, screenshot labels or
  replies. Preview, upload and release are not covered by this rule.
- **A macOS session forwards Mini Program development to a Windows session** (anything that needs WeChat DevTools: running,
  screenshots, device checks), with the context and the acceptance criteria
  ([sessions.md](sessions.md#session-roles-by-name-mac-for-ios-win-for-the-other-platforms)). The Windows session
  completes it.
- Windows steps: copy the project, set `appid` in the copy's `project.config.json`, then with the `wechatide` skill:
  `open_project_window`, `build_npm` (the tag list library comes from `packages/`; an old `miniprogram_npm/` copy is
  stale), then the checks and screenshots.

## Liquid Glass first, and an animated gradient behind the tab bar

Owner's rule, 2026-11-30. It applies to every example on every platform (iOS, Android, React Native, Flutter, Mini
Program, HarmonyOS).

### Styles and the switch

- The **tag list** uses the Liquid Glass style first (`backgroundStyle` = `liquidGlass`).
- **CYLTabBar** uses its Liquid Glass style first (`CYLTabBarStyleType.liquidGlass`, `styleType: 'liquidGlass'`).
- The example has **one switch** that changes both between Liquid Glass and flat (`flat` tag list background,
  `flatDesign` tab bar). It starts **on**: Liquid Glass is shown first. Its label is localized (source key `液态玻璃`:
  "Liquid Glass", zh-Hant "液態玻璃"). There is no second label for the off state.
- Where the system cannot draw Liquid Glass, the core library's own fallback is used; the example does not imitate
  glass. A flat tag keeps a visible fill or border.

### The backdrop behind CYLTabBar

- The view behind CYLTabBar (the tab's page, to the bottom edge of the screen) has a **gradient**. It is set in one
  shared place per example; pages, lists and bar containers above it are transparent where the backdrop must show.
- **Light mode has a light backdrop, dark mode a dark one** (owner, 2026-11-30: "白天要浅色低，暗黑要深色底", "light
  base by day, dark base in dark mode"). Without the difference an example cannot show how the components' own light
  and dark colours sit on the background. The backdrop follows the system's appearance and changes with it.
- **Colours**, a diagonal gradient from top left to bottom right, as in the owner's reference image of 2026-11-30
  (sampled from it and matched to tints of the two iTerm2 colours below):

  | Mode | Top left | Bottom right |
  |:---|:---|:---|
  | Light | `#A6FFE7` (`#00FFBC` at 35% over white) | `#B8B9CA` (`#00033F` at 28% over white) |
  | Dark | `#00033F` | `#005B6B` (`#00FFBC` at 35% over `#00033F`) |

- **Source colours:** the two main custom colours of the profile that the iTerm2 process running on the owner's Mac
  uses, read on 2026-11-30 (sRGB): `#00033F` (iTerm2 "Background Color") and `#00FFBC`
  (iTerm2 "Foreground Color"). Define each mode's pair once per example, as named constants.
- **The components keep their own colours.** The example sets no tag fill, title colour, fold control colour or card
  colour to suit the backdrop: the library's light and dark defaults are what is being tested. The switch sets only
  the tag list's `backgroundStyle`, `sectionBackgroundStyle` and a clear list background, and the tab bar's style.
  Where a default is not readable on either backdrop, record it as a gap of the component.
- Reading iTerm2 preferences is outside this repository: it needs the owner's authorization each time (`[repo-scope]`),
  reads only colour entries, and commits only hex values and key names (no profile name, no other preference). A
  Windows session does not read them itself: it forwards the task to a macOS session
  ([windows.md](windows.md#forward-the-iterm2-colour-reading-to-a-macos-session)).
- The example's own text on the backdrop follows the system's appearance too (dark text in light mode, light text in
  dark mode), so it needs no panel behind it.
- The status bar follows the appearance as well: dark text on the light backdrop, light text on the dark one. A page
  without a navigation bar, or with a transparent one, may need to say so itself.

### A page under CYLTabBar is full screen

A page that runs under the tab bar never insets its bottom: its scrolling view reaches the bottom edge of the screen,
draws and scrolls under the bar, and its last row can be scrolled above the bar.

- **Flutter:** with `Scaffold.extendBody`, use `SafeArea(bottom: false)` and give a native list what the bar covers:
  `bottomOverlayInset: MediaQuery.paddingOf(context).bottom`. A bottom `SafeArea` cancels `extendBody`. A Flutter
  `ListView` without its own `padding` handles it itself.
- **A native list under a bar its platform does not know** (Flutter's): the library's `bottomOverlayInset` (iOS and
  Android), never a spacer, a padding around the platform view or a fixed number.
- **Native iOS:** UIKit's tab bar controller insets by itself. A view put behind the page must not become the first
  subview unless the page names its scroll view with `setContentScrollView`.
- **Every example keeps a geometry test** of this. A screenshot cannot show it: the backdrop fills the band under a
  cut-off page, so it looks like part of the design. State on 2026-12-01:

  | Example | Geometry test |
  |:---|:---|
  | Flutter (iOS, Android) | `integration_test/tag_list_test.dart` and `classify_menu_test.dart`: the lists end at the bottom of the screen. Run on iOS and, on 2026-12-01 at `7d18e922`, on an Android emulator (API 37, x86_64): 2 / 2; scrolled to the end, the last row is above the bar in Liquid Glass and flat (light mode only) |
  | React Native (iOS) | UI test: at the end of the tag page the last tag is above the tab bar. The places list: TODO (macOS). The pages still use a fixed bottom padding of 120; TODO: the wrapper takes `bottomOverlayInset` (macOS) |
  | Native iOS | TODO (macOS) |
  | HarmonyOS (native) | `ohosTest/ets/test/FullScreen.test.ets`, Liquid Glass: the scrolling views of four tab pages end at the screen's bottom; the plus page's last table row scrolls above the bar. 2026-12-01: passes (x86_64 emulator). The flat `cyltabbar` bar sits below the pages, so with the switch off they are not full screen: TODO (the component) |
  | Android (native) | `src/androidTest/.../FullScreenTest.kt` (turn the three animation scales off first). 2026-12-01: **FAILS**: scrolling views end above the black system navigation bar (the theme opts out of edge-to-edge), and Classify and Filter cannot scroll their last rows above the tab bar. TODO (below) |
  | Flutter (HarmonyOS), React Native (Android, OpenHarmony), Mini Program | TODO (Windows) |

### The wave animation

- The gradient **moves with a wave effect**; a still gradient does not meet the rule.
- Reference shape, the same on every platform: the base is the diagonal gradient of the current mode (above). Over it,
  in the lower part of the screen (behind the tab bar), two translucent waves travel horizontally in opposite
  directions, one cycle in 8 s and 12 s, and loop without a visible seam. The waves keep each mode's character: light
  over the light page, dark over the dark page. Colour `#00FFBC` in both modes; opacity 0.25 and 0.4 in light mode,
  0.12 and 0.2 in dark mode. With 0.25 and 0.4 in dark mode the wave band was the brightest part of the dark screen
  (`#00C0A8` at the bottom, against `#00677A` in the owner's reference image; measured on iOS, 2026-11-30).
- The animation runs on the platform's compositor where one exists (for example Core Animation, the native driver of
  React Native) and does not relayout the page.
- It is **still** (first frame) when the system asks to reduce motion, and in screenshot and automated UI test runs
  (an endless animation stalls idle waits, for example Flutter's `pumpAndSettle`, and makes screenshots differ).
  It stops in the background and resumes in the foreground.
- Evidence: two or more frames taken at different times, since one screenshot cannot show motion.

### Status per example

Update the row when a platform changes.

| Example | Glass first | Switch | Gradient (light and dark) | Wave |
|:---|:---|:---|:---|:---|
| Flutter (Android) | DONE | DONE | DONE | DONE |
| Flutter (iOS) | DONE (macOS, `f8bf9cc0`) | DONE (macOS, `f8bf9cc0`) | DONE (macOS, checked on `40a0a0df`) | DONE (macOS, `1616c0cd`); status bar checked 2026-12-01 (light text in dark mode, dark text in light mode) |
| Flutter (HarmonyOS) | TODO | TODO | TODO | TODO; also the `cyltabbar` core tab bar |
| iOS (native, macOS) | DONE (`7b801b0e`) | DONE (`7b801b0e`; CYLTagEditorExample's tab bar: `cb2a8feb`, owner's choice to link the engine it needs) | DONE (`7b801b0e`) | DONE (`7b801b0e`) |
| React Native (JavaScript: macOS; Android check: Windows) | iOS DONE (macOS); Android DONE | iOS DONE; Android DONE (off, on, off, on without an exit, 2026-12-01, pin `a707c1ff`; the crash at `e4647950`, recorded as a known defect, did not occur) | iOS DONE (`9d79b828`); Android DONE | iOS DONE; Android DONE |
| Android (native) | DONE: tag lists and CYLTabBar (the Classify menu stays white, below) | DONE: one switch for tags and tab bar | DONE | DONE: moves; still with the system's animations off |
| HarmonyOS (native) | DONE: tag lists and CYLTabBar (`cyltabbar`) | DONE: one switch for tags and tab bar | DONE | Moves, still in test runs; **reduced motion TODO** |
| React Native OpenHarmony (Windows) | Tag lists: capsules seen; tab bar flat | TODO: none | TODO: none (light only seen) | TODO: none |
| Mini program | Code only, not run | Code only, not run (switch on the five tab pages; pushed tag lists follow it) | Light and dark: code only, not run | Code only, not run; reduced motion: CSS query, unverified (no base library setting) |

Flutter (iOS) wave, iOS 27.2 simulator, 2026-12-01 (`1616c0cd`): frames 3 s apart differ only low on the screen, light
and dark; with Reduce Motion they are identical; integration tests 2 / 2
([`ios-flutter-wave.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-flutter-wave.png)). iOS needs no native backdrop: the clear tag list shows Dart's
waves. Flutter reports iOS's Reduce Motion as `AccessibilityFeatures.reduceMotion`, which `disableAnimations` does not
include; the example checks both. The stop in the background was not observed. Correction (2026-12-01): the flat edge
above the tab bar on that sheet was a defect, the tag page cut off at the bar's top
([A page under CYLTabBar is full screen](#a-page-under-cyltabbar-is-full-screen)); it was there without waves too.

Flutter (Android) wave, same emulator, 2026-11-30: two frames 3 s apart differ only in the wave band, light and dark
([`flutter-android-wave.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/flutter-android-wave.png)). Dart draws the waves behind the page and the native
backdrop draws the same shapes under the tag list, both from the wall clock. Android only; Flutter iOS is a separate
row. With all three animation scales at 0, two frames 3 s apart are identical (reduced motion, 2026-11-30, the code
of `fd9f339a`). The stop in the background is in the code and was not observed on the emulator; test runs set
`cylStillBackdrop`, and screenshots can use `--dart-define=CYL_STILL=true`.

React Native (Android), API 37 emulator, 2026-11-30, release APK at `340ba56a`, pin `8ef055f0`: light and dark with
glass first ([`react-native-android-backdrop.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/react-native-android-backdrop.png));
two frames 3 s apart differ only in the wave band; with the system's animations off they are identical. Turning the
Liquid Glass switch off exits the app (2 of 2): `ClassCastException`, `ReactImageView` cannot be cast to `ViewGroup`,
at `CYLTabBarController.kt:255` of `react-native-cyltabbar` (CYLTabBarController `8ef055f0`), while the bar that
`App.tsx` rebuilds through its `key` commits its pages. Inferred, not verified: the native pages container's view id
collides with a React Native view id. The flat look was therefore not seen.

Repeated on 2026-12-01 on pin `e4647950`, with the examples' capsule radius restored (the screenshot above is from this
run): the same results, tags are capsules, and the switch-off crash is unchanged. Flutter (Android) on the same code:
no crash, integration tests 2 / 2, capsule tags.

React Native (Android) on pin `a707c1ff`, same emulator, 2026-12-01, the tree of `f862e740` outside iOS
([`react-native-android-a707c1ff.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/react-native-android-a707c1ff.png)): the switch off and on again does
not exit the app, light and dark (same process, nothing in the crash log); tags and tab bar change together; two light
frames 3 s apart differ low on the screen. The new commit carries CYLTabBarController's fix of the pages container id
(`90e0da22`). The e2e script still stops at its 川菜 step, as before. Dark gap, flat: the Search and Me icons of the
Lottie group cannot be seen (macOS records the same on iOS).

Android (native), API 37 x86_64 emulator, 2026-12-01, `69dc7faf`, pin `a707c1ff`
([`android-native-example-rule-light-dark.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/android-native-example-rule-light-dark.png)): every tab and the
five pages under Menu, light and dark; the switch off and on twice; a change of appearance with the app open: no crash.
Wave frames 3 s apart differ only in the lower band, light and dark, on a page with no other animation; with the
system's animations off two light frames are identical.

Open on native Android, TODO:

- **The tab bar's bottom inset does not reach pages** (full screen). Probe with the edge-to-edge opt-out removed:
  a bottom-inset listener on each of five scrolling views, set after the view was attached, was never called, also after
  `requestApplyInsets` 500 ms later (the window's own inset was 63 px). CYLTabBarController gives the bar's height to
  its pages as that inset, and its code notes that AppCompat's action bar passes insets on only when they change. Not
  isolated: a screen without an action bar, and a page present at the first dispatch. The example works nothing out
  by itself without the owner's OK (core first).
- Removing the opt-out alone is not enough: the status bar text vanished in light mode, the separate tag list screen
  drew above its action bar, and pushed pages ran under the gesture bar. It was not committed.
- `CYLClassifyMenu` paints fixed whites, so the Classify page's menu stays white in dark mode (the iOS component fixes
  white too): the owner's decision.
- Dark: some black animated icons on the Animations page barely show. The action bar is opaque.

HarmonyOS (native), Mate 70 Pro x86_64 emulator, 2026-12-01, pin `a707c1ff`
([`harmonyos-example-rule-light-dark.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/harmonyos-example-rule-light-dark.png)): the root tab bar is
CYLTabBar (`cyltabbar`, [vendored](../../harmony/cyltabbar/VENDORED.md) unmodified), Liquid Glass at the start and
FlatDesign with the switch off; the switch is at the end of each root page's navigation bar. In Liquid Glass the pages
reach the screen's bottom and leave room under the floating bar (the tag list's `bottomOverlayInset`, or bottom
padding in a scroll view). Switching builds the pages again, so a selection is lost (Flutter keeps it): TODO. Two
frames 3 s apart differ in the wave band; with the launch parameter `cylStill 1` (UI tests and screenshots) the waves
hold still. The stop in the background was not observed. Unit tests 257 / 257, UI tests 17 / 17. Long tab titles
(场景一：评价筛选, 场景二：搜索分类) stay on one line inside the bar; at `e4647950` they wrapped out of it. Three rounds
of taps on every tab and the plus button kept the same process, with no new fault log: the freeze that
CYLTabBarController reports in its own example did not occur here (its cause is not known from here).

Open, in `cyltabbar` itself (the copy is not edited here):

- The plus button has no accessibility label of its own; without a visible title it is read as the generic plus button
  name, not 查询筛选 (from its code; no screen reader was run).
- The flat bar is laid out below the pages, not over them.

Not seen on a screen: a badge on a HarmonyOS tag. The tag's badge anchor is the icon's or the title's own frame, not
the zero-size anchor that CYLTabBarController `c262d60a` fixed, and no page of the example showed a tag badge in these
shots.

TODO in the example: the waves do not hold still when the system asks to reduce motion. Searched on 2026-12-01 in the
SDK of DevEco Studio 6.0.1: `@ohos.accessibility` has no reduce-motion query; `@ohos.settings` has
`settings.display.ANIMATOR_DURATION_SCALE` (0 ends animations at once), deprecated since API 21. Not tried on a
device, so it is not used yet. Dark gap: the black icons of two animated tags (搜索,
我的) still barely show on dark glass (the component's own colours).

Seen on pushed pages in dark mode, the same before and after this change (compared with screenshots of the previous
commit): blank titles on some hot-search and tag-container tags, and light gray Discover titles on the search discover
page. TODO.

React Native OpenHarmony, same emulator, 2026-12-01 (first run,
[`react-native-openharmony-first-run.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/react-native-openharmony-first-run.png)): capsule tags; the tab bar is
flat and there is no switch, gradient or wave. Light mode only. TODO.

Gap on React Native Android: in light mode the status bar text stays white on the light backdrop. TODO.

Flutter (Android), API 37 emulator, 2026-11-30: both looks and the switch back, light and dark. Gap: CYLTabBar's
glass bar does not blur Flutter content. A static tab icon keeps its own colours by default, so an example with black
drawables sets `iconRenderingMode: 'template'` to let the bar's light and dark tint colours apply.

## Target names: no clash with a package target

Target names: no target of an example project has the name of a target in a Swift package it depends on (name the app target `<Name>-App`). Xcode 26.6 gave both one intermediates folder and failed with `Multiple commands produce`; Xcode 27.2 did not, so a green local build does not clear it. Check after adding or renaming a target or a package.

- Source: CYLDeallocBlockExecutor's experience, relayed by the owner on 2026-12-04. Symptom: `error: Multiple commands produce
  '.../Intermediates.noindex/<name>.build/Debug-iphonesimulator/<name>.build/...'` (SwiftFileList, `_lto.o`,
  `_dependency_info.dat`). The usual trigger is a CocoaPods to SwiftPM move: the old pod becomes a package target with the app's
  name, and the project often has the package's name too.
- Rename only the target (its `name` in `project.pbxproj`, its comments, every `.xcscheme` `BlueprintName`); keep `PRODUCT_NAME`,
  `PRODUCT_MODULE_NAME`, the bundle id and the scheme name. Search CI and scripts for `-target` or the old name. Verify with a new
  derived data folder (`Intermediates.noindex/<Name>-App.build` appears) and finally on CI's older Xcode.
- This repository hit it once (2026-12-03, "Unit tests (menu)"): the app target `CollectionViewClassifyMenu` against the root
  package's target of the same name; fixed in `41f5e6228` by renaming the target to `CYLClassifyMenuDemo` (before this rule named
  the `-App` suffix; any name that no package target uses is enough). Audit of 2026-12-04: no clash left (see
  `docs/issue-progress.md`).

## Read the example's instructions in full before example work

Owner's rule, 2026-12-09 (verbatim: "执行example 操作前，必须全文阅读example 对应的tag文件。再进行example操作。").

- Before any work on an example (building, running, editing, screenshots, tests) on any platform, read the whole
  instruction file of its tag, this file (`examples`), and the skill `docs/instructions/skills/cyl-examples/SKILL.md`. Read the
  platform's own tag file too when one exists (`harmonyos.md`, `windows.md`, `macos.md`). Then start the example work.
- Read the whole file, not a search hit or a section: the rules depend on each other (SwiftPM, mirrors, tab bar,
  Liquid Glass, full screen).

## Examples depend on the slim `-Swift` mirrors

Owner's rule, 2026-12-09 (source: CYLTabBarController issue #826; full rule in [dependencies.md](dependencies.md#depend-on-the-slim--swift-mirrors)).
An example and every sub-component the core depends on use the library's SwiftPM source mirror `<Library>-Swift` by
version, never the library's main repository (a CocoaPods `:git` pod, a git dependency or a script clone of the whole
repository downloads hundreds of megabytes; the mirror is a few megabytes).
