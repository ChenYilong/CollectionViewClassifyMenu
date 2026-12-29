# Examples and tests (iOS)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified. Nothing was built, run or tested; every statement below
comes from reading the files named. Per-file detail of the older commit is in `api-reference/*-examples.md` and `*-tests.md`
(they describe commit 03707ba2 and were not rewritten in this pass).

Reading coverage: all app sources of `Example-Shared/`, `Example-SPM/`, the integration-relevant sources of `Example/` and
`Example-Swift/` (app delegates, appearance, menu source, review, search, linkage, discover, tag editor, store, fold styles
head, animation and cloud demos) were read in full or in their wiring parts; the demo screens `CYLTagStyleDemoViewController`,
`CYLTagContainerSample`, `CYLTagCloudSample`, `CYLImageTagSample`, `CYLManyTags*`, `CYLQueryScenarios*`, `CYLExampleDatabase`
and `CYLReviewStore` were read as outlines (types, functions, header comments). The 40 test files of `Example/CYLMenuExampleTests`,
`Example-Swift/CYLTagEditorExampleTests` and the root test files were read as outlines plus the support code and
selected tests; assertion bodies of most tests were not read.

## 1. The four iOS projects and how each adds the library

| Project | Dependency set-up (verified in `project.pbxproj` and `Package.swift`) |
|:---|:---|
| `CollectionViewClassifyMenu.xcodeproj` (demo app `CYLClassifyMenuDemo`, tests `CollectionViewClassifyMenuTests`) | local package `.` (repository root) and local package `Example-Shared/CYLExampleDependencies` (product `CYLExampleTabBar`, mirror `CYLTabBarController-Swift` `from: "1.100.2"`, default trait Lottie) |
| `Example-Swift/CYLTagEditorExample.xcodeproj` | local `..` and `../Example-Shared/CYLExampleDependencies` (same as above) |
| `Example-SPM/CYLSPMExample.xcodeproj` | local `..` and `Example-SPM/CYLSPMExampleDependencies` (product `CYLSPMExampleTabBar`, mirror `from: "1.100.2"`, `traits: []`, so no animation engine is downloaded) |
| `Example/CYLMenuExample.xcodeproj` | local `../.example-packages/CollectionViewClassifyMenu-Swift` (a symlink to the repository root, same package identity as the mirror) and `Example/CYLMenuExampleDependencies` (product `CYLMenuExampleKit`) |

- All four: `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, `objectVersion = 46`, `compatibilityVersion = "Xcode 3.2"`, no Podfile, no workspace
  (`git ls-files` lists none for these projects; only the Flutter and React Native examples keep a workspace or Podfile).
- `Example/CYLMenuExampleDependencies/Package.swift` (tools 6.1): the library mirror `CollectionViewClassifyMenu-Swift`
  `from: "1.0.1"`, `CYLTabBarController-Swift` `from: "1.101.2"` with traits `Lottie, Rive, PAG, SVGA`,
  `CYLSearchViewController-Swift` `from: "0.1.0"`, and the engines as direct dependencies (lottie-spm 4.5.1, rive-ios 6.29.0,
  pag-ios 4.5.106, SVGAPlayer-Lite 1.0.8) because a package reached only through a trait did not resolve. The comments say the
  direct engine dependencies are to go once the mirror resolves its trait dependencies. `CYLMenuExampleKit.swift` re-exports
  `CollectionViewClassifyMenu`, `CYLTabBarController`, `CYLSearchViewController`. The root `Package.swift` pins the tab bar mirror
  at `from: "1.100.2"`; the Example pins `1.101.2`.
- The local package link means the examples build the checkout's library, not the released mirror.

## 2. Integration patterns an app can copy (all read in code)

Data source and tag list (Swift):
- `CYLMenuDataSource` is an Objective-C-visible protocol; required members seen in use: `numberOfSectionsInMenu`,
  `menuNumberOfItems(inSection:)`, `menuTitle(forSection:)`, `menuTitleForItem(at:)`. Optional: `menuImageForItem`,
  `menuSelectedImageForItem`, `menuAnimationURLForItem`, `menuImage(forSection:)`, `menuAccessoryView(forSection:)`,
  `menuItemIsEnabled`, `menuItemIsExclusive`, `menuItemType(at:)` (`.create`/`.tag`), `menuItemIsSelectable`,
  `menuMoveItem(at:to:)`, `menuBadgeValueForItem`, `menuAccessibilityHintForItem`, `menuShowsMoreButton(inSection:)`,
  `menuAccessibilityLabelForMoreButton(inSection:)`, `menuSubtitleForItem`. The list holds its data source weakly: the caller
  keeps it (stated in `CYLMenuExampleTestCase.showTagList`; `CYLSearchCategoryViewController.menuSources` keeps one per list).
- A host-owned source from plain arrays: `Example/CYLMenuExample/CYLExampleMenuSource.swift` (`@objcMembers` classes).
- A minimal list: `CYLTagListView(foldControl: nil, title:)`, `menuDataSource`, `reloadMenuData()`; or from a ready `CYLTagDataSource(tags:)` of
  `CYLTag(identifier:title:)` (`Example-SPM/CYLSPMExample/CYLSPMExampleTagListViewController.swift`).
- Folded multi-select filter (scenario 1): `CYLTagListView(foldControl: CYLMenuFoldControl(position: .tail, content: .icon))`,
  `selectionMode = .multiple`, `showsSectionHeaders = false`, `defaultVisibleRows = 2`, `isScrollEnabled = false`,
  `menuDelegate`, `selectedIndexPaths`, `setExpanded(_:forSection:animated:)`, `numberOfVisibleItems(inSection:)`,
  `heightThatFitsWidth(_:)` with a height constraint updated from `viewDidLayoutSubviews` and
  `menu(_:didChangeContentHeight:)`. Exclusive "all" item via `menuItemIsExclusive`; empty selection falls back to it in
  `menu(_:didChangeSelectedItems:)`.
- Preview without selection: `selectionMode = .none`, `foldStyle = .truncate` (`CYLProductViewController`).
- Style: `CYLMenuStyle` with `setTitleTextAttributes(_:for:)`, `normalAppearance/selectedAppearance/disabledAppearance`
  (`cornerRadius`, `margin`, `borderWidth`, `backgroundColor`, `borderColor`), `imageSize`, `imageTitleSpacing`, `itemHeight`,
  `interitemSpacing`, `lineSpacing`, `sectionInsets`, `headerHeight/Font/TextColor/HorizontalInset`, `foldControlColor`,
  `backgroundStyle = .liquidGlass`, `sectionBackgroundStyle`, `sectionStyle = .plain`. `CYLMenuStyle.gridStyle(itemsPerRow:)`
  and `CYLMenuStyle.wordPicker()` are the ready styles. The default `sectionStyle` is the card; the examples that draw their own
  page set `.plain` (comment: "the flat list, not the default section card").
- Other list APIs used: `addTags(withTitles:)`, `addTag(_:)`, `tagClickHandler`, `tagDeleteHandler`, `tagContentInsets`,
  `CYLTagListView(configuration:)` (dictionary keys `CYLTagListKey`, `CYLMenuStyleKey`, `CYLTagItemKey`, `CYLTagSectionKey`,
  `CYLTagAppearanceKey`), `CYLTagListView(configurationFile:)` (JSON, plist, YAML, XML; YAML and XML parsed by CYLTabBarController),
  `playAllAnimations()`, `animationSpeed`, `animationLoops`, `scroll(toSection:animated:)`, `allowsReordering`,
  `allowsEmptySelection`, `allowsSmearSelection`, `setTags(withCharactersOf:)`, `selectedText`, `isSectionExpanded`,
  `selectItem(at:)`, `CYLTagCreateCell.title(forName:)`.
- Classify menu controller: subclass `CYLClassifyMenuViewController`, set `menuDataSource`, `menuDelegate`, `defaultVisibleRows`,
  `menuHeaderView`, `menuFooterView` before `super.viewDidLoad()`, then `selectedIndexPath`, `updateMenuLayout()`
  (`CYLMenuLinkageViewController`). Multiple filter: `CYLMultipleFilterController` with `menuDataSource`, `delegate`
  (`CYLFilterControllerDelegate`), `refreshFilterParams()`, `show(in:)`, `selectedIndexPaths()`, `setSelectedIndexPaths(_:)`;
  `CYLFilterParamsTool` for the initial "all" state. Core source (`CYLMultipleFilterController.swift:116`) documents that
  `setSelectedIndexPaths` raises `NSInvalidArgumentException` for an item outside the menu or an exclusive item sharing a section
  with another item; Swift cannot catch it, so the example validates first (`isValidFilterSelection`).
- Create item and reordering (tag editor): `menuItemType(at:)` returns `.create`; `menu(_:didRequestNewItemWithName:at:)`;
  `allowsReordering` set after `reloadMenuData()`; `menuMoveItem(at:to:)`.
- Resources and language: `CYLMenuResources.preferredLanguage`, `bundle`, `imagesBundle`, `availableLanguages`,
  `localizedString(forKey:language:)`, `image(named:)`; `CYLMenuLocalizedString`.
- Companions: `CYLSearchViewController`'s `CYLSearchBarView` (`delegate`, `placeholder`, `contentInsets`, `textField`, `searchIcon`,
  `fieldBorderColor`, `fieldBorderWidth`), `CYLAnimatedItem` (`CYLAnimationKnownTypes()`, `CYLTabBarItemAnimatorRegistry`,
  `cylAnimatedItemCornerRadiusCapsule`).

Tab bar wiring:
- `CYLTabBarController(viewControllers:tabBarItemsAttributes:)` with attribute dictionaries keyed `CYLTabBarItemTitle`,
  `CYLTabBarItemImage`, `CYLTabBarItemSelectedImage` (Example and Example-Swift) or `cylTabBarItemTitle`, `cylTabBarItemImage`,
  `cylTabBarItemSelectedImage` (Example-SPM only); the long initializer adds `imageInsets`, `titlePositionAdjustment`,
  `styleType` (`.liquidGlass`/`.flatDesign`) and `context`.
- Plus button: subclass `CYLPlusButton` implementing `CYLPlusButtonSubclassing` (`plusButton()`, `indexOfPlusButtonInTabBar()`,
  `plusChildViewController()`, `shouldSelectPlusChildViewController()`, `tabBarContext()`, `tabBarItemIdentifier()`), then
  `CYLExamplePlusButton.register()` before building each root tab bar; the context keeps a nested tab bar free of the button.
- The tab bar reads its style when built: the Liquid Glass switch builds a new tab bar and keeps the selected index.
- A nested tab bar: `addChild(tabs)`, add `tabs.view`, `didMove(toParent:)` (`CYLSearchCategoryViewController`); pushed screens set
  `hidesBottomBarWhenPushed`; screens set `navigationItem.title`, not `title`.
- Search bar: `navigationItem.titleView = searchBar` with `edgesForExtendedLayout.remove(.top)`; or a full-screen bar with the
  navigation bar hidden in `viewWillAppear` (`CYLSearchDiscoverViewController`).
- Scene lifecycle: every example has an `@main` delegate plus a `UIWindowSceneDelegate` (comment: apps built with the iOS 27 SDK
  must adopt scenes or UIKit stops them at launch).

## 3. Example app structure (Example/CYLMenuExample)

- Root tabs: reviews (product page), search home, styles (`CYLTagStyleDemoViewController`), animations; the plus button opens
  `CYLQueryScenariosViewController` (review filter on memory/network/database, classify menu + database linkage, search
  discover, database counts).
- Screen switch for scripts: `-CYLExampleScreen <name>[@<lang>]` with names `reviews*`, `many-tags-N`, `many-animation-tags-N`,
  `many-animations-N`, `style-*`, `animations*`, `config`, `reorder`, `container`, `wordPicker`, `search*`, `plus*`; it writes
  `Documents/CYLExampleLayout.txt` after 3 s. `-CYLExampleLanguage <lang>` sets `CYLMenuResources.preferredLanguage`.
- Data: `CYLExampleDatabase` (libsqlite3) fills `reviews`, `review_keywords`, `places` at launch and keeps `selections`;
  `CYLReviewQuery.swift` has memory, simulated network (0.6 s, stale responses dropped) and SQL queries, all ANDed.
- Ports of three Android sample apps: tag cloud (android-tagview), tag container (AndroidTagView), image tag group (TagViewGroup);
  plus the word picker, many-tags performance (issue #9) and many-animations screens.
- Localization: `CYLMenuExample.bundle/<lang>.lproj/Localizable.strings` keyed by the Simplified Chinese text,
  `CYLExampleLocalizedString`. Example-SPM and Example-Swift have the same pattern with their own function; Example-SPM caches the
  chosen `.lproj` after the first call (it does not follow a later language change).
- Shared look: `Example/Shared/CYLExampleAppearance.swift` (used by Example and Example-Swift): switch default on (glass),
  `didChangeNotification`, `CYLExampleBackdropView` palette light `A6FFE7`->`B8B9CA`, dark `00033F`->`005B6B`, waves 8 s and 12 s,
  still when Reduce Motion, `-CYLStill`, `-CYLExampleScreen`, `-CYLTagEditorScreen` or a test run.
- Example-Swift (tag editor): `CYLTagStore`, `CYLTagData` (tags.json per language), the editor sheet with search, create item,
  manage/reorder mode; `CYLFoldStylesViewController` shows 14 code demos of fold control position and content plus four
  configuration files (json, plist, yaml, xml).

## 4. Tests (outline only)

| Group | Files (test counts) |
|:---|:---|
| Example host-app tests | 33 files in `Example/CYLMenuExampleTests` (largest `CYLTagButtonTests` 36, `CYLAnimatedIconTests` 24, `CYLTagListSectionStyleTests` 20); support: `CYLMenuExampleTestCase`, `CYLMenuFixtures`, `CYLTabBarInspecting` |
| Example-Swift | `CYLFoldStylesTests` 4, `CYLTagButtonStaticImageTests` 2, `CYLTagEditorAccessibilityTests` 5, `CYLTagEditorTests` 8, `CYLTagStoreTests` 3; base `CYLTagEditorTestCase` |
| Example-SPM | core images 4, core nibs 3, core strings 4, integration 2, privacy manifest 2 (all through `CYLMenuResources`) |
| Root tests | `CYLClassifyMenuDemoTests` 7, `CYLLargeDataScrollTests` 4 (incl. `CYLAnimatedIconDefaultSizeTests`), `CYLLeftAlignedLayoutSwiftTests` 6, `CYLTagBadgePlacementTests` 8, `CYLCollectionViewClassifyMenuLayoutTests.m` 21, `CYLCollectionViewLeftAlignedLayoutTests.m` 12 |

- Tests run inside windows of the host app (`CYLWindowHosting.makeWindow()` uses the host scene). Language is forced to
  `zh-Hans` in the base cases and restored in `tearDown`.
- `CYLTagListProbe` is the only place that reads core private views by key (`collectionView`, `foldButton`, `titleLabel`, `iconView`).
- `CYLTagListDefaultFramesTests` snapshots frames with `sectionStyle = .plain` at 320 and 390 pt; `CYLAnimatedIconTests` pins
  truck.riv and house.riv by SHA-256 and a byte offset check.
- Root Objective-C tests read `data.json` from the host app bundle and use `CYLMenuKeys`.

## 5. Open leads (unverified)

1. `Example/CYLMenuExample/CYLTagAnimationDemoViewController.swift:32-42,74,91,101,126,141`: comments and shown strings still
   mention CocoaPods (`pod 'CYLAnimatedItem/%@'`, "its subspec is in the Podfile", section titles `pod 'CYLTabBarController/Lottie'`),
   while the example uses SwiftPM since PR #74. The localized string is user-visible.
2. `Example-Swift/CYLTagEditorExample/CYLTagEditorAppDelegate.swift:5` and `CYLTagEditorViewController.swift:6` say "local pod";
   `Example/CYLMenuExampleTests/CYLLocalizationTests.swift:18` mentions CocoaPods; `CYLCollectionViewLeftAlignedLayoutTests.m:371`
   `testThePodShipsAPrivacyManifest`. Stale wording only.
3. `Example-SPM/CYLSPMExample/CYLSPMExampleAppDelegate.swift:36-41` uses `cylTabBarItemTitle` etc. (lower case) while the other
   examples use `CYLTabBarItemTitle`. Both may exist upstream (CYLTabBarController-Swift is not in this repository); not checked.
4. `Example-SPM/CYLSPMExampleDependencies/Package.swift` and `Example-Shared/CYLExampleDependencies/Package.swift` pin the tab bar mirror
   at `from: "1.100.2"` while `Example/CYLMenuExampleDependencies/Package.swift` pins `from: "1.101.2"`; AGENTS.md says the pins move
   together to the newest release tag (1.100.6 is named there as of 2026-12-06). Whether the three pins are meant to differ was not checked.
5. `Example/CYLMenuExample/CYLExampleAppDelegate.swift:72-106`: `launch(in:)` registers an observer with `addObserver(self, ...)`
   every launch and never removes it; harmless for one scene, a duplicate observer if more than one scene were connected.
6. `Example-SPM/CYLSPMExample/CYLSPMExampleLocalization.swift`: the resolved language bundle is cached in a static; a language
   change at run time is not followed (the other examples resolve each call).
7. `CYLMenuLinkageViewController.swift`: `makeHeaderView` uses `UIScreen.main.bounds` (deprecated in the iOS 26 SDK era); layout
   still fixed at creation width. Not checked against warnings.
