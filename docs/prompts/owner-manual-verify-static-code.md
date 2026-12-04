# Manual verification of the static platform code (PR #54, 2026-12-05)

Everything below is written but **UNVERIFIED** unless a result is given. Run from the repository root on branch
`feat/static-platform-code`. Report the command output and one screenshot per platform.

| # | Change | Where it runs | Commands | Pass when |
|:--|:---|:---|:---|:---|
| 1 | Flutter HarmonyOS plugin answers `applyConfiguration` (finding 13) | Host with Flutter-OHOS and a HarmonyOS emulator | `cd flutter/cyl_tag_list/example && flutter test integration_test/tag_list_test.dart -d <ohos device>` | The test passes; the last step shows the 2 applied tags (no `MissingPluginException`) |
| 2 | Same test step on iOS and Android | macOS / Android emulator | the same command with `-d <udid or serial>` | Passes |
| 3 | React Native `bottomOverlayInset` prop (iOS, Android native code) | macOS and an Android emulator | `cd react-native/react-native-cyl-tag-list && bash scripts/fetch-cyltabbar.sh && yarn && yarn typecheck && yarn test`, then build the example on both | Builds (codegen accepts the prop); a scrolling list given the prop scrolls its last row above the bar |
| 4 | React Native `StatusBar` follows the appearance | Android emulator and iOS simulator | build the example, switch light / dark | Dark text on the light backdrop, light text on the dark one |

Not written (reason):

- Example pages still use the fixed bottom padding of 120: the tab bar shell gives JavaScript no bar height yet.
- HarmonyOS example loses the selection when the glass look switches: every page's list would have to restyle in
  place; not done without a device to check it.
- 8 pt dot badge fixture: the 2026-11-27 record forwards it to the CYLTableViewPlaceHolder session, the handover
  lists it for the Mac; owner to decide.
- Android bottom inset, 49 dp bar height, `flutter_cyltabbar` on SwiftPM and HarmonyOS: CYLTabBarController's
  (handover section 9).
