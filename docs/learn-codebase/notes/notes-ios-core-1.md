# iOS core (CollectionViewClassifyMenu/Class)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (read, not built or run). Replaces the notes of commit 03707ba2.
Scope: `CollectionViewClassifyMenu/` (every Swift file listed, plus resources), `Package.swift`, `CollectionViewClassifyMenu.podspec`,
`CollectionViewClassifyMenu.xcodeproj`, `THIRD-PARTY-NOTICES.md`, `LICENSE`. The files that changed since 03707ba2 were read from their
diffs and the new files in full; unchanged files keep the earlier reading. Full reading of the 73 KB / 181 KB files (`CYLTagButton.swift`,
`CYLTagListView.swift`) was by diff and declaration scan, not line by line (see "Not read").

Per-declaration detail: api-reference/ios-core-library-part1.md to ios-core-library-part4.md (regenerated for this commit).

## Packaging (verified by reading the manifests)
- Pod `CollectionViewClassifyMenu` 1.0.6 (was 0.1.0), iOS 15.0, `swift_version` 5.9, static framework, sources are Swift only
  (`Class/**/*.swift`; the TagCollectionView sources left the pod). Resource bundle `CYLClassifyMenuResources`: the filter XIBs, the
  whole `Images.xcassets` of `Class/Other/Symtem` (so also AppIcon and a 4.6 MB `LaunchImage.launchimage`: lead L2), the
  localization folders, `CYLClassifyMenuImages.bundle`, the privacy manifest and `Resources/License/*`.
- Pod dependencies: `CYLAnimatedItem`, `CYLAnimatedItem/Engine` (gives `animationSource`), `CYLDeallocBlockExecutor >= 1.4.0`;
  the pod target sets `CYL_ANIMATION_ENGINE_AVAILABLE`. Links UIKit, Accelerate, sqlite3.
- Swift package: tools 6.1 (for `traits: []`), `swiftLanguageModes: [.v5]`, iOS 15; depends on the CYLTabBarController-Swift mirror
  (`from: "1.100.2"`, product `CYLAnimatedItem`) and CYLDeallocBlockExecutor-Swift (`from: "1.4.0"`); resources are processed or copied
  into `Bundle.module`. Demo-app files are excluded by name in both manifests.
- Xcode project: `objectVersion = 46`, demo module `CYLClassifyMenuDemo`, schemes `CYLClassifyMenuDemo` (renamed) and
  `CollectionViewClassifyMenuTests`; `SWIFT_VERSION = 5.0` there. Info.plist now names `UILaunchStoryboardName` = LaunchScreen and a
  scene delegate (`CYLSceneDelegate`, `CYLAppDelegate.swift`).
- Privacy manifest: no tracking, no collected data types, no required-reason APIs. License: MIT; `THIRD-PARTY-NOTICES.md` names only
  UICollectionViewLeftAlignedLayout (lead L1). Root and `Resources/License/` copies are byte-identical.
- No `.h` / `.m` file is left under `CollectionViewClassifyMenu/`; the Objective-C tests at the repository root reach private state
  through KVC and `@objc(...)` names.

## Model and style (TagList/, Other/Tool/)
- CYLTag: final class with per-tag look overrides. Badges changed: the tag no longer draws its own badge image. `badgeValue`
  (nil none, "" dot, text), `badgeAttributes` (CYLBadgeAttributeKey keys) and `keepsImageSize` go through the data source (`menuBadgeValueForItem`,
  `menuBadgeAttributesForItem`, `menuBadgeAccessibilityLabelForItem`, `menuKeepsImageSizeForItem`); `badgeText`/`badgeColor` stay as a
  shorthand mapped onto them. `CYLTag.badgeImage`, `badgeDotImage` and `cylIsBadgeImage` are gone, and so are `CYLTagButton.badgeLabel` and
  `badgeColor`: the badge is CYLBadge's, drawn on the base class's `badgeAnchorView` (API removal for integrators). CYLTagDataSource
  (one section) caches per-tag styles by ObjectIdentifier so an unchanged tag returns the same style object.
- CYLTagAppearance: colors are null_resettable with explicit* / is*Set accessors. Built-in and explicit values differ:
  only an EXPLICIT border is drawn under Liquid Glass, and only an explicit background tints glass. iconColor follows
  textColor when unset.
- CYLMenuStyle (copying; copy() lists every property; new: `badgePlacement` topTrailing/inline, `animationContentMode`,
  `resolvedAnimationSize`, `isHeaderHeightSet`; `headerMaxLines` now defaults to unlimited, `headerFontSize` 17): presets tagCloud, tagContainer, gridStyle, wordPicker,
  classifyMenuTag, filterTag, sectionTitle. Default sectionStyle is .insetGrouped (a card); those tag presets use .plain.
  *WasSet flags decide resolved colors. CYLTintContrast threshold 0.179. CYLSectionStyleMetrics: corner 10, padding 12,
  separator 0.5, title padding 8, board spacing 4.
- Style objects are copied on set: mutate a copy and assign it again. Per-section and per-item style providers must
  return the same object while unchanged (identity caches use ===).

## CYLTagListView (the real component)
- UICollectionView with CYLTagListLayout: left-aligned layout plus a section card decoration view (glass cards use
  CYLAnimatedItemView).
- One column model: column(atWidth) -> boardColumn -> tagColumn. All widths, rows and fold decisions use tagColumn.
  Rows come from a greedy rows(forWidths:). Header widths use CYLTagListHeaderRoom (spacing 8, fold control cap 0.4 alone
  or 0.3 shared, accessory 0.3, fold margin 6).
- Fold: foldControl.position none / footer / headerTrailing / headerLeading / tail, kept in step with the legacy
  foldStyle. tail is an inline CYLTagFoldCell that takes room from the last visible row. Editing disables folding.
- Selection rules: applySelection / handleTap. Smear selection uses a pan recognizer with a delegate.
- Editing: add-item view with keyboard inset, rename (own editor possible through renameRequestHandler), saves to the
  cache and reports edits.
- Reorder: movingItem + measuredIndexPath during the drag. canReorderItem is only canReorder; UIKit enforces
  collectionView(_:canMoveItemAt:) -> canMoveItem (excludes create item and non-editable sections).
- Long-press callout lives in the window; dismissed by observing scrolling (KVO) and by a window tap.
- loadSections / loadItems follow one of 3 load policies (cache and remote order).

## CYLTagButton
Every icon + title view is CYLTagButton, a subclass of CYLTabBarController's CYLAnimatedItemView (import chosen by
canImport: CYLAnimatedItemViews / CYLAnimatedItem / CYLTabBarController). Colors go through the item's precedence chain
(setSubclassTitleColor, setSubclassIconColor, applyTitleTintColor, applyIconTintColor, CYLAnimatedItemColorRole roles
for the delete indicator and editing icons). Editing icons are a lazy stack: square.and.pencil + xmark.
Animation and icon + title bugs are fixed upstream in the animated item, not here.

## Configuration, cache, long press
- CYLTagListView(configuration:) and (configurationFile:): JSON and plist natively; other formats through
  CYLTabBarController's parser, found at run time by NSClassFromString. CYLConfigurationValue does the parsing;
  CYLTagListConfigurationSource caches section and item styles.
- CYLTagListStore: SQLite by default (Application Support/CollectionViewClassifyMenu/tags.sqlite), UserDefaults, or a
  JSON file. Titles by section; items in a companion key "<section>#items" with the U+001F separator.
- CYLTagLongPressAction: reorder / report / callout / none / handler / first; default first([reorder, report]).

## Image tags, legacy views, strings
- CYLImageTagGroupView: up to 6 tags around a dot, 11 directions; geometry from TagViewGroup (Apache 2.0);
  CADisplayLink animations; the dot is an accessibility element with move actions. CYLImageTagView pushes overlapping
  groups apart with displayOffset.
- CYLClassifyMenuViewController, CYLMultipleFilterController (side panel with blur, exclusive-item rules, prefetching
  off because of issue #1) and TagCollectionView's CYLTagView keep Objective-C names and NSArray state because the
  Objective-C root tests read them through KVC. Do not rename those privates.
- Core strings: CYLMenuLocalizedString over CYLClassifyMenuResources.bundle (en, zh-Hans, zh-Hant). Each example has
  its own lookup; keys are Chinese source text.
- Demo-only files in the core folder (excluded from the package by name): CYLDemoDataSource,
  CYLFilterDemoViewController, CYLMainViewController, CYLAppDelegate, CYLDemoLocalization, CYLDBManager.

## What changed since 03707ba2 (read from the diff)
- Icon playback (issue #9): `CYLTagButton.pausesAnimationWhileScrolling` (default true) and `CYLTagListView.pausesAnimationsWhileScrolling`
  pause a playing icon while the nearest enabled scroll view is dragged or decelerates, using CYLDeallocBlockExecutor's scroll events
  (`CYLTagButton+ScrollPause.swift`). The app's own `pauseAnimation()` is remembered (`cylPausedByApp`) and survives scrolls.
  `CYLTagListView.playsAnimationsOnDisplay` and a remembered `playAllAnimations()` start icons when a cell is bound (`cylAnimationRunning`
  stops a double start). Scroll moments start when the list or menu creates its scroll view (`cylStartScrollMoments(for:)`).
- Animation display mode: `CYLTagAnimationContentModeProviding.tagItemAnimationViewContentMode()`; order: the tag's own
  `style.animationContentMode`, the nearest host in the responder chain, the tab bar controller's `tabBarItemAnimationViewContentMode()`
  (read by selector), aspect fit. Config key `animationContentMode` takes names only. Without the engine the code is a no-op.
- Animated icons default to the tag's inner height (`resolvedAnimationSize`) beside the title.
- Row alignment: `CYLTagListView.maxItemHeight` (config key `maxItemHeight`); every tag of a row gets the row's tallest height; the inline
  (tail) fold cell counts as a tag of its row (`displayedLayout`). `bottomOverlayInset` adds a bottom content inset for a host overlay.
- List title: `titleIsBoardHeader` / `titleBottomInset(forWidth:)` bring the board as close to the title as to a section header.
- Right-to-left: tags without edit icons mirror their content (`mirrorsContent`).
- Classify menu (`CYLClassifyMenuViewController`): the collection view is a window onto the visible part of the content (cells are reused,
  `updateCollectionWindow`), measured widths and heights are cached per data source, the accessibility focus scrolls the menu only when a tag
  is not fully on screen, badges and `CYLIndexPathButton.spokenBadge` are carried through its item dictionaries. `CYLMultipleFilterController`
  measures each title once and clears on text size or Bold Text changes (`titleMeasurementCount` read through KVC by tests).
- `CYLMenuResources.image(named:)` returns template images (one cached instance each) for `cyl_fold_chevron`, `cyl_more`, `cyl_tag_plus`,
  because the folder bundle carries no rendering intent.
- `CYLMenuFoldControl` doc: an expanded `.titleAndIcon` control shows only the (turned) icon.

## Leads (all unverified; each needs a check in the current code)
- L1: `THIRD-PARTY-NOTICES.md` lists only UICollectionViewLeftAlignedLayout, but `CYLImageTagGroupView.swift:5` says its geometry follows
  shellljx/TagViewGroup (Apache License 2.0); an Apache attribution may be missing from the shipped notices.
- L2: the podspec resource bundle and the package's `.process` rule take the whole `Class/Other/Symtem/Images.xcassets`, which also holds
  the demo's `AppIcon.appiconset` (128 KB) and `LaunchImage.launchimage` (4.6 MB); whether actool keeps them in a library's `Assets.car` was not checked.
- L3: `Package.swift:7-8` still says TagCollectionView's CYLTagView is CocoaPods only, but the podspec no longer ships TagCollectionView.
- L4: the podspec takes `CYLAnimatedItem` without a version while the package asks `from: "1.100.2"`; the two can resolve different versions.
- L5: `Info.plist:25` requires the `armv7` device capability for the demo app on an iOS 15 target (low confidence it matters).
- L6: key `CYLTagBadgeDot` is in all three strings files but no core source reads it any more (checked by a script over `Class/**/*.swift`).
- L7: `SWIFT_VERSION = 5.0` in the Xcode project against `swift_version = '5.9'` in the podspec (the demo and the pod build with different settings).

## Not read
- `CYLTagButton.swift` (1390 lines), `CYLTagListView.swift` (4304 lines), `CYLTagListView+CYLConfiguration.swift`, `CYLMenuStyle.swift`,
  `CYLImageTagGroupView.swift`: read by diff against 03707ba2 and by declaration scan, not every line. Images, XIB layouts and launch
  assets were listed, not opened. Nothing was built or run.
