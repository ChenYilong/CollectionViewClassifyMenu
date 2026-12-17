# Flutter and React Native wrappers (flutter/, react-native/)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (read only; nothing was built, run or tested).
Replaces the notes of commit 03707ba2. Per-declaration detail: api-reference/flutter-react-native-library.md, -examples.md,
-tests.md, -scripts.md (hand-written from the read, not script-generated; a declaration can be missing).
Reading depth: every Dart, Swift, Objective-C++, Kotlin, ArkTS, TypeScript, Python, shell, gradle, podspec, Package.swift,
pubspec, package.json, config and test file of both trees was read in full. Skimmed or not read as text: binary assets
(png, riv, svga, sqlite, keystore, jar), the generated `strings.dart` / `dataStrings.ts` tables (head and tail only), the two
`oh-package-lock.json5` files and `harmony-example/package-lock.json` (521 KB, head only), the Xcode `project.pbxproj` files
(grepped for packages, targets, deployment and bundle ids), storyboards, vector drawables, Contents.json, CODE_OF_CONDUCT.md
(head), CONTRIBUTING.md (read), and the `.yarn/releases/yarn-4.18.1.cjs` bundle (a vendored Yarn release; not source, ignored).
`node_modules` is not tracked. Counts: 367 tracked files outside `.yarn/`.

Both wrappers host the native list and never redraw tags. A configuration map (the keys of the native configuration, strings
work for every value) is passed through; `asset:<key>` strings are resolved per platform.

## What changed since 03707ba2 (by reading the current files)
- Renames. Flutter package `cyl_tag_list` is now `cyl_collection_view_classify_menu` (pubspec.yaml:1, version 1.0.6, CHANGELOG
  1.0.6); library file `lib/cyl_collection_view_classify_menu.dart`; iOS folder, Swift package, target and podspec carry the new
  name (ios/cyl_collection_view_classify_menu/...); the HarmonyOS part is `cyl_collection_view_classify_menu_ohos`
  (pubspec.yaml:1 in flutter/cyl_tag_list_ohos). The folder names `cyl_tag_list` / `cyl_tag_list_ohos`, the Dart classes
  (`CylTagListView`, `CylTagListController`), the view type `com.cyl.cyl_tag_list/view`, the method channel names and the Android
  package `com.cyl.cyl_tag_list` are unchanged. The React Native npm name is `cyl-collection-view-classify-menu-react-native`
  (package.json:2, version 0.1.0); the folder, repository URLs and the pod name `CylTagList` still use the old name.
- Android core coordinate: `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0` in both
  (flutter/cyl_tag_list/android/build.gradle.kts:89, react-native/.../android/build.gradle:42), resolved from the local Maven folder
  `android/merged/library/build/repo` (property `cyl.classifymenu.repo`) unless the published build rewrites it.
- The iOS plugin of Flutter and the React Native bridge both subclass `CYLTagListView` (`CylHostedTagListView`) to override
  `tagItemAnimationViewContentMode()`; Android does the same (Kotlin `CylHostedTagListView`). The widget/prop `animationContentMode`
  (`aspectFit`, `aspectFill`, `scaleToFill`) is new on all of: Dart, RN prop, iOS, Android. HarmonyOS Flutter forwards it
  (`hostContentMode`); the RN HarmonyOS component does not read it.
- New widget parameters and controller calls: `sizesToContent`, `bottomOverlayInset`, `androidHybridComposition`,
  `onLongPress`, `onTagDeleted`, `onExpandedChanged`, `onSelectionChanged`, `onContentHeightChanged`, and `state()` /
  `contentHeight()` / `applyConfiguration()` on the controller. `_CylTagListViewState` now has `didUpdateWidget` (it forwards
  `bottomOverlayInset`, the content mode and `sizesToContent`; a new `configuration` or a new `controller` is still not forwarded).
- Flutter Android picks the platform view per configuration: texture layer (`AndroidView`) by default, Hybrid Composition
  (`PlatformViewLink` + `initExpensiveAndroidView`) when any string of the configuration ends in `.riv` / `.pag` (query and
  fragment ignored), or when `sizesToContent` is true, or when `androidHybridComposition: true`. The choice latches towards
  Hybrid Composition once (lib/...dart:207-223, 400-455). With `sizesToContent` on Android, Dart sends the visible rectangle of
  every vertical scrollable above the list (`setVisibleRect`, dp) so the native list keeps views only near the screen (issue #9).
- Flutter Android wrapper draws a `backdrop` (gradient plus two sine waves) behind the list under the key `backdrop` of the
  configuration, because Android's Liquid Glass cannot sample Flutter's picture (CylTagListPlugin.kt:128-152, 250-323). iOS ignores it.
- Flutter HarmonyOS plugin now answers `applyConfiguration`, `setBottomOverlayInset`, `setAnimationContentMode`, `state`,
  `contentHeight` (CylTagListOhosPlugin.ets:128-172). This closes old finding 13. It still sends only `onTap`, `onSelectionChanged`
  and `onContentHeight`: `onLongPress`, `onDelete` and `onExpandedChanged` never fire on HarmonyOS (no sender in the file).
- React Native iOS is split into three Swift Package targets for `npx react-native spm`: `CylTagListBridgeAPI` (protocol
  `CylTagListBridging`, ios/BridgeAPI), `CylTagListBridge` (Swift, ios/Bridge/CylTagListBridge.swift) and `CylTagList`
  (Objective-C++ Fabric view, ios/Component). The old flat `ios/CylTagListBridge.swift` and `ios/CylTagListView.{h,mm}` moved.
  The `.mm` finds the bridge by `NSClassFromString(@"CylTagListBridge")` (CylTagListView.mm:25). The podspec still builds them
  all (`ios/**/*.{h,m,mm,swift,cpp}`, minus Package.swift) and depends on pod `CollectionViewClassifyMenu` without a version.
- React Native events are now `onTagTap`, `onTagLongPress`, `onTagDelete`, `onExpandedChange`, `onSelectionChange` (itemsJSON),
  `onContentHeightChange`; command `playAll`; props `configuration` (JSON string), `animationSpeed` (0 = own speed),
  `animationLoops`, `bottomOverlayInset`, `animationContentMode`. `src/CylTagListConfiguration.ts` (14 KB) types the style keys and
  exports value objects (`CylSectionStyle`, `CylFoldControlContent`, `CylTagAnimationContentMode`, ...). A web stub renders an empty `View`
  (src/CylTagListView.tsx).
- Examples: both examples are now full-screen under CYLTabBarController's tab bar with a raised plus button, a gradient backdrop
  with waves, a Liquid Glass switch, and a classify page on the shared sqlite database. New files: Flutter `glass_style.dart`,
  `many_tags_page.dart`; RN `Backdrop.tsx`, `ManyTagsPage.tsx`, `Root.tsx`, `glassStyle.ts`, `theme.ts`. The Flutter iOS example
  turns Swift Package Manager on (example pubspec.yaml:63) and has no Podfile; the old "stale Podfile comment" note is gone. The RN iOS
  example uses Swift Package Manager as well; its `ios/Podfile` declares no pods and exists only for the CLI.

## Flutter (flutter/cyl_tag_list, flutter/cyl_tag_list_ohos)
- Dart: `CylTagListView` (StatefulWidget) over `UiKitView` (iOS), `AndroidView` or `PlatformViewLink` (Android), or
  `CylTagListView.platformViewBuilder` (HarmonyOS sets it in `CylTagListOhos.registerWith`, which wraps the configuration as JSON
  and rewrites `asset:x` to `asset:flutter_assets/x`). Per-view channel `com.cyl.cyl_tag_list/view/<id>`.
  Native to Dart: `onContentHeight`, `onSelectionChanged`, `onLongPress`, `onDelete`, `onExpandedChanged`, `onTap`.
  Dart to native: `playAll`, `setSpeed`, `setLoops`, `applyConfiguration`, `contentHeight`, `state`, `setBottomOverlayInset`,
  `setAnimationContentMode`, `setVisibleRect` (Android only).
- iOS (CylTagListPlugin.swift): `CylTagListPlatformView` owns a `CylTagListContainerView` that reports each width change; it then
  sends `heightThatFitsWidth(width)` as `onContentHeight` (de-duplicated at 0.5). `asset:` becomes the bundle path of
  `registrar.lookupKey(forAsset:)`. Package.swift resolves the core from the repository root four folders up (a `[local core]` block that
  `scripts/flutter-release.sh` removes); product `cyl-collection-view-classify-menu`.
- Android (CylTagListPlugin.kt): `asset:` becomes `file:///android_asset/` + the Flutter asset path; the example's
  `build.gradle.kts` pulls Lottie 6.6.2, rive-android 10.3.0, SVGAPlayer-Android 2.6.1 (JitPack, group `com.github.yyued`), and the plugin
  adds JitPack for `com.github.ChenYilong(.*)` to every project of the app (`rootProject.allprojects`, build.gradle.kts:32-36).
- HarmonyOS (CylTagListOhosPlugin.ets): `CYLTagListState` + `CYLTagListView` in a `Scroll` filling the platform view; the content
  height is the inner `Column`'s area height minus `appliedBottomOverlayInset`. `setSpeed` / `setLoops` only store values that the
  host passes to the ArkTS list. `tool/patch_embedding_api21.py` stubs five methods of Flutter-OHOS's `OhosAutoFillHelper.ets`
  for SDKs below API 26 (mirror-only).
- Dependencies in the example (pubspec.yaml): `cyl_tab_bar_controller: 1.101.1` (hosted, not git), `sqflite ^2.4.6`, `path`,
  the OHOS plugin by path. Android: gradle 9.3.1, AGP 9.1.1, Kotlin 2.4.0, `android.newDsl=false`, `builtInKotlin=false`,
  `cylAnimatedItemProvided=true`, `cylAndroidVersion=1.101.1`. iOS: deployment target 15.0.
- Tests: `test/native_events_test.dart` (3 widget tests of the inbound events), `test/animation_content_mode_test.dart` (13 tests:
  content mode creation param and updates, Hybrid Composition rules, scroll following), integration tests `tag_list_test.dart` and
  `classify_menu_test.dart` (on a device; they open the Classify tab through `ExampleApp(initialTab: 1)` because synthesized taps do
  not reach the native tab bar).

## React Native (react-native/react-native-cyl-tag-list)
- JS: `CylTagListView` is a `forwardRef` component that `JSON.stringify`s the configuration and unwraps `nativeEvent`
  (`onSelectionChange` parses `itemsJSON`); handle `{ playAll }`. Codegen spec `CylTagListViewSpec` in package.json `codegenConfig`.
- iOS bridge: `CylTagListBridge` creates the list lazily on the first configuration JSON, then `applyConfiguration`s later ones; it
  skips an unchanged JSON string; the content-height event is resent when the Fabric event emitter arrives (`resendContentHeight`).
  No `prepareForRecycle` in the `.mm`.
- Android view: `CylTagListView` (a `FrameLayout`) forces its own measure and layout passes (up to 3) after every
  `requestLayout`/size change, since React Native lays out only its own views; events go through `UIManagerHelper` as `topTagTap` etc.
- Package contents: `files` lists `cpp` (no such folder) and `react-native.config.js` (none at the package root; the example has one).
- Example: `App.tsx` (CYLTabBar from `cyl-tab-bar-controller-react-native`, linked from `.deps/CYLTabBarController` that
  `scripts/fetch-cyltabbar.sh` checks out at commit ca4caa27...), `TagListPage.tsx`, `ClassifyPage.tsx` (op-sqlite), `ManyTagsPage.tsx` (launch
  extras `cylPerfTags` / `cylPerfAnimations` / `cylPerfMode` on Android), `launchOptions.ts` (iOS `Settings`: `-CYLTab`, `-CYLSelect`,
  `-CYLFilter`, `-CYLStill`), `i18n.ts` + generated `dataStrings.ts`. Metro resolves the tab bar from sources; Node 24.22.1 (.nvmrc), React 19.3.0,
  React Native 0.88.0, Yarn 4.18.1 (workspace `example`). The example's iOS traits package `ios/CYLTabBarTraits` asks CYLTabBarController-Swift
  `from: "1.101.2"` with traits Rive and SVGA and depends on the product `CYLAnimatedItem`.
- Tests: jest `src/__tests__/index.test.tsx` (11 tests: JSON, events, typed keys; the native component is mocked), example
  `__tests__/i18n.test.ts`, `placesQuery.test.ts`, iOS UI test `CylTagListExampleUITests.swift` (English locale forced), Android e2e `scripts/e2e-android.sh`.
- `harmony-example/` (RNOH 0.86.1 on React Native 0.86.3; separate from the 0.88 example): ArkTS shell `Index.ets` shows
  CYLTabBarController's HarmonyOS tab bar, each tab a React Native surface (apps `Tags`, `Classify`, `Post` registered in index.js);
  `CylTagListRNView.ets` implements the component over `CYLTagListView` of `harmony/classifymenu`, reading `descriptor.rawProps` (the generated
  props selector returned empty on RNOH 0.86.1). `scripts/setup.sh` fetches the tab bar at CYL_TAB_BAR_COMMIT b10d4702..., copies the library `src`
  as an npm package with a stub package.json (version 0.1.0), copies the example pages and the rawfiles, runs `codegen-harmony` and `bundle-harmony`, and
  patches RNOH's `WebSocketTurboModule.ts` for API 21 SDKs.
  It emits only `tagTap`, `selectionChange` and `contentHeightChange` (no long press, delete or expand), reads neither
  `animationContentMode` nor `bottomOverlayInset`, and builds selection titles from the configuration, not from the data source.

## Pins seen in these trees (for cyl-dependency; all unverified against the other platforms)
| Where | Value |
| --- | --- |
| flutter example pubspec.yaml:37 | `cyl_tab_bar_controller: 1.101.1` |
| flutter example android/gradle.properties:11, RN example android/gradle.properties:56 | `cylAndroidVersion=1.101.1` |
| flutter example ios/CYLTabBarTraits/Package.swift:15 (resolved 1.101.1) | CYLTabBarController-Swift `from: "1.101.0"` |
| RN example ios/CYLTabBarTraits/Package.swift:19 (resolved 1.101.2) | CYLTabBarController-Swift `from: "1.101.2"` |
| RN scripts/fetch-cyltabbar.sh:5 | tag 1.101.1, commit ca4caa27e03347702916fb1f684b21394d123c52; comment says "keep equal to" the Package.swift above |
| RN harmony-example/scripts/setup.sh | CYL_TAB_BAR_COMMIT b10d47028f4a5e19f3ba60a362534cfe3fa86a4b |
| RN ios/Package.swift:45 | core mirror `CollectionViewClassifyMenu-Swift` `from: "1.0.6"` |
| versions | Flutter pubspec 1.0.6, podspec 1.0.6; RN package.json 0.1.0; both Android dependencies 0.1.0 |

## Leads (unverified)
See notes-findings-1.md for the numbered list; the ones from this area, with file:line evidence, are in the final report of the run
and in the next section.
1. Flutter example `ios/RunnerTests/RunnerTests.swift:11-24` is still the stock template: `@testable import cyl_collection_view_classify_menu`,
   `CylTagListPlugin().handle(...)` and a `getPlatformVersion` call. The public class has no `handle` (private `handle` is on
   `CylTagListPlatformView`, CylTagListPlugin.swift:85); by reading it cannot compile. It is a target of the project (project.pbxproj RunnerTests).
2. RN `scripts/e2e-android.sh:76-88` taps `川菜` and `广州` and expects English UI labels; the data titles are localized in the app, so on
   an English device the titles read "Sichuan extended text..." and "Guangzhou". The script sets no locale (the iOS UI test does).
3. CYLTabBarController pins differ across the two trees (table above): Flutter 1.101.1, RN example traits 1.101.2, RN fetch script
   1.101.1 whose comment demands equality with the 1.101.2 Package.swift.
4. RN `README.md:21` still shows the template usage `<CylTagListView color="#32a852" />` (no `configuration`, `color` is no prop; the
   type requires `configuration`). README.md:139 keeps a TODO for the minimum native version. The first section says
   `import ... from "cyl-collection-view-classify-menu-react-native"`, correct for the new name.
5. RN `src/CylTagListConfiguration.ts:137` says header title lines default "unlimited on Android and HarmonyOS (iOS: single until its core
   follows)"; README.md:106 and the Flutter README say unlimited on every platform.
6. RN `.github/workflows/ci.yml:162` runs `bundle exec pod install` for the iOS job, though the example has no pods (Podfile declares none) and the
   workflow is nested (GitHub runs only root workflows). No `yarn.lock` is tracked, but the setup action caches by `hashFiles('yarn.lock')` and runs
   `yarn install --immutable` (.github/actions/setup/action.yml:19,26).
7. RN `package.json:15,48-57`: repository, bugs and homepage URLs still name `react-native-cyl-tag-list`; `files` lists `cpp` and
   `react-native.config.js`, neither exists in the package root. `version` 0.1.0 differs from Flutter 1.0.6 and the core mirror pin 1.0.6.
8. Flutter `_CylTagListViewState` has no handling for a changed `controller` (lib/...dart:219-235): the old controller stays attached to the
   channel until dispose and the new one is never attached; `_onCreated` attaches `widget.controller` only once.
9. Flutter HarmonyOS and RN HarmonyOS never emit long press, delete and expand events (CylTagListOhosPlugin.ets has only sendTap, sendSelection,
   sendContentHeight; CylTagListRNView.ets emits tagTap, selectionChange, contentHeightChange), though the Dart and TypeScript
   APIs and the READMEs list them for "iOS, Android and HarmonyOS".
10. RN iOS `.mm` has no `prepareForRecycle`; a recycled Fabric view keeps its list and configuration string (the bridge skips an equal JSON) and its
    `onTap` blocks stay bound to the old emitter by `weakSelf` (still the same view). Effect unverified.
11. Flutter `lib/...dart:344-386` casts event payloads (`item['section'] as int`) without a type check; a payload from a native side that sends a
    double or a missing key throws inside the method-call handler. Android sends `Int`, iOS `Int`, ArkTS `number` (a JS number encodes as int or double
    by value, so a whole-number double is the risk).
12. Flutter podspec comment (ios/...podspec:29) names the resource bundle `cyl_tag_list_privacy`, the old package name (comment only).
