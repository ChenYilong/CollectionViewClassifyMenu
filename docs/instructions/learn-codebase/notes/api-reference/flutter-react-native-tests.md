# flutter-react-native: tests

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (nothing was built or run). Written by hand from a full read (not
script-generated). Counts are from reading the files.

## Flutter

- `flutter/cyl_tag_list/test/native_events_test.dart` (3 widget tests, Android platform override, mocked platform-view channel): a native `onLongPress` reaches `onLongPress` with section, item, title;
  `onDelete` reaches `onTagDeleted`; two `onExpandedChanged` calls reach `onExpandedChanged` in order.
- `flutter/cyl_tag_list/test/animation_content_mode_test.dart` (13 tests): the creation params carry `animationContentMode` (null when unset; `scaleToFill`; a subclass override `aspectFill`); a mode changed before the native
  view exists is sent once on creation; `usesHybridComposition` rules (Rive, PAG, case, query, fragment; a `.json?file=a.riv` does not count); texture layer vs `PlatformViewLink`; one-way move to Hybrid Composition (the view is
  made twice, never again); `sizesToContent` starts with Hybrid Composition; `androidHybridComposition` false/true overrides; the HarmonyOS builder receives `setAnimationContentMode`; `sizesToContent` follows the vertical scroll
  view above a horizontal `PageView` (`setVisibleRect` `[0,300]` then `[500,800]`, null when turned off); enum names are the configuration values.
- `flutter/cyl_tag_list/example/integration_test/tag_list_test.dart` (1 test, device): the list is shown, the controller attaches, the list reaches the bottom edge with `bottomOverlayInset` equal to the covered area, `state()` reports 21 tags,
  slider moves the speed (steps of 0.25), loop switch, Play all, the glass switch restyles in place (still 21 tags), `applyConfiguration` replaces the tags (2).
- `flutter/cyl_tag_list/example/integration_test/classify_menu_test.dart` (1 test, device): database checks (4 categories, 83 places, filters AND-ed, saved selections), the app opens on the Classify tab, reset gives the all-places summary,
  the places list reaches the bottom edge, three native lists exist while the filter sheet is open, OK keeps the conditions.
- `flutter/cyl_tag_list/example/ios/RunnerTests/RunnerTests.swift` (1 test, stock template): `@testable import cyl_collection_view_classify_menu`, then `CylTagListPlugin().handle(FlutterMethodCall("getPlatformVersion"))`
  expecting "iOS <version>". The plugin class has no `handle` and no such method; by reading it cannot compile. A project target.

## React Native

- `react-native/react-native-cyl-tag-list/src/__tests__/index.test.tsx` (11 tests, jest + Testing Library, native component mocked): configuration sent as JSON with `animationSpeed` and `animationLoops`; `animationContentMode` prop
  (unset by default; style value stays in the JSON); delete and expand events unwrapped; tap, long press, selection (`itemsJSON` parsed) and height events unwrapped; long press action, subtitles, fold and title lines as given; typed
  section style keys; value objects names; no style key when none given; `foldControl` with `titleAndIconAlways`; header, fold icon and border keys; `playAll` runs the command on the native node.
- `react-native/react-native-cyl-tag-list/example/src/__tests__/i18n.test.ts` (4 tests): language from a locale; shared data titles in en, zh-Hant, zh-Hans; demo tag names; the Tags page uses `t()` for every `item(...)` / `animated(...)` title
  (reads `TagListPage.tsx` as text).
- `react-native/react-native-cyl-tag-list/example/src/__tests__/placesQuery.test.ts` (3 tests): the SQL equals the iOS example's statement (no conditions; tag + regions + dishes with bound values; empty conditions left out).
- `react-native/react-native-cyl-tag-list/example/ios/CylTagListExampleUITests/CylTagListExampleUITests.swift` (1 test, `-AppleLanguages (en)`, `-CYLStill 1`): the last tag scrolls above the tab bar's plus button; 2x step; a tag tap reaches JavaScript;
  Classify: reset, expand Eat, Sichuan, filter Guangzhou, OK, relaunch restores the conditions, reset.
- `react-native/react-native-cyl-tag-list/scripts/e2e-android.sh`: see the scripts file (not a unit test; needs an emulator).
- `react-native/react-native-cyl-tag-list/harmony-example/harmony/entry/src/ohosTest/ets/test/List.test.ets`: an empty `testsuite()` (template).
