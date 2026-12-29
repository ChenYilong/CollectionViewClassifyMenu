---
name: cyl-examples
description: Build example (demo) screens in the CYL projects. A demo that needs a sectioned list uses CollectionViewClassifyMenu's tag list (titles and icons, tail chevron fold control, tap = cell tap, long press = subtitle callout, titleMaxLines) and re-tests contact-list reordering. Also: every example shows the tag list and CYLTabBar in Liquid Glass first with one switch to flat, over an animated wave gradient.
---

# Example (demo) screens

Full rules: `docs/instructions/examples.md` (tag `examples`), "Sectioned lists in demos use the tag list". The long-press
contract: `docs/tag-long-press-action.md`.

## When to use

A demo screen needs a table-view-like list with section groups (a table view with sections, a list with section headers,
an inset-grouped list, ArkUI `List` with groups). Build it with the tag list, not with the platform's grouped list.

## How

1. One tag list, one section per group. The section title is the header. A tag shows the **main title and the icon only**.
2. More than `defaultVisibleRows` rows in a section: fold with the core's TAIL control, icon only: the last tag of the section is the expand / collapse button (`foldControl` position `tail`, content `icon`); no More / Less text, never the header control. The tail control is itself a Liquid Glass tag, and the page behind the list is colourful (a gradient or an image, set in one shared place per example); the library draws the plate itself, one Liquid Glass card per section (sectionStyle insetGrouped, the default, with sectionBackgroundStyle = liquidGlass), the example draws no plate. Long headers use headerMaxLines 2 (a named constant); icon colours are static colours passed through the item style (menuStyleForItem + setIconColor), template images, never .alwaysOriginal. Only the fold-styles demo screen shows the other variants.
3. A tap on a tag does what the replaced cell's tap did (open the screen, select the row). Do not leave the tag selected.
4. The secondary line (detail, subtitle) is shown on a **long press** in a small floating callout with an arrow:
   - data: `menuSubtitleForItem` on the data source, `CYLTag.subtitle`, or the item key `subtitle` in a configuration;
   - behavior: `longPressAction = CYLTagLongPressActions.callout`, or `"longPressAction": "callout"` in a configuration;
   - several behaviors: `CYLTagLongPressActions.first([reorder, callout])`; custom: `CYLTagLongPressActions.handler(...)`.
   Never draw a popup in the example.
5. A title that does not fit one line wraps with the style's `titleMaxLines` (default 1). Show every line with the named
   constant `CYLTagTitleMaxLinesUnlimited`; never write a literal such as 0 or 999. The app chooses the number
   (the placeholder example uses 3).
6. The tag list lacks something the example needs: add the API to CollectionViewClassifyMenu first (core first, all
   platforms, documented in `docs/tag-long-press-action.md` or its neighbor), then use it.
7. After the change, **re-test the contact-list long-press reordering** (it is the built-in `reorder` long-press action):
   HarmonyOS `harmony/scripts/unit-test.sh` and `ui-test.sh`, and look at the screen on the emulator.

## A repository that only holds the example

It vendors CollectionViewClassifyMenu's HarmonyOS modules at a pinned commit (record the commit in `VENDORED.md`) and
re-pins `cylanimateditem` to the commit those modules need; never edit the vendored copy by hand.

## Mini Program: AppID and who develops it

Full rule: `docs/instructions/examples.md`, "Mini Program: AppID and who develops it". The AppID is the `appid` value in
`C:\w\cvcm-b\CrossPlatform\wechat-miniprogram\project.private.config.json` on the Windows computer. Put it only into a local
copy of the project, delete the copy afterwards, never commit or print it. A macOS session forwards Mini Program
development (anything that needs WeChat DevTools) to a Windows session.

## Liquid Glass, the switch and the animated backdrop

Full rule: `docs/instructions/examples.md`, "Liquid Glass first, and an animated gradient behind the tab bar".

1. CYLTabBarController's tab bar only, never a system one. HarmonyOS Flutter calls the HarmonyOS `cyltabbar` core
   (`docs/instructions/harmonyos.md`).
2. Tag list and CYLTabBar start in Liquid Glass; one localized switch (`液态玻璃`) changes both to flat and back.
3. One shared backdrop per example behind the tab bar, a diagonal gradient (top left to bottom right) that follows the
   system's appearance: light mode `#A6FFE7` to `#B8B9CA`, dark mode `#00033F` to `#005B6B`, as named constants; two
   waves (8 s and 12 s, opposite directions). Still under reduced motion, screenshots and UI tests; paused in the
   background.
4. Set no component colour to suit the backdrop: the library's own light and dark colours are what the example
   shows. Capture light and dark, glass and flat, sheets included. Prove the motion with frames taken at different
   times.
5. New colours need a new reading on macOS with the owner's authorization; Windows sessions forward the task to macOS.

## iOS examples use SwiftPM, not CocoaPods (owner, 2026-12-03)

- Native iOS examples add the library as a local Swift package and CYLTabBarController through the mirror
  `CYLTabBarController-Swift` by version, from a manifest with `traits: []` (pattern: `Example-SPM/CYLSPMExampleDependencies`).
- No Podfile, `Pods/` or `.xcworkspace` for a native example; CI uses `xcodebuild -project`, no `pod install`; README shows SwiftPM only.
- The podspec stays for existing users, unlinted by CI. Try Flutter's Swift Package Manager support; leave React Native as is (it
  has no SwiftPM path yet).
  No exception any more: `Example/CYLMenuExample` also uses SwiftPM since 2026-12-09 (PR #74): its project links the local
  package `.example-packages/CollectionViewClassifyMenu-Swift` (a symlink to the repository root) and
  `Example/CYLMenuExampleDependencies` (product `CYLMenuExampleKit`: tab bar mirror `from: "1.101.2"` with traits Lottie, Rive,
  PAG, SVGA, plus CYLSearchViewController-Swift and the engines as direct dependencies); there is no Podfile. The Example-Swift
  and root demo projects use `Example-Shared/CYLExampleDependencies` (mirror `from: "1.100.2"`, default trait Lottie);
  Example-SPM uses `traits: []`. Details: `docs/instructions/examples.md`.
  (Checked against commit 2e537dae: `git ls-files` lists no `Example/Podfile`; the three `project.pbxproj` files hold only
  `XCLocalSwiftPackageReference` entries, `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, `objectVersion = 46`.)
- A dependency with no SwiftPM version (e.g. SVGAPlayer): ask the advisor first; if needed, a new repository that provides a SwiftPM
  version (the owner creates it). Record the recommendation in `docs/instructions/examples.md`.

## How the iOS examples are built (checked against commit 2e537dae)

- Entry: `@main` app delegate plus a scene delegate (`UIApplicationSceneManifest`; iOS 27 SDK apps must use scenes). The
  window's root is a `CYLTabBarController(viewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:styleType:context:)`;
  `Example/CYLMenuExample` builds its tabs in `CYLExampleAppDelegate.makeRootTabBarController()` with `CYLExamplePlusButton`
  (index 2, context `CYLMenuExampleRoot`); each tab is a `CYLExampleNavigationController` (backdrop, look, switch).
- Shared look: `Example/Shared/CYLExampleAppearance.swift` (switch, backdrop, `restyle`); the tag lists are never given colours
  by hand beyond their own style (`CYLMenuStyle`).
- Tests: shared protocols in `Example-Shared/TestSupport/` (`CYLWindowHosting`, `CYLTagListInspecting` with `CYLTagListProbe`
  as the only KVC reader of core private views, `CYLConditionWaiting`, `CYLAccessibilityQuerying`, `CYLViewOverlapInspecting`,
  `CYLScreenshotCapturing`); each app's tests derive from one base case that fixes the language
  (`CYLMenuResources.preferredLanguage = "zh-Hans"`, `CYLTagEditorLocalization.preferredLanguage`) and closes the host window.
- Example-SPM is the SwiftPM-only smoke app: its tests check that images, nibs, strings and the privacy manifest are found in the
  package bundle through the public `CYLMenuResources` lookups.
- Launch flags used by scripts: `-CYLExampleScreen <screen>[@<language>]`, `-CYLExampleLanguage <language>`, `-CYLStill`.

## Before any example work; mirrors

- Read `docs/instructions/examples.md` in full (and the platform's tag file) before touching an example (owner, 2026-12-09).
- Examples and the core's sub-components depend on the slim `<Library>-Swift` mirrors by version (Flutter: the pub.dev
  package), never on a library's main repository (docs/instructions/dependencies.md, "Depend on the slim -Swift mirrors").
