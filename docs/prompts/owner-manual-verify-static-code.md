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

Not written (reason):

- HarmonyOS: the other root pages' selections are still lost on the switch; only the style page keeps it.
- 8 pt dot badge fixture: the 2026-11-27 record forwards it to the CYLTableViewPlaceHolder session, the handover
  lists it for the Mac; owner to decide.
- Android bottom inset, 49 dp bar height, `flutter_cyltabbar` on SwiftPM and HarmonyOS: CYLTabBarController's
  (handover section 9).
