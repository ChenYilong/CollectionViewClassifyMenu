# flutter-react-native: scripts

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (nothing was built or run). Written by hand from a full read (not
script-generated).

## Flutter

- `flutter/cyl_tag_list/example/tool/export_strings.py`: writes `lib/strings.dart` from `Example/CYLMenuExample/CYLMenuExample.bundle/{en,zh-Hant}.lproj/Localizable.strings` for a fixed key list (UI words and the shared data titles);
  fails when a key is missing in `en`; `--check` compares the file with what would be written.
- `flutter/cyl_tag_list_ohos/tool/patch_embedding_api21.py <file>`: mirror-only patch of Flutter-OHOS's `OhosAutoFillHelper.ets` (five method bodies stubbed, two type signatures widened).
- `flutter/cyl_tag_list_ohos/ohos/hvigorfile.ts`: the stock HAR hvigor file (`harTasks`).
- `flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu/Package.swift`: SwiftPM manifest of the plugin; its `[local core]` block is removed by `scripts/flutter-release.sh` (outside this area).
- Release and version scripts that touch these trees live in `scripts/` (`flutter-release.sh`, `release-version.sh`); they belong to the repository area, not to this note.

## React Native

- `react-native/react-native-cyl-tag-list/scripts/fetch-cyltabbar.sh`: clones CYLTabBarController (blobless, no checkout) into `.deps/CYLTabBarController` and checks out `COMMIT` (L5: ca4caa27e033..., tag 1.101.1; the comment says to keep
  it equal to `example/ios/CYLTabBarTraits/Package.swift`, which asks `from: "1.101.2"`). Run before `yarn install`.
- `react-native/react-native-cyl-tag-list/scripts/e2e-android.sh [serial] [apk]`: uiautomator-driven check (default serial `emulator-5560`, APK `example/android/app/build/outputs/apk/release/app-release.apk`, package `cyltaglist.example`);
  turns the three animation scales to 0 and restores them on exit; steps: 2x speed, tap `Home`, Classify, tap `川菜...`, filter `广州`, OK, force-stop and relaunch, reset. Expects English UI text and Chinese data titles (L76-88).
  Screenshots go to `build/e2e-android/`.
- `react-native/react-native-cyl-tag-list/harmony-example/scripts/setup.sh`: fetches the HarmonyOS tab bar (`CYL_TAB_BAR_COMMIT=b10d47028f4a5e19f3ba60a362534cfe3fa86a4b`, sparse checkout of `CrossPlatform/harmonyos-cyltabbar/cyltabbar`),
  rewrites its `file:../` dependencies to the repository's `harmony/` copies (exits when a module is missing), copies `src` of the library (without tests) into `node_modules/cyl-collection-view-classify-menu-react-native` with a generated
  package.json (version 0.1.0), copies the spec to `specs/` and the example pages into `src/`, copies Lottie, Rive, SVGA files and the shared database into the rawfiles, runs `react-native codegen-harmony` and `bundle-harmony --dev false`, and (when
  `harmony/oh_modules` exists) patches RNOH's `WebSocketTurboModule.ts` with `sed` for API 21 SDKs.
- `react-native/react-native-cyl-tag-list/example/tool/export_strings.py`: writes `src/dataStrings.ts` (en and zh-Hant data titles) from the iOS bundle's "Demo data" section; `--check`.
- `react-native/react-native-cyl-tag-list/lefthook.yml`: pre-commit eslint and `tsc`, commit-msg commitlint. `turbo.json`: `build:android`, `build:ios` task inputs. `.github/workflows/ci.yml` (nested, not run by GitHub): jobs lint+typecheck,
  test, build-library, build-android, build-ios (runs `bundle exec pod install`), build-web. `.github/actions/setup/action.yml`: Node from `.nvmrc`, cached `yarn install --immutable`.
- `react-native/react-native-cyl-tag-list/package.json` scripts: `example`, `clean`, `prepare` (`bob build`), `typecheck`, `lint`, `test`, `release` (`release-it --only-version`); `release-it` config commits `chore: release ${version}`, tag `v${version}`, npm publish, GitHub release.
- `react-native/react-native-cyl-tag-list/{babel.config.mjs,eslint.config.mjs,tsconfig.json,tsconfig.build.json}`: builder-bob babel preset; flat ESLint config (ignores `.deps/`, `harmony-example/`); strict TypeScript with path aliases for the library and the tab bar.
