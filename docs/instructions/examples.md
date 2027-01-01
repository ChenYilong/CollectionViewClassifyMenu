# Example demo rules

Tag: `examples`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[examples] Example demo rules`; read this file when a task touches the tag. Moved from AGENTS.md word for word on 2026-11-22, when
AGENTS.md was limited to 200 lines; section names are unchanged, so a reference such as AGENTS.md "Example demo rules" now
means the section of that name here.


## Example demo rules

- **Animation playback controls.** Every example screen that shows animations (Lottie, PAG, Rive, GIF, symbol
  effects), on every platform (iOS, Android, React Native, Flutter, Mini Program, HarmonyOS), offers three controls
  that combine and act in real time: **Play all** (restart every animation from progress 0, once), a **speed slider**
  and a **loop switch**. Change the core library (and CYLTabBarController's animation engine) when an engine lacks
  the speed or loop API; never work around it in the example. Details, status per platform and the TODO:
  `docs/example-demo-rules.md`. The same rule, with the library-side notes, is in CYLTabBarController's
  `docs/Tab-Icon-Animation-Quick-Start.md` ("Playback controls in the animation examples").


## iOS examples and CI use Swift Package Manager, not CocoaPods

Owner's rule (2026-12-03, verbatim: [Q12](../issue-progress.md#owner-quotes-moved-from-the-instruction-files)): the iOS examples and CI use SwiftPM instead of CocoaPods,
so no Podfile pins need managing; CI, the examples and README no longer demonstrate CocoaPods.

- Every native iOS example (`CollectionViewClassifyMenu.xcodeproj`, `Example/CYLMenuExample`, `Example-Swift/CYLTagEditorExample`,
  `Example-SPM`) adds the library as a local Swift package (the repository root, `Package.swift`), and CYLTabBarController through
  the source mirror `CYLTabBarController-Swift` by version (`from:`), declared in a manifest so it can say `traits: []`
  (`Example-SPM/CYLSPMExampleDependencies` is the pattern). No Podfile, no `Pods/`, no `.xcworkspace` for a native example.
- CI builds and tests them with `xcodebuild -project … -scheme …` (no `pod install`); it has no CocoaPods job.
- README shows SwiftPM only (the mirror `CollectionViewClassifyMenu-Swift`); it does not show a Podfile.
- `CollectionViewClassifyMenu.podspec` stays so existing CocoaPods users keep working, but nothing in CI lints or demonstrates it
  (owner's choice, 2026-12-03). The required check `pod lib lint` leaves the workflow; the owner removes it from master's ruleset. Its SwiftPM counterpart is
  the job `SwiftPM lint` (`scripts/spm-lint.sh`: manifest, files and license, resolve, device and simulator builds). CI keeps no
  CocoaPods command at all (owner, 2026-12-04, verbatim: [Q13](../issue-progress.md#owner-quotes-moved-from-the-instruction-files)).
- **Flutter and React Native** (owner, 2026-12-03, verbatim: "Try Flutter's Swift Package Manager support and leave React Native
  as is (RN has no SwiftPM path yet)."): try Flutter's Swift Package Manager support for the Flutter example's iOS app (the
  plugin gets a `Package.swift`, `flutter build ios` migrates the Runner project; keep the Podfile only while Flutter still needs
  it); leave the React Native example as it is, on its tool-generated Podfile, because React Native has no SwiftPM path yet.
- **Flutter status (checked 2026-12-04):** the plugin `cyl_tag_list` already has `ios/cyl_collection_view_classify_menu/Package.swift` (FlutterFramework
  plus this repository as a local package), and the example's Runner project already contains Flutter's
  `FlutterGeneratedPluginSwiftPackage`; `example/pubspec.yaml` keeps `enable-swift-package-manager: false` because the tab bar's
  plugin `cyl_tab_bar_controller` (CYLTabBarController repository, `CrossPlatform/flutter_cyltabbar/ios/cyl_tab_bar_controller/Package.swift`)
  depends on the full CYLTabBarController repository by path (`../../../..`), while this repository's package uses the mirror
  `CYLTabBarController-Swift`: two packages would provide `CYLTabBarController` / `CYLAnimatedItem` (the 21 duplicate symbols the
  comment records). It moves when `cyl_tab_bar_controller` depends on the mirror by URL and version and the mirror has the SVGA trait
  the example uses (Rive exists); then: `enable-swift-package-manager: true`, the CYLTabBarController pods leave the Podfile.
- **Done 2026-12-06 (PR #55):** the Flutter example builds with `enable-swift-package-manager: true` and has no Podfile; the
  paragraph above is history. Rive and SVGA come through `example/ios/CYLTabBarTraits`.
- **Example/CYLMenuExample waits for mirror 1.100.3** (owner, 2026-12-04): CYLTabBarController-Swift 1.100.2 has Rive (trait
  `"Rive"`); PAG and SVGA arrive as traits (off by default) in 1.100.3. Then the Example moves in one go, with every animation
  playing (no still images). Traits replace the defaults: `traits: ["Lottie", "Rive", "PAG", "SVGA"]` (PAG clones about 365 MB of
  pag-ios). The clash with CYLSearchViewController-Swift (it brings the mirror `CollectionViewClassifyMenu-Swift`, the Example uses
  this repository as a local package) is to be solved by a local package in a folder named `CollectionViewClassifyMenu-Swift`,
  which overrides the remote one (as CYLDeallocBlockExecutor PR #54); verify it on macOS.
  Prepared (2026-12-04): the committed link `.example-packages/CollectionViewClassifyMenu-Swift` (to the repository root) and
  `Example/CYLMenuExampleDependencies/Package.swift` (this checkout, the tab bar mirror with Lottie and Rive, CYLSearchViewController-Swift);
  `scripts/spm-build.sh` builds it in its `override` step and fails if SwiftPM still clones the remote mirror. Only a root
  package overrides: a path dependency inside `CYLMenuExampleDependencies` failed on CI with "Conflicting identity" (2026-12-04), so
  that package depends on the mirror by URL and the `override` step builds it in a generated workspace next to a local package
  folder named `CollectionViewClassifyMenu-Swift`; the Example's Xcode project adds the link the same way. Mirror 1.100.2 leaves
  rive-ios unresolved when it is reached only through the `Rive` trait (CI and Swift 6.2.1, 2026-12-04), so the package also
  depends on lottie-spm and rive-ios directly (TODO for the tab bar session: fix it in the mirror, then drop them). With 1.100.3: bump it,
  add `"PAG", "SVGA"`, point the Xcode project at it, delete `Example/Podfile`, and drop the CocoaPods steps of `scripts/unit-tests.sh`,
  `scripts/example-screenshots.sh` and the two CI caches.
- **Done 2026-12-09 (PR #74, owner: "Example uses spm"):** `Example/CYLMenuExample.xcodeproj` uses the local package
  `.example-packages/CollectionViewClassifyMenu-Swift` and `Example/CYLMenuExampleDependencies` (tab bar mirror `from: "1.101.2"`,
  traits Lottie, Rive, PAG, SVGA, plus the product `CYLAnimatedItem`). `Example/Podfile`, the workspace and every CocoaPods phase are
  gone; `scripts/unit-tests.sh` and `scripts/example-screenshots.sh` build the project and run
  `scripts/fetch-animation-resources.py PAGResources` first (it was the Podfile's pre_install); the two CI CocoaPods caches are removed.
  Open the Example with `open Example/CYLMenuExample.xcodeproj` (no `pod install`). The paragraphs above and below are history.
- **Dependency problems during the migration** (owner, 2026-12-03): when a dependency has no usable SwiftPM version, ask the
  advisor first; if it is needed, a new repository that provides a SwiftPM version may be created (example given by the owner:
  the SVGA demo does not animate under SwiftPM because the mirror lacks SVGAPlayer and no SwiftPM version exists, so a new
  repository with a SwiftPM SVGAPlayer). Creating the repository is the owner's step (sessions cannot create repositories);
  record the advisor's recommendation and the new repository in this document.
- **Advisor's recommendation for the missing engines (2026-12-04)**: no new repository is needed yet.
  PAG: the official SwiftPM package `https://github.com/libpag/libpag-ios` `from: "4.5.106"` (Apache-2.0, a binary XCFramework,
  the same binary as the CocoaPods `libpag`, iOS 15 and both simulator architectures). SVGA: `https://github.com/jfyGiveMeFive/SVGAPlayer-Lite`
  `from: "1.0.8"` (the source of the CocoaPods `SVGAPlayerLite`, Apache-2.0, `Package.swift` since tag `v1.0.8`); risks: a bundled
  static Protobuf (duplicate symbols if an app also links Protobuf), ZipArchive pinned `exact: "2.4.3"`, the SwiftPM header is
  `SVGAPlayerLite.h`, one maintainer; ship its LICENSE and NOTICE. Fallback only if those risks bite: a new `CYLSVGAPlayer`
  repository built from the Apache-2.0 SVGAPlayer-iOS sources. GIF: no third-party package (ImageIO and QuartzCore only). Each
  engine becomes a trait of `CYLTabBarController-Swift` (the tab bar session's work).
- **Exception until upstream catches up (owner's choice, 2026-12-03): `Example/CYLMenuExample` keeps CocoaPods.** Its PAG, SVGA and
  GIF animation screens need engines that `CYLTabBarController-Swift` does not offer yet (only Lottie and Rive), and
  `CYLSearchViewController-Swift` depends on the mirror `CollectionViewClassifyMenu-Swift`, which clashes with the local package
  (the same `CollectionViewClassifyMenu` module from two packages). It moves when the tab bar mirror has those engines and the
  clash is solved; the tab bar session has been asked.

## Sectioned lists in demos use the tag list

- **Rule (owner's request, 2026-11-25).** When an example (demo) screen needs a list with section groups, such as a
  table view with sections, a list with section headers or an inset-grouped list, build it with
  CollectionViewClassifyMenu's tag list (`CYLTagListView`, `CYLTagListState` on HarmonyOS) instead of the platform's own
  grouped list. Use the tag list's section style:
  - One tag list; one section per group; the section title is the section header.
  - A tag shows only the **main title and the icon**. The secondary line (detail, subtitle) is not drawn in the tag.
  - **Colourful page, library plate.** The page behind the list is colourful (a gradient or an image, set in one shared place per example). The library draws the plate itself, one Liquid Glass card per section (sectionStyle insetGrouped, the default, with sectionBackgroundStyle = liquidGlass); the example draws no plate.
  - **Headers and icon colours.** Long headers use headerMaxLines 2 (a named constant); icon colours are static colours passed through the item style (menuStyleForItem + setIconColor), template images, never .alwaysOriginal.
  - **The tail fold control is itself a Liquid Glass tag**, icon only (the same tag background style as the other tags).
  - **Fold with the tail control, icon only.** Sections that have more rows than `defaultVisibleRows` fold with the core's **tail**
    fold control: the last tag of the section is the expand / collapse button and shows only the chevron icon, no More / Less text
    (`foldControl` position `tail`, content `icon`; JSON `"foldControl": {"position": "tail", "content": "icon"}`). Never use the
    header trailing More / Less control in an example.
  - Other positions and contents (`footer`, `headerTrailing`, `title`, `iconAndTitle`) stay available in the core; only the fold-styles demo screen
    (`CYLFoldStylesViewController`) shows them, because that screen exists to demo every variant. (Replaces the earlier rule "More / Less, header trailing", 2026-11-25.)
  - A tap on a tag does exactly what a tap on the replaced cell did (open the screen, select the row). The tag does not
    stay selected unless the cell did.
  - A **long press** on a tag shows the secondary line in a small floating callout with an arrow, through the tag list's
    long-press action API: data source `menuSubtitleForItem` (item key `subtitle`, `CYLTag.subtitle`) and
    `longPressAction` `"callout"` / `CYLTagLongPressActions.callout` (contract:
    [docs/tag-long-press-action.md](../tag-long-press-action.md)). Do not draw a popup in the example.
  - A title that does not fit one line wraps through the style's `titleMaxLines` (default 1; any number; every line
    shown with the named constant `CYLTagTitleMaxLinesUnlimited`, never a literal such as 0 or 999). The tag list leaves
    the number to the app; an example picks its own (the placeholder example uses 3).
  - If the tag list lacks an API the example needs, add it to CollectionViewClassifyMenu first (core first, every
    platform, documented), then use it from the example.
- **After such a change, re-test the contact-list long-press reordering.** Reordering is the tag list's built-in
  `reorder` long-press action; it must behave exactly as before (host tests, ui-test and a look on the emulator).
- Where the example lives in another repository, that repository vendors the library at a pinned commit (see
  [dependencies.md](dependencies.md)); update the pin instead of copying the code by hand.

## Search bars

- A search bar never covers any view, at any time: not the view controller's view, not a sibling, not a background
  view, not a bar item, in every state (scrolling, editing, Cancel shown) and at every Dynamic Type size. A screen
  whose navigation bar holds the search bar removes `.top` from `edgesForExtendedLayout`; a `CYLSearchBarView` is
  laid out against the safe area beside the content, and a colored area behind the status bar ends where the bar
  begins. `CYLSearchBarPlacementTests` checks every screen with a search bar through `CYLViewOverlapInspecting`;
  add a test there for each new one.


## Tab bars

- Tab bars are always at the bottom of the screen, including tab bars nested in
  a screen (such as scenario 2's category tabs); never move a tab bar to the top.
- A screen pushed from a tab sets `hidesBottomBarWhenPushed = YES`, so the
  parent tab bar is hidden after the push.
- Do not set a tab's root view controller `title`; set `navigationItem.title`,
  otherwise it replaces the tab item's title.
- Every example uses CYLTabBarController's tab bar (on each platform, its CYLTabBarController component), never a
  system tab bar. Owner, 2026-11-30 ([Q14](../issue-progress.md#owner-quotes-moved-from-the-instruction-files); in English): "the example in screenshot two
  must use CYLTabBarController's tab bar; system tab bars are forbidden". **No exception** (owner,
  2026-11-30: [Q15](../issue-progress.md#owner-quotes-moved-from-the-instruction-files)). CYLTabBarController has a HarmonyOS implementation: the HarmonyOS build of the Flutter
  example calls that HarmonyOS core directly (see
  [HarmonyOS: the Flutter example calls the HarmonyOS tab bar core](harmonyos.md#harmonyos-the-flutter-example-calls-the-harmonyos-tab-bar-core)).
  While it still shows Material's bar, the pull request that carries this rule (#32) does not merge.

## Target names: no clash with a package target

Target names: no target of an example project has the name of a target in a Swift package it depends on (name the app target `<Name>-App`). Xcode 26.6 gave both one intermediates folder and failed with `Multiple commands produce`; Xcode 27.2 did not, so a green local build does not clear it. Check after adding or renaming a target or a package.

- Source: CYLDeallocBlockExecutor's experience, relayed by the owner on 2026-12-04. Symptom: `error: Multiple commands produce
  '.../Intermediates.noindex/<name>.build/Debug-iphonesimulator/<name>.build/...'` (SwiftFileList, `_lto.o`,
  `_dependency_info.dat`). The usual trigger is a CocoaPods to SwiftPM move: the old pod becomes a package target with the app's
  name, and the project often has the package's name too.
- Rename only the target (its `name` in `project.pbxproj`, its comments, every `.xcscheme` `BlueprintName`); keep `PRODUCT_NAME`,
  `PRODUCT_MODULE_NAME`, the bundle id and the scheme name. Search CI and scripts for `-target` or the old name. Verify with a new
  derived data folder (`Intermediates.noindex/<Name>-App.build` appears) and finally on CI's older Xcode.
- This repository hit it once (2026-12-03, "Unit tests (menu)"): the app target `CollectionViewClassifyMenu` against the root
  package's target of the same name; fixed in `41f5e6228` by renaming the target to `CYLClassifyMenuDemo` (before this rule named
  the `-App` suffix; any name that no package target uses is enough). Audit of 2026-12-04: no clash left (see
  `docs/issue-progress.md`).

## Read the example's instructions in full before example work

Owner's rule, 2026-12-09 (verbatim: [Q21](../issue-progress.md#owner-quotes-moved-from-the-instruction-files)).

- Before any work on an example (building, running, editing, screenshots, tests) on any platform, read the whole
  instruction file of its tag, this file (`examples`), and the skill `docs/instructions/skills/cyl-examples/SKILL.md`. Read the
  platform's own tag file too when one exists (`harmonyos.md`, `windows.md`, `macos.md`). Then start the example work.
- Read the whole file, not a search hit or a section: the rules depend on each other (SwiftPM, mirrors, tab bar,
  Liquid Glass, full screen).
- "This file" includes its continuations [examples-miniprogram.md](examples-miniprogram.md), [examples-liquid-glass.md](examples-liquid-glass.md)
  and [examples-liquid-glass-status.md](examples-liquid-glass-status.md).

## Examples depend on the slim `-Swift` mirrors

Owner's rule, 2026-12-09 (source: CYLTabBarController issue #826; full rule in [dependencies.md](dependencies.md#depend-on-the-slim--swift-mirrors)).
An example and every sub-component the core depends on use the library's SwiftPM source mirror `<Library>-Swift` by
version, never the library's main repository (a CocoaPods `:git` pod, a git dependency or a script clone of the whole
repository downloads hundreds of megabytes; the mirror is a few megabytes).

## Continued in other files

Read the file that covers your task; the sections were moved there word for word.

- [docs/instructions/examples-miniprogram.md](examples-miniprogram.md): Mini Program: AppID and who develops it
- [docs/instructions/examples-liquid-glass.md](examples-liquid-glass.md): Liquid Glass first, and an animated gradient behind the tab bar
- [docs/instructions/examples-liquid-glass-status.md](examples-liquid-glass-status.md): Example demo rules: Liquid Glass status per example
