# Manual verification of the static platform code (PR #54, 2026-12-05)

Everything below is written but **UNVERIFIED** unless a result is given. Run from the repository root on branch
`feat/static-platform-code`. Report the command output and one screenshot per platform.

| # | Change | Where it runs | Commands | Pass when |
|:--|:---|:---|:---|:---|
| 1 | Flutter HarmonyOS plugin answers `applyConfiguration` (finding 13) | Host with Flutter-OHOS and a HarmonyOS emulator | `cd flutter/cyl_tag_list/example && flutter test integration_test/tag_list_test.dart -d <ohos device>` | The test passes; the last step shows the 2 applied tags (no `MissingPluginException`) |
| 2 | Same test step on iOS and Android | macOS / Android emulator | the same command with `-d <udid or serial>` | Passes |
| 3 | React Native `bottomOverlayInset` prop (iOS, Android native code) | macOS and an Android emulator | `cd react-native/react-native-cyl-tag-list && bash scripts/fetch-cyltabbar.sh && yarn && yarn typecheck && yarn test`, then build the example on both | Builds (codegen accepts the prop); a scrolling list given the prop scrolls its last row above the bar |
| 4 | React Native `StatusBar` follows the appearance | Android emulator and iOS simulator | build the example, switch light / dark | Dark text on the light backdrop, light text on the dark one |
| 5 | React Native example pages end above the tab bar by its measured height (no fixed 120) | iOS and Android | open the tag page and the places list, scroll to the end, in Liquid Glass and flat | The last row is fully above the bar |
| 6 | HarmonyOS style page keeps the preview's selection across the glass switch | HarmonyOS emulator | open 样式, select two tags, flip the switch twice | The same two tags stay selected |
| 7 | UNVERIFIED (branch `static/platform-1006`, `7ff03db2`). Flutter HarmonyOS `bottomOverlayInset`: `flutter/cyl_tag_list_ohos/ohos/src/main/ets/components/plugin/CylTagListOhosPlugin.ets`, `flutter/cyl_tag_list_ohos/lib/cyl_tag_list_ohos.dart`, `flutter/cyl_tag_list/lib/cyl_tag_list.dart` | Flutter-OHOS and a HarmonyOS emulator (the `dart` change: also iOS, Android) | `cd flutter/cyl_tag_list/example && flutter test integration_test/tag_list_test.dart -d <ohos device>`; then run the example, open the tag list and scroll to the end | The test passes, its `bottomOverlayInset` expectation included; the last row scrolls fully above the tab bar, and the list still reaches the screen's bottom edge |
| 8 | UNVERIFIED (`1db337e7`, documentation only; no code written). OpenHarmony badges: `flutter/cyl_tag_list/README.md`; the path is the ArkTS `CYLTagListState` configuration source | the same | in the same example, look at the Tags section | Home shows a dot, Search `8`, Messages a blue `NEW` |
| 9 | UNVERIFIED (`8830a5c8`). HarmonyOS animation tab keeps its selection across the glass switch: `harmony/entry/src/main/ets/demos/menu/CYLTagAnimationPage.ets` | HarmonyOS emulator | open the 动效 tab, tap the second tag of the first two sections, then flip the 液态玻璃 (Liquid Glass) switch at the right end of that page's navigation bar (id `glassSwitch`) off and on again | The same tags stay selected, no crash; before any tap the first tag of each section is selected |

Not written (reason):

- HarmonyOS: the other root pages' selections are still lost on the switch; only the style page keeps it.
- 8 pt dot badge fixture: the 2026-11-27 record forwards it to the CYLTableViewPlaceHolder session, the handover
  lists it for the Mac; owner to decide.
- Android bottom inset, 49 dp bar height, `flutter_cyltabbar` on SwiftPM and HarmonyOS: CYLTabBarController's
  (handover section 9).

Update 2026-12-06 (branch `static/platform-1006`; run rows 7–9 there, UNVERIFIED):

- The "other root pages" point above: of the other four root tabs only 动效 holds a selection (row 9). 宝贝详情 uses
  `selectionMode` none; the search home and 查询筛选 have no tag list. Speed and loop of 动效 still reset on the switch.
- React Native Android Lottie: no code written, nothing found missing by reading
  (`react-native/react-native-cyl-tag-list/example/android/app/build.gradle` has `com.airbnb.android:lottie:6.6.2`, the
  four `.json` files are in `app/src/main/assets`). Playback is UNVERIFIED: run
  `cd react-native/react-native-cyl-tag-list && bash scripts/fetch-cyltabbar.sh && yarn && cd example && yarn android`
  (library published to the local Maven folder first, see the README), tap Play all: the four Lottie tags move.

## Scripted run of rows 7 and 9 (2026-12-06, macOS, branch `static/platform-1006`)

- Row 9: PASS on the HarmonyOS arm64 emulator. `harmony/scripts/check-animation-selection.py`: with the fix the second
  tags stay selected across glass off and on; the build without the fix (`6d62bb90`) goes back to the first tags.
  UI tests: 17 / 17 with the fix.
- Row 7: NOT RUN on HarmonyOS (no Flutter-OHOS SDK on this Mac). Only the shared Dart change was run: iOS
  `integration_test/tag_list_test.dart` passes on a simulator.
- A system tutorial dialog or a frozen system UI on the emulator makes the UI tests fail; reboot it and run again.
