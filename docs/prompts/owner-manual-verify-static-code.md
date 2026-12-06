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
| 7 | HarmonyOS 动效 page keeps the speed, the loop switch and the selected tags across the glass switch (`CYLTagAnimationPage.ets`, AppStorage) | HarmonyOS emulator | `harmony/scripts/build.sh` (emulator target), open 动效, set the speed to 2×, turn loop on, select a tag, flip 液态玻璃 twice | Speed 2×, loop on and the same tag selected after each flip |
| 8 | HarmonyOS backdrop waves stand still when the system removes animations (`CYLExampleLook.ets`: `settings.display.ANIMATOR_DURATION_SCALE`, deprecated since API 21, read in try / catch) | HarmonyOS emulator or device | build as in 7; turn the system's animation off (animator duration scale 0, e.g. `hdc shell settings put global animator_duration_scale 0` if the image allows it), relaunch; then `harmony/scripts/unit-test.sh` | Waves still with the scale at 0 and moving at 1 (or when the setting cannot be read: the unchanged behavior); no crash; unit test `readsTheAnimatorScaleAsReduceMotion` passes |
| 9 | Mini program backdrop: `@media (prefers-reduced-motion: reduce)` stops the waves (already in `cyl-backdrop.wxss`, never confirmed; no WeChat API exists) | WeChat DevTools and a phone | `cd CrossPlatform/wechat-miniprogram && npm test`, then switch the phone's Reduce Motion / Remove animations on and open the 样式 tab | Waves stop. If they keep moving, WXSS ignores the query: record that and delete the rule's claim from the docs |

- PR #57 review fixes, also UNVERIFIED (written statically on Linux, not built): the pure `CYLReduceMotion.ets` (the `cylAnimatorScaleIsOff` helper), the new `ReduceMotion.test.ets` (registered in `List.test.ets`), the settings read once per `restart()` in `CYLExampleLook.ets`, and the range-checked selection restore in `CYLTagAnimationPage.ets`. Run with row 8.

## Ready to test when (set by the advisor, 2026-12-06)

| Batch | Ready when | Runs | Who |
|:---|:---|:---|:---|
| HarmonyOS (A, B, D) | a `win*` session online with DevEco Studio and an emulator, or the owner by hand | `harmony/scripts/build.sh` (emulator target), `harmony/scripts/ui-test.sh`, the manual rows | Windows session / owner |
| Mini program (C, D) | WeChat DevTools with the chosen AppID | `npm test` in CrossPlatform/wechat-miniprogram (must already pass on Linux), DevTools preview, manual rows | Windows session / owner |
| CI | all static items committed | the PR's CI once, at the end | none |

## Increase Contrast on HarmonyOS and the mini program: plan, not code (D)

The iOS option `showsOutlineWhenIncreaseContrast` and Android's `CYLAccessibility.isIncreaseContrastEnabled` are driven by a
system setting. Neither platform here can read it:

- HarmonyOS: no public API reads the high-contrast setting (`accessibility.config.highContrastText` is system-only;
  `text.setTextHighContrast` only sets the app's own rendering). The animated item (`harmony/cylanimateditem`, vendored from
  CYLTabBarController) already carries the `showsOutlineWhenIncreaseContrast` prop for API parity with no effect, and the
  fix belongs in CYLTabBarController first (core before example).
- Mini program: the base library exposes no contrast setting (`cyl-animated-item` has the same inert prop).

A port would therefore be an app-level switch, not the system setting: (1) the core item draws a 1 px outline in its text
color (selected: its own border color) when the switch is on, as `CYLTagButton.kt` line 490 does; (2) the example gets a
switch with a localized label; (3) tests for the outline. That touches the shared core in CYLTabBarController plus both
examples, so it waits for the owner's decision on an app-level switch.

Not written (reason):

- Increase Contrast on HarmonyOS and the mini program (D): see the plan above; no system signal to follow.
- Mini program Reduce Motion (C): WeChat has no API; the CSS media query was already in `cyl-backdrop.wxss` (row 9).
- HarmonyOS 场景一 and 场景二 root pages keep nothing a user selects (no selection mode, or a list that reloads), so only
  the style page and the 动效 page needed the fix.
- 8 pt dot badge fixture: the 2026-11-27 record forwards it to the CYLTableViewPlaceHolder session, the handover
  lists it for the Mac; owner to decide.
- Android bottom inset, 49 dp bar height, `flutter_cyltabbar` on SwiftPM and HarmonyOS: CYLTabBarController's
  (handover section 9).
