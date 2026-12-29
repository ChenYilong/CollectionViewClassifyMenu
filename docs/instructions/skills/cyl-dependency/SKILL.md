---
name: cyl-dependency
description: How CollectionViewClassifyMenu depends on CYLTabBarController (the CYLTabBarController-Swift mirror by version and the newest release tag on the other platforms; the commit rules are history), how to update the pins, and how examples integrate it by default (PlusButton with a plusChildViewController, created from a local configuration file).
---

# CYLTabBarController dependency

Rules in `AGENTS.md` ("CYLTabBarController reference and dependency").

## Current state (checked against commit `2e537dae`)

Since 2026-12-06 (owner) the pins follow CYLTabBarController's newest **release tag**, not a commit (`AGENTS.md`, [dependencies]); the
iOS targets use SwiftPM and the slim mirrors, no Podfile (`docs/instructions/dependencies.md`, "Depend on the slim `-Swift` mirrors").
Where the pins are today, read from the files:

| Place | Pin |
| --- | --- |
| `Package.swift` (the library) | `CYLTabBarController-Swift` `from: "1.100.2", traits: []`; `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"`; `Package.resolved`: 1.101.1 and 1.4.0 |
| `Example/CYLMenuExampleDependencies/Package.swift` | `CYLTabBarController-Swift` `from: "1.101.2"` with traits `Lottie`, `Rive`, `PAG`, `SVGA`; the engines also as direct dependencies |
| `Example-SPM/CYLSPMExampleDependencies`, `Example-Shared/CYLExampleDependencies` | `from: "1.100.2"` |
| `react-native/react-native-cyl-tag-list/example/ios/CYLTabBarTraits/Package.swift` | `from: "1.101.2"` |
| `flutter/cyl_tag_list/example/pubspec.yaml` | `cyl_tab_bar_controller: 1.101.1` (hosted pub.dev package) |
| `android/merged/library/build.gradle.kts`; `cylAndroidVersion` in the Flutter and React Native example `gradle.properties` | `io.github.chenyilong:cyl-animated-item:1.101.1`; `cylAndroidVersion=1.101.1` |
| `harmony/cyltabbar.pin` | `1.101.2+pr847 65cb3437...` (copied modules, `scripts/sync-harmony-vendored.sh`) |

There is no `Example/Podfile` or `Example-Swift/Podfile` any more (`Example/Podfile` was deleted in `65b7ab10`); the only Podfile is the React Native example's marker
with no pods. The podspec still depends on `CYLAnimatedItem`, `CYLAnimatedItem/Engine` and `CYLDeallocBlockExecutor >= 1.4.0`.

## History: the version was a commit (before 2026-12-06)

The commit rules below no longer apply to the targets above; they are kept as history.

- CocoaPods only, pinned to a commit:

  ```ruby
  CYL_TAB_BAR = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
                  :commit => '<sha>' }
  pod 'CYLTabBarController', CYL_TAB_BAR
  pod 'CYLTabBarController/Lottie', CYL_TAB_BAR   # subspecs use the same hash
  ```

  Never a version number (`'~> 1.99'`), `:branch` or `:tag`: the CocoaPods release lacks the APIs the examples
  use (animation engine, configuration parser), and a branch would move under a build.
- The commit is the newest one over **every** branch, by committer date. It may be on a branch other than
  `master` or `main` (so far `feat/cross-platform-components`).
- If the project being worked on is CYLTabBarController itself, use the local podspec instead:
  `pod 'CYLTabBarController', :path => '../'` (the relative path of the folder holding
  `CYLTabBarController.podspec`). Every other project uses the commit.

## Before every build

```sh
scripts/cyl-tabbar-latest-commit.sh          # "<tag> <commit>" of the newest release tag of CYLTabBarController
scripts/cyl-tabbar-latest-commit.sh --check  # exit 1 when a pin below names another release
```

The script runs `git ls-remote --tags` on CYLTabBarController (HTTP/1.1) and takes the highest `x.y.z` tag. `--check` compares it with:
`:tag` in `Example/Podfile` and the Flutter example's `ios/Podfile` (both absent now, skipped), `from:` in the React Native traits package,
`ref:` in the Flutter example's `pubspec.yaml` (it now says `cyl_tab_bar_controller: 1.101.1`, so the check looks for `ref: '<tag>'` and
reports it), `cyl-animated-item:<tag>` in `android/merged/library/build.gradle.kts`, `cylAndroidVersion=<tag>` in the two example
`gradle.properties`, and `harmony/cyltabbar.pin`. It does not read the `from:` lines of the SwiftPM manifests. At `2e537dae` it exits 1
(newest tag 1.101.2). CI runs `--check` in the `shellcheck` job as a warning only (`continue-on-error: true`).

## Updating the pin

1. Run the script; note the new `<tag>` and its commit.
2. See what changed since the old pin (`git log <old>..<new>` in a partial clone) and whether anything copied from
   CYLTabBarController changed: its `.gitignore`, `scripts/fetch-animation-resources.py`,
   `Example-Shared/PAGResources/pag-resources.json`, the animation and image resources of the examples, its rules
   referred to in `AGENTS.md`.
3. Move every pin of the table above in one commit (the `from:` of each SwiftPM manifest, `swift package resolve` to refresh the
   `Package.resolved` files, the Flutter `cyl_tab_bar_controller` version, the Android and `cylAndroidVersion` numbers, then
   `scripts/sync-harmony-vendored.sh` for the HarmonyOS copy) and update the copied files in the same commit; run `--check`.
4. Build and test the examples (`scripts/spm-build.sh`, `scripts/unit-tests.sh example`, `scripts/unit-tests.sh swift`) and look at the
   screenshots: a new CYLTabBarController commit can change the tab bars (for example, it cuts long titles next to
   the plus button).

## Integrating CYLTabBarController in an example (the default)

Unless a request says otherwise, every CYLTabBarController in an example (the root tab bar, and a tab bar nested in a
screen) is integrated the same way:

1. **With a PlusButton that has a `plusChildViewController`**: the plus button selects a page of its own (it is not
   only an action). In a configuration this is the `CYLTabBarControllerPlusButton` dictionary with
   `CYLTabBarItemPageIdentifier` (the page is found like a tab's page: the configuration's resolver, its registry, or
   `CYLTabBarPageRegistry.shared`). The plus button sits in the middle, so give an even number of tabs. A plus
   button that only runs code (`CYLTabBarControllerPlusButtonAction`) or no plus button at all needs a request.
2. **Created from a local configuration file** in the example's resource bundle (any format CYLTabBarController's
   parser reads: JSON, plist, YAML, TOML, XML…), not from attributes built in code:

   ```swift
   // Pages first: every page ID of the file must resolve.
   CYLTabBarPageRegistry.shared.register(factory: { _ in CYLProductViewController() }, forPageIdentifier: "scenario1")
   CYLTabBarPageRegistry.shared.register(factory: { _ in CYLQueryScenariosViewController() }, forPageIdentifier: "query")
   let path = CYLExampleLocalization.resourceBundle?.path(forResource: "tabbar", ofType: "json")
   let tabBarController = try CYLTabBarController(configurationFile: path ?? "tabbar.json")
   ```

   ```json
   {
     "CYLTabBarControllerContext": "CYLMenuExampleRoot",
     "CYLTabBarControllerTabBarItemsAttributes": [
       { "CYLTabBarItemTitle": "场景一", "CYLTabBarItemImage": "system:cart", "CYLTabBarItemPageIdentifier": "scenario1" },
       { "CYLTabBarItemTitle": "场景二", "CYLTabBarItemImage": "system:magnifyingglass", "CYLTabBarItemPageIdentifier": "scenario2" }
     ],
     "CYLTabBarControllerPlusButton": {
       "CYLTabBarItemTitle": "查询", "CYLTabBarItemImage": "system:plus.circle.fill", "CYLTabBarItemPageIdentifier": "query"
     }
   }
   ```

   Check the factory's Swift signature (`CYLTabBarPageFactory`) and the key names in `CYLTabBarController.h` and
   `CYLTabBarPageRegistry.h` at the pinned commit before writing the code; the keys above are the string values of
   the `CYLTabBar…` constants.
3. **One `CYLTabBarControllerContext` per tab bar**, so a nested tab bar's plus button never replaces the root
   one's.
4. Titles are localized: one configuration file per language in the example's `<language>.lproj` (as
   `fold-styles.*` in `Example-Swift`), or keys looked up through the example's lookup before the file is read. The
   accessibility labels of tabs and the plus button go in the same file (`CYLTabBarItemAccessibilityLabel`,
   `CYLTabBarItemAccessibilityHint`).
5. The other tab bar rules still apply (AGENTS.md, "Tab bars"): at the bottom, `hidesBottomBarWhenPushed` on
   pushes, `navigationItem.title` instead of `title`.
6. **Raised plus button**: whenever an example integrates a PlusButton to demonstrate it, always prefer the raised
   ("bulging") plus button effect: the top of the plus button extends beyond the top edge of the tab bar. In the
   configuration's `CYLTabBarControllerPlusButton` dictionary, set `CYLPlusButtonCenterYOffset` to a negative value
   (or `CYLPlusButtonCenterYMultiplier` below 0.5) so the button's top is above the tab bar; in code, return it from
   `+constantOfPlusButtonCenterYOffsetForTabBarHeight:` / `+multiplierOfTabBarHeight:` (`CYLPlusButtonSubclassing`).
   Check that the raised part still receives taps and is not clipped, and show it in the example's screenshots. A
   flat plus button (its top inside the tab bar) needs a request.

### Status of the examples

| Tab bar | Plus button with a page | From a configuration file |
| --- | --- | --- |
| `Example/CYLMenuExample` root (`CYLExampleAppDelegate`) | yes (`CYLExamplePlusButton` → `CYLQueryScenariosViewController`) | no: built in code |
| `Example/CYLMenuExample` scenario 2 categories (`CYLSearchCategoryViewController`) | no | no: built in code |
| `Example-Swift/CYLTagEditorExample` root (`CYLTagEditorAppDelegate`) | no | no: built in code |

These predate the rule; migrate a tab bar when it is next changed (or when asked), keeping its screenshots and tests.

## Example animation playback controls

Every example screen that shows animations, on every platform, offers Play all (restart from progress 0), a speed
slider and a loop switch that combine and change playback in real time. When the animation engine (the core's
animated icons or CYLTabBarController's `CYLTabBarItemAnimationFactory`) lacks a speed or loop API, add it there,
not in the example. Rule, platform status and TODO: `docs/example-demo-rules.md` (AGENTS.md "Example demo rules").

## Mirrors, not main repositories

- Depend on `<Library>-Swift` mirrors by version (CYLTabBarController-Swift, CYLDeallocBlockExecutor-Swift,
  CYLSearchViewController-Swift, CYLTableViewPlaceHolder-Swift, CollectionViewClassifyMenu-Swift); files that no mirror
  has are fetched with a sparse partial fetch of the pinned commit, never a full clone
  (docs/instructions/dependencies.md, "Depend on the slim -Swift mirrors"; owner, 2026-12-09; CYLTabBarController #826).
