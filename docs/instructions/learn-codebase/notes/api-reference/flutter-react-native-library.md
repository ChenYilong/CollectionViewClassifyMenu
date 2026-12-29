# flutter-react-native: library

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (nothing was built or run). Written by hand from a full read of the
files below (not script-generated); comments are paraphrased or copied from the code, so a stale source comment is stale here too. A
declaration can be missing. Line numbers are those of the commit read.

## flutter/cyl_tag_list/lib/cyl_collection_view_classify_menu.dart

Flutter wrapper of the native `CYLTagListView` (iOS Swift, Android Kotlin, HarmonyOS ArkTS through the ohos package): the same configuration
map, the same animated icons. View type `com.cyl.cyl_tag_list/view` (L13); per-view channel `<viewType>/<id>`.

- `bool usesHybridComposition(Object? configuration)` (L19, `@visibleForTesting`): true when any string in the map or list ends in `.riv` or
  `.pag` (case-insensitive; a `?query` or `#fragment` after the name is ignored).
- `class CylTagListController` (L32): `isAttached`; `playAll()`, `setSpeed(double)`, `setLoops(bool)`, `applyConfiguration(Map)` (missing keys
  keep their values), `contentHeight()` (0 before layout), `state()` (`speed`, `loops`, `tagCount`, plus `bottomOverlayInset` from iOS and Android; speed forced to double).
- `class CylTagTap` (L73): `section`, `item`, `title`. `class CylTagPosition` (L82): `section`, `item`. `class CylSectionExpansion` (L90): `section`, `expanded`.
- `enum CylTagAnimationContentMode` (L99): `aspectFit` (default; iOS `.scaleAspectFit`, Android `FIT_CENTER`), `aspectFill` (`CENTER_CROP`), `scaleToFill`
  (`FIT_XY`); `.name` is the configuration value.
- `class CylTagListView extends StatefulWidget` (L127): parameters `configuration` (required), `controller`, `onTap`, `onLongPress`, `onTagDeleted`,
  `onExpandedChanged`, `onContentHeightChanged`, `onSelectionChanged`, `sizesToContent` (false), `bottomOverlayInset` (0), `animationContentMode`,
  `androidHybridComposition`. Method `tagItemAnimationViewContentMode()` (L162, overridable; default returns `animationContentMode`).
  Static `platformViewBuilder` (L200): set by the HarmonyOS package at start-up. Order of the content mode: `style.animationContentMode` in the
  configuration, else this method, else the native tab bar default, else aspect fit. `backdrop` (Android only): `{colors, stops, spansWindow, waves}`.
- `class _CylTagListViewState` (L207): `didUpdateWidget` (L220) forwards `bottomOverlayInset`, the content mode and the `sizesToContent` change; it does not forward a
  new `configuration` or a new `controller`. `_hybridComposition` latches to true once (L209-223). `_followScrolling` / `_sendVisibleRect` (L271-317) send `setVisibleRect`
  `[top, bottom]` (dp) for `sizesToContent` on Android. `_onCall` (L343) handles `onContentHeight`, `onSelectionChanged`, `onLongPress`, `onDelete`,
  `onExpandedChanged`, `onTap`. `_platformView` (L400): `UiKitView` (iOS), `AndroidView` (texture layer) or `PlatformViewLink` + `initExpensiveAndroidView`
  (Hybrid Composition), else `platformViewBuilder`, else a `Text` that names the supported platforms. `sizesToContent` wraps the view in a `SizedBox(height: _contentHeight ?? 1)`.

## flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu/Sources/cyl_collection_view_classify_menu/CylTagListPlugin.swift

- `public final class CylTagListPlugin: NSObject, FlutterPlugin` (L6): registers the factory under `com.cyl.cyl_tag_list/view`.
- `final class CylTagListViewFactory` (L15): standard message codec; creates `CylTagListPlatformView`.
- `final class CylTagListPlatformView: NSObject, FlutterPlatformView, CYLMenuDelegate` (L34): reads `configuration`, `animationContentMode`, `bottomOverlayInset`
  from the creation params; methods `playAll`, `setSpeed`, `setLoops`, `state`, `contentHeight`, `setBottomOverlayInset`, `setAnimationContentMode`,
  `setVisibleRect` (ignored), `applyConfiguration` (handle, L85); delegate callbacks send `onSelectionChanged`, `onTap`, `onLongPress`, `onDelete`,
  `onExpandedChanged`, and `onContentHeight` (de-duplicated at 0.5, on a width change or `didChangeContentHeight`). `resolvingAssets` maps `asset:<key>` to `Bundle.main.path(forResource: lookupKey)`.
- `final class CylHostedTagListView: CYLTagListView` (L188): `hostContentMode` (reloads the menu data on change), overrides `tagItemAnimationViewContentMode()`; static
  `contentMode(named:)` (case-insensitive).
- `final class CylTagListContainerView: UIView` (L213): reports width changes after layout.
- `.../PrivacyInfo.xcprivacy`: no tracking, no collected data, no accessed API types. `Package.swift` (swift-tools 5.9): product `cyl-collection-view-classify-menu`,
  target `cyl_collection_view_classify_menu`, depends on `FlutterFramework` (`../FlutterFramework`) and the core package from `repositoryRoot` (four folders up, symlink-resolved).
- `flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu.podspec`: version 1.0.6, iOS 15.0, Swift 5.9, depends on `Flutter` and `CollectionViewClassifyMenu` (no version).

## flutter/cyl_tag_list/android/src/main/kotlin/com/cyl/cyl_tag_list/CylTagListPlugin.kt

- `class CylTagListPlugin : FlutterPlugin` (L33): registers the factory for `VIEW_TYPE`.
- `internal class CylTagListViewFactory` (L45): `PlatformViewFactory(StandardMessageCodec.INSTANCE)`.
- `internal class CylHostedTagListView(context): CYLTagListView` (L59): `hostContentMode` setter reloads menu data; overrides `tagItemAnimationViewContentMode()`.
- `internal class CylTagListPlatformView` (L71): a `FrameLayout` container holding an optional `CylBackdropView` under the list; same method set as iOS plus `setVisibleRect`
  (to `hostVisibleRect`); `showBackdrop` (L135) parses `backdrop` (`colors` at least two, `stops` one per color, `spansWindow`, `waves {color, opacities[2], still}`); `resolve` maps `asset:` to
  `file:///android_asset/` + `FlutterAssets.getAssetFilePathByName`. Events: `onSelectionChanged`, `onTap`, `onLongPress`, `onDelete`, `onExpandedChanged`, `onContentHeight`.
- `private class CylWaveStyle` (L238), `private class CylWave` (L244; two waves: crest 170/120 dp, swing 22/30 dp, 8 s / 12 s, directions +1/-1), `private class CylBackdropView` (L257; draws the
  gradient and the waves, still when `still` or the system animators are off).
- `android/build.gradle.kts`: library namespace `com.cyl.cyl_tag_list`, compileSdk 36, minSdk 24, Java 17, Kotlin 2.4.0, AGP 9.1.1; dependency
  `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0` (L89); JitPack for `com.github.ChenYilong(.*)` on every project of the app (L32-36).

## flutter/cyl_tag_list_ohos/lib/cyl_collection_view_classify_menu_ohos.dart

- `class CylTagListOhos` (L12): `registerWith()` (L14) sets `CylTagListView.platformViewBuilder` to an `OhosView` whose creation params are `configurationJSON` (JSON text of the configuration
  with `asset:x` rewritten to `asset:flutter_assets/x`), `bottomOverlayInset`, `animationContentMode`. `_rawfilePaths` (L30).
- pubspec: `implements: cyl_collection_view_classify_menu`, `ohos` platform, `pluginClass: CylTagListOhosPlugin`, `dartPluginClass: CylTagListOhos`, `publish_to: none`, version 0.1.0.

## flutter/cyl_tag_list_ohos/ohos/src/main/ets/components/plugin/CylTagListOhosPlugin.ets

- `export default class CylTagListOhosPlugin implements FlutterPlugin` (L25); `class CylTagListViewFactory extends PlatformViewFactory` (L39; creates the view, passes the
  bottom inset and the content mode to its `CYLTagListState`); `cylContentMode`, `cylPlainValue`, `cylPlainConfiguration` (null values dropped, so they keep their values).
- `@Observed export class CylTagListPlatformView extends PlatformView implements MethodCallHandler` (L100): methods `contentHeight`, `state`, `applyConfiguration`, `playAll`, `setSpeed`,
  `setLoops`, `setBottomOverlayInset`, `setAnimationContentMode`; senders `sendTap`, `sendSelection`, `sendContentHeight`. No sender for long press, delete or expand.
- `@Component struct CylTagListHost` (L210): `Scroll` > `Column` > `CYLTagListView`; the column's area height is the content height.
- `ohos/oh-package.json5`: depends on `cyl-collection-view-classify-menu` as `file:../../../harmony/classifymenu`; `ohos/index.ets` exports the plugin.
- `tool/patch_embedding_api21.py`: replaces the bodies of five `OhosAutoFillHelper` methods with stubs (mirror-only; SDKs below API 26) and prints any remaining `autoFillManager.` lines.

## react-native/react-native-cyl-tag-list/src

- `index.tsx`: exports `CylTagListView`, the types `CylTagListHandle`, `CylTagListProps`, the value objects of `CylTagListConfiguration.ts`, and the event types.
- `CylTagListView.native.tsx`: `type CylTagListProps = ViewProps & {configuration, animationSpeed, animationLoops, bottomOverlayInset, animationContentMode, onTagTap,
  onTagLongPress, onSelectionChange, onTagDelete, onExpandedChange, onContentHeightChange}` (L12); `type CylTagListHandle = {playAll}` (L46); `CylTagListView` forwardRef component (L48).
- `CylTagListView.tsx`: web stub, an empty `View` with the given style.
- `CylTagListViewNativeComponent.ts`: codegen spec: `TagEvent`, `PositionEvent`, `ExpansionEvent`, `SelectionEvent {itemsJSON}`, `ContentHeightEvent`, `NativeProps` (L34; `animationSpeed`
  default 0, `animationLoops` false, `bottomOverlayInset` 0, `animationContentMode` string), `Commands.playAll`; component name `CylTagListView`.
- `CylTagListConfiguration.ts`: value objects `CylTagLongPressActionName`, `CylTagTitleMaxLinesUnlimited`, `CylSectionStyle` (`plain`, `insetGrouped` default),
  `CylFoldControlContent` (`iconAndTitle`, `title`, `icon`, `titleAndIconAlways`), `CylSectionBackgroundStyle`, `CylHeaderSeparatorStyle`, `CylTagBackgroundStyle`,
  `CylTagAnimationContentMode`; types `CylFoldControl`, `CylFoldControlPosition`, `CylInsets`, `CylSectionStyleKeys`, `CylTagLayoutKeys`, `CylTagStateStyle`, `CylTagItemStyle`, `CylTagListItem`,
  `CylTagListSection`, `CylTagListConfiguration` (all with an index signature, so unknown keys pass through).

## react-native/react-native-cyl-tag-list/ios

- `BridgeAPI/include/CylTagListBridging.h`: protocol `CylTagListBridging` (blocks `onTap`, `onLongPress`, `onDelete`, `onExpanded`, `onSelection`, `onContentHeight`; methods
  `setConfigurationJSON:`, `setAnimationSpeed:`, `setAnimationLoops:`, `setBottomOverlayInset:`, `setAnimationContentMode:`, `resendContentHeight`, `playAll`). `BridgeAPI/CylTagListBridging.m` is an empty-bodied file so SwiftPM builds the target.
- `Bridge/CylTagListBridge.swift`: `@objc(CylTagListBridge) public final class CylTagListBridge: UIView, CylTagListBridging` (L8); `final class CylHostedTagListView: CYLTagListView` (L132; same override as Flutter);
  `private final class MenuDelegate: CYLMenuDelegate` (L156). `asset:<name>` becomes `Bundle.main.path(forResource:)`; speed 0 means nil; inset clamped at 0.
- `Component/CylTagListView.{h,mm}`: `@interface CylTagListView : RCTViewComponentView`; creates the bridge by name, maps blocks to Fabric emitters, applies props in `updateProps`
  (content mode, configuration, speed, loops, inset), `handleCommand` -> `playAll`, `updateEventEmitter` -> `resendContentHeight`.
- `Package.swift` (swift-tools 6.0, iOS 15.1, C++20): targets `CylTagListBridgeAPI`, `CylTagListBridge` (Swift 5 mode), `CylTagList`; core is the repository root when `CollectionViewClassifyMenu.podspec`
  exists three folders up, else the `CollectionViewClassifyMenu-Swift` mirror `from: "1.0.6"` (env `CYL_CLASSIFY_MENU_SWIFT_URL` overrides the URL). `Package.resolved` pins CYLTabBarController-Swift 1.101.1 and CYLDeallocBlockExecutor-Swift 1.4.0.
- `CylTagList.podspec` (root): version from package.json, `min_ios_version_supported`, Swift 5.9, dependency `CollectionViewClassifyMenu`.

## react-native/react-native-cyl-tag-list/android/src/main/java/com/cyltaglist

- `CylTagListView.kt`: `internal class CylHostedTagListView` (L27) and `class CylTagListView(context): FrameLayout, CYLMenuDelegate` (L38): `setConfiguration(json)` (L48; first call creates the list, later ones
  `applyConfiguration`), `setAnimationContentMode`, `setAnimationSpeed`, `setAnimationLoops`, `setBottomOverlayInset`, `playAll`; forced measure/layout (`measureAndLayout`, up to 3 passes); events
  `topTagTap`, `topTagLongPress`, `topTagDelete`, `topExpandedChange`, `topSelectionChange` (itemsJSON), `topContentHeightChange`. Companion `toKotlin`, `resolve` (`asset:` to `file:///android_asset/`).
- `CylTagListViewManager.kt`: `@ReactModule(name = "CylTagListView")` `SimpleViewManager`, codegen delegate, exported direct events mapped to `onTagTap`, `onTagLongPress`, `onTagDelete`, `onExpandedChange`, `onSelectionChange`, `onContentHeightChange`.
- `CylTagListViewPackage.kt`: `BaseReactPackage` returning the manager.
- `android/build.gradle`: namespace `com.cyltaglist`, minSdk 24, compileSdk 36 (overridable through root `ext`), dependency `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0`.

## react-native/react-native-cyl-tag-list/harmony-example/harmony/entry/src/main/ets

- `CylTagListRNView.ets`: `@Component export struct CylTagListRNView` (L19): ArkTS component for the codegen'd `CylTagListView`; reads `descriptor.rawProps` (`configuration`, `animationSpeed`, `animationLoops`),
  emits `tagTap`, `selectionChange`, `contentHeightChange`, handles the `playAll` command.
- `CYLRNAnimationEngines.ets`: `cylRegisterRNAnimationEngines()` registers Lottie, Rive, GIF and SVGA engines of the vendored `harmony/` modules (called from `EntryAbility.onCreate`).
- `PackageProvider.ets`, `workers/RNOHWorker.ets`, `entryability/EntryAbility.ets`, `cpp/PackageProvider.cpp`, `cpp/CMakeLists.txt`: the RNOH app template (Huawei copyright headers); `PlacesDatabase.ets`: `installPlacesDatabase`
  copies the rawfile database to `databaseDir` once; `pages/Index.ets`: the shell with the HarmonyOS tab bar and one RN surface per tab (`Tags`, `Classify`, `Post`).
