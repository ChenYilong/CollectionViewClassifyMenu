# Test plan: static platform gaps (branch `ChenYilong/static-platform-gaps`)

The code was written without being run (2026-12-21). What has been run since is in "Results" below; rows not listed
there are still 未验证 / unverified. Run from the repository root, in order. On this exFAT volume `._*` files break Gradle and some
Python checks: use a clean clone, or `android/scripts/gradle.sh` for Gradle. Toolchain versions are the ones the repository
declares or documents, not versions checked on a machine.

## Results (2026-12-23)

| Section | Run | Result |
|:--|:--|:--|
| 0. Static checks | parity and localization `--check`, old-name scripts, shellcheck (Windows) | pass |
| iOS | GitHub run 50704238667 on `2c798de8` | 283 example tests, 0 failures, including the 3 new ones |
| Android | row 1 (Windows) | 15 / 15 |
| Flutter | `flutter analyze`, `flutter test test/native_events_test.dart` (Flutter 3.50.0) | deprecation infos only; 4 / 4 |
| Flutter on HarmonyOS | hvigor `assembleHap` on `283c014d` | BUILD SUCCESSFUL; row 2 (device test) **unverified** |
| WeChat Mini Program | `node --test test/tag-list*.test.js`, `verify-package.js` (path without spaces) | 140 / 140, verified; row 3 (DevTools) **unverified** |
| H5 | `behaviour.test.js`, `dist.test.js` | 3 / 3, 3 / 3; row 2 (browser by hand) **unverified** |

## 0. Static checks (any machine: Python 3, Node 20+, shellcheck)

| # | Command | Expected |
|:--|:--|:--|
| 1 | `python3 scripts/cross_platform_api.py --check` | OK; Mini program 110 / 114 (4 N/A) |
| 2 | `python3 android/scripts/ios_public_api.py --check && python3 android/scripts/android_public_api.py --check` | exit 0 |
| 3 | `python3 harmony/scripts/harmony_parity.py --check` | OK |
| 4 | `python3 scripts/check-localization.py && python3 scripts/check-localization-ports.py` | exit 0 |
| 5 | `bash scripts/test-check-old-names.sh && bash scripts/check-old-names.sh && shellcheck scripts/check-old-names.sh scripts/test-check-old-names.sh` | `OK`, then `OK: no old package names…` |
| 6 | `shellcheck -S warning react-native/react-native-cyl-tag-list/harmony-example/scripts/setup.sh` | exit 0 (review follow-up of #87; the file did not change; without `-S warning` shellcheck reports one SC2013 info) |

## iOS — Xcode 27 (CI: Xcode 26.6), Swift Package Manager, a booted iOS 17+ simulator

| # | Command | Expected |
|:--|:--|:--|
| 1 | `bash scripts/unit-tests.sh menu` | all pass |
| 2 | `bash scripts/unit-tests.sh example` | all pass, including `CYLTagListTitleBoardGapTests` (3 new: large Dynamic Type, right to left, next layout pass) |
| 3 | `xcrun simctl shutdown <udid>` | the simulator you booted is stopped |

## Android — JDK 17, Gradle 9.3.1 or 9.4.1, compileSdk 35

| # | Command | Expected |
|:--|:--|:--|
| 1 | `sh android/scripts/gradle.sh merged :library:testDebugUnitTest --tests com.cyl.classifymenu.CYLTagTitleBoardGapTest` | all pass, including `aWrappingFirstHeaderDoesNotLoopTheLayout` |
| 2 | `sh android/scripts/gradle.sh merged :library:compileDebugKotlin` | BUILD SUCCESSFUL |

## Flutter — Dart SDK ^3.11 (Flutter stable)

| # | Command | Expected |
|:--|:--|:--|
| 1 | `cd flutter/cyl_tag_list && flutter pub get && flutter analyze && flutter test` | no issues; all pass, including the `bottomOverlayInset` creation-parameter test |

## Flutter on HarmonyOS (local only) — flutter_ohos `3.41.9+ohos-1.0.2`, DevEco Studio, a HarmonyOS device or emulator

| # | Command | Expected |
|:--|:--|:--|
| 1 | `cd flutter/cyl_tag_list/example && flutter build hap --debug` | the plugin with the `disposed` guard compiles |
| 2 | `flutter test integration_test/ohos_events_test.dart -d <ohos device>` | both tests pass. The fold tap uses a guessed offset (-40, 24) from the list's top right: adjust it if only that test fails |

## HarmonyOS (local only: hvigor needs DevEco Studio; API 12)

No ArkTS source of `harmony/` changed. Only the Flutter plugin file above did. Its `disposed` guard has no automated test (the
plugin has no ArkTS test harness): the build in the Flutter on HarmonyOS table is its only check.

## React Native

No source changed (step 0.6 lints the HarmonyOS example's script).

## WeChat Mini Program — Node 20+, WeChat DevTools

| # | Command | Expected |
|:--|:--|:--|
| 1 | `cd CrossPlatform/wechat-miniprogram && npm install && npm test` | all pass, including `tag-list-animation-content-mode.test.js` |
| 2 | `node scripts/verify-package.js` | exit 0 |
| 3 | DevTools: Build npm, open the Animated icons page | no new warning. `animationContentMode` has no visible effect until the vendored component declares it |

## H5 — Node 20+

| # | Command | Expected |
|:--|:--|:--|
| 1 | `cd CrossPlatform/h5 && npm install && npx playwright install chromium && npm test` | all pass, including `behaviour.test.js` (skips without Playwright; `dist/` is current) |
| 2 | In a browser: Tab through the tags; emulate reduced motion and forced colors | focus ring visible; no chevron animation; tags keep a border |

## Release dry run

`scripts/release.sh <x.y.z> --dry-run` arrived with PR #90, now merged into this branch. Run
`bash scripts/release.sh 1.101.2 --dry-run` on macOS or Linux (not Windows: `tar` symlink failure). It is not a check of
this pull request's code.
