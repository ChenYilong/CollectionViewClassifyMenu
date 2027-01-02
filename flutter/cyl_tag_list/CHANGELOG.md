## 1.130.0

* iOS and Android: `appendSections` adds sections to the end of a configured `CYLTagListView`, for loading more while the user
  scrolls. On HarmonyOS pass a configuration with more `sections`. Flutter, React Native and the mini program have no new API.
* iOS: a tag can show its subtitle as a second line (`CYLMenuStyle.showsSubtitle`) and a trailing accessory. Other platforms do not
  have this yet.
* iOS, Android, HarmonyOS and the mini program: empty tags are not displayed (a deletable blank tag still shows while editing), and an
  animated tag icon keeps its frame when its tag is scrolled away and reused.
* iOS, Android and HarmonyOS: large tag lists measure less text.
* The version jumps from 1.0.5 because a release is never below CYLTabBarController's version. 1.0.6 and 1.120.0 were never released:
  the changes written for them are below and ship in this version.
* The pub.dev package is renamed from `cyl_tag_list` to `cyl_collection_view_classify_menu` (the snake_case of the repository's CocoaPods
  name, with the `cyl_` prefix; owner's naming rule of 2026-12-08). pub.dev cannot rename a package, so 1.130.0 is the first version of
  the new package and `cyl_tag_list` is discontinued. Only the package name changes, not the code. Migration: in `pubspec.yaml`
  replace `cyl_tag_list: ^1.0.5` with `cyl_collection_view_classify_menu: ^1.130.0`, and `import 'package:cyl_tag_list/cyl_tag_list.dart';` with
  `import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';` (the library file is named after the
  package, as pub.dev expects). The classes, channels and the platform view are unchanged.
  iOS: the podspec and the Swift package (folder, package, target, product `cyl-collection-view-classify-menu`) carry the new name,
  because Flutter's generated plugin registrant imports the module by the package name.
* Android: the Maven Central artifact is renamed from `io.github.chenyilong:classifymenu` to
  `io.github.chenyilong:cyl-collection-view-classify-menu` (the kebab-case of the CocoaPods name, `cyl-` prefixed; same naming rule). Central cannot
  rename, so 1.130.0 is the first version under the new artifactId; `classifymenu` stays at 1.0.5. Apps that depend on the Kotlin
  library directly replace the coordinate; the group, the Kotlin package and the API are unchanged.
* Other registries, same rule (package names only, no code): npm `react-native-cyl-tag-list` becomes
  `cyl-collection-view-classify-menu-react-native` and `cyl-tag-list-miniprogram` becomes `cyl-collection-view-classify-menu-miniprogram`
  (both deprecated at 1.0.5; migration: replace the dependency, the `import`/`require` specifiers and the mini program's
  `usingComponents` paths); the HarmonyOS HAR `@cyl/classifymenu` (never published) is `cyl-collection-view-classify-menu` on ohpm,
  and the unpublished HarmonyOS part of this plugin is `cyl_collection_view_classify_menu_ohos` (was `cyl_tag_list_ohos`).

## 1.0.5

* Android: an app that installs the plugin from pub.dev builds. The core's dependency chain (`classifymenu` →
  CYLTabBarController 1.101.0 → `com.github.ChenYilong.CYLDeallocBlockExecutor:cyl-dealloc-block-executor-core` 1.4.0) ends on
  JitPack. The plugin now adds `https://jitpack.io` to every project of the app's build (`rootProject.allprojects`: the app
  module resolves it, and `allprojects` in a plugin's build file reaches only the plugin), limited to `com.github.ChenYilong` and
  its subgroups (JitPack's group for a module of a multi-module repository is `com.github.ChenYilong.<repository>`).

## 1.0.4

* Android: the core `io.github.chenyilong:classifymenu` 1.0.4 depends on CYLTabBarController's
  `cyltabbarcontroller-animateditem` 1.101.0, the first tab bar version on Maven Central, so the plugin's Android part resolves
  from Maven Central.

## 1.0.3

* HarmonyOS: `bottomOverlayInset` works (`cyl_tag_list_ohos` passes it at creation and on change; the reported content
  height leaves it out, as on iOS and Android).
* Documents: badges (`badgeValue`, `badgeAttributes`) are listed for HarmonyOS too; the minimum native version is 1.0.2;
  the Android section names the Maven Central dependency of the published plugin. The README lists no open items.

## 1.0.2

* The plugin takes the library's version: one tag releases the iOS library, its SwiftPM mirror and this plugin.
* Swift Package Manager: the published package depends on `CollectionViewClassifyMenu-Swift` at the same version
  (`scripts/flutter-release.sh`); inside the repository it keeps the local path to the core.
* iOS and Android: `bottomOverlayInset`, for a list that runs under a tab bar the native view does not know
  (`Scaffold.extendBody`): the list stays full screen and its last row scrolls above the bar.
* Android and iOS: section header titles wrap by default (`style.headerMaxLines` `'unlimited'`); set `1` for the one-line header.
* Document the header keys `style.headerMaxLines`, `style.headerHeight`, `style.sectionBoardInset`, the fold control
  `rotatesImageWhenExpanded`, the glass border rule and the dark-glass adaptation (Map based, no API change).

## 0.0.1

* Initial plugin: the native CYLTagListView as a platform view on iOS and Android.
