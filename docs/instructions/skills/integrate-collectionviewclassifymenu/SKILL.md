---
name: integrate-collectionviewclassifymenu
description: Integrate CollectionViewClassifyMenu (the iOS tag list and classify/filter menu, CYLTagListView) into an app that also uses CYLTabBarController, CYLSearchViewController or CYLTableViewPlaceHolder. Use when adding the library through Swift Package Manager or CocoaPods, wiring its data source, putting it on a tab bar page or under a search bar, or fixing a version or package-identity conflict between these four libraries. Also covers the H5 (web page) tag list, the `<cyl-tag-list>` web component: use it when a web page or the pages of a web view need iOS-style tag buttons or links, when copying `cyl-tag-list.js` into a page server, or when wiring its `cyltagclick` event (section 8a).
---

# Integrating CollectionViewClassifyMenu (CVCM)

For third-party developers and their coding agents. Everything below was taken from this repository's own sources,
its Example apps and its documents, and the dependency graph was resolved with SwiftPM 6.2.1 on Linux on 2026-12-12 (manifests only:
nothing was compiled, UIKit needs macOS; API calls were read from the released sources); anything not verified is marked **UNVERIFIED**.
Summary: this file teaches third parties how to add this library (the tag list `CYLTagListView`, the classify / filter
menus) to an app that also uses CYLTabBarController, CYLSearchViewController and CYLTableViewPlaceHolder: how to depend
on it, how to write the data source, how to put it on a tab page and under a search bar, and how to avoid version and
package-identity conflicts between the four libraries. For web pages (H5) see section 8a: how to get `cyl-tag-list.js`,
serve it from the page server, change the page, and respond to `cyltagclick` (the method is taken from
CYLWebViewController's demo page). Anything not verified is marked **UNVERIFIED**.

## 1. What you get

- iOS 15.0+, Swift package product `CollectionViewClassifyMenu` (Swift tools 6.1 = Xcode 16.3 or later; the sources build in Swift 5 language mode).
- `CYLTagListView` (composable, sectioned tag list: fold control, long-press callout, badges, animated icons),
  `CYLClassifyMenuViewController` (collapsible single-choice menu), the multiple-choice filter controller.
- No business data inside: the host owns the data (`CYLMenuDataSource`) and decides whether to persist selections.
- Resources (strings, images, XIBs, privacy manifest, license) ship in the package; the library finds them itself
  (`Bundle.module`, the CocoaPods bundle `CYLClassifyMenuResources`). Nothing to copy.
- The library links no animation engine. Tags with an animated icon (Lottie, PAG, Rive, SVGA, GIF) show their static
  image until the app adds an engine through CYLTabBarController (section 4).
- A web page (H5) does not use the Swift package at all: it uses one JavaScript file, the `<cyl-tag-list>` web component with the same Liquid Glass look (section 8a).

## 1a. Versions checked on 2026-12-12 (newest tag of each SwiftPM mirror)

| Package (mirror URL `https://github.com/ChenYilong/<name>.git`) | Newest tag | Notes |
|:---|:---|:---|
| `CollectionViewClassifyMenu-Swift` | 1.0.5 | this library; the podspec on master says 1.0.6, not tagged yet |
| `CYLTabBarController-Swift` | 1.101.2 | 1.101.1 renamed packages on Android, Flutter, npm, mini program, HarmonyOS; the iOS CocoaPods and SwiftPM names did not change |
| `CYLSearchViewController-Swift` | 0.1.4 | depends on the other three mirrors below |
| `CYLTableViewPlaceHolder-Swift` | 2.0.3 | product `CYLTableViewPlaceHolder` |
| `CYLDeallocBlockExecutor-Swift` | 1.5.2 (resolved) | shared by all of them |

A fresh `swift package resolve` of one app that depends on the four libraries (section 2) resolved CollectionViewClassifyMenu-Swift 1.0.5,
CYLTabBarController-Swift 1.101.2, CYLSearchViewController-Swift 0.1.4, CYLTableViewPlaceHolder-Swift 2.0.3, CYLDeallocBlockExecutor-Swift 1.5.2
and lottie-spm 4.6.1, with no conflict. Tags move: run `git ls-remote --tags <url>` and use the newest.

## 2. Add it to the app

SwiftPM (preferred). Use the source mirror, never the main repository URL (the main one is about 265 MB, the mirror about 5 MB):

```swift
dependencies: [
    .package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", from: "1.0.5")
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift")
    ])
]
```

In Xcode: File > Add Package Dependencies…, the mirror URL, then add the `CollectionViewClassifyMenu` product to the app target.
`import CollectionViewClassifyMenu`.

CocoaPods (existing users; the project's own examples no longer use it, and `Example/Podfile` was deleted): `pod 'CollectionViewClassifyMenu'`.
The pod depends on the `CYLAnimatedItem` pod, which is not in a CocoaPods release yet, so take CYLTabBarController from git for
`CYLAnimatedItem`, `CYLUtils` and `CYLBadge` with a `:git => 'https://github.com/ChenYilong/CYLTabBarController.git'` line. Use the same tag or commit
for every one of those pods, and the same one in every library that pins it. The newest tag is in section 4 (1.101.2 at the time of writing; check the tags).

## 3. Wire the data (the same for every host screen)

Implement `CYLMenuDataSource` in the host, keep a strong reference to it (the list holds data source and delegate weakly),
set it on the list, call `reloadMenuData()` after the data changes. Required: `numberOfSectionsInMenu()`,
`menuNumberOfItems(inSection:)`, `menuTitle(forSection:)`, `menuTitleForItem(at:)`. Optional (see [Example/CYLMenuExample/CYLExampleMenuSource.swift](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/Example/CYLMenuExample/CYLExampleMenuSource.swift)):
`menuImageForItem(at:)`, `menuSelectedImageForItem(at:)`, `menuAnimationURLForItem(at:)`, `menuImage(forSection:)`,
`menuAccessoryView(forSection:)`, `menuItemIsEnabled(at:)`, `menuItemIsExclusive(at:)`.

```swift
let list = CYLTagListView()
list.style = CYLMenuStyle()          // title attributes, appearance, itemHeight, spacing, sectionStyle, backgroundStyle…
list.selectionMode = .none           // a tap only reports; see the options in CYLTagListView
list.menuDataSource = source         // host-owned, retained by the host
list.menuDelegate = self             // CYLMenuDelegate: menu(_:didSelectItemAt:)
list.reloadMenuData()
```

For the menu controller: `CYLClassifyMenuViewController` with `menuDataSource`, `menuDelegate`, `defaultVisibleRows`, then present it
or add it as a child view controller. Highlight a chosen tag with `selectedIndexPath` from `menu(_:didSelectItemAt:)`.

Language: strings follow the system language; an app with its own language switch sets `CYLMenuResources.preferredLanguage = "en"`
before the first screen. Every control the host adds needs a localized accessibility label (the library's own views have them).

## 3b. Changed API to know about (checked against the source on 2026-12-17)

- Badges: the data source method is `menuBadgeValueForItem(at:)` (`CYLMenuDataSource.swift:79`, optional); placement is `CYLMenuStyle.badgePlacement` (default `.topTrailing`). Code written for the older `badgeLabel`, `badgeColor` or `CYLTag.badgeImage` must move to these.
- Layout: `CYLTagListView.bottomOverlayInset` and `maxItemHeight`; `CYLMenuStyle.animationContentMode` (a `UIView.ContentMode?`).
- `CYLMenuStyle.headerMaxLines` defaults to `.unlimited`: a long section header grows instead of cutting at two lines.
- `setSelectedIndexPaths` on `CYLMultipleFilterController` raises `NSInvalidArgumentException` for an index outside the menu or conflicting exclusive items; Swift cannot catch it, so validate first.


## 4. With CYLTabBarController (tab bar)

- **One dependency for both.** CVCM depends on the tab bar's source mirror `https://github.com/ChenYilong/CYLTabBarController-Swift.git`
  (`from: "1.100.2"`, `traits: []`, product `CYLAnimatedItem`; the app's own requirement can be newer, e.g. `from: "1.101.2"`). If the app uses the tab bar itself, depend on the **same mirror URL**
  with a **version** requirement, never on the main CYLTabBarController repository or a revision: SwiftPM then reports
  `required using a stable-version but depends on an unstable-version package`.
- **Engines are the app's choice**, through traits on that same dependency and the `CYLTabBarController` product
  (`CYLAnimatedItem` alone has no engine, Lottie and GIF included). The mirror 1.101.2 declares the traits `Lottie` (default),
  `Rive`, `PAG` and `SVGA`. Writing `traits:` replaces the default. Engine packages it uses: lottie-spm (`from: "4.5.1"`),
  rive-ios (`from: "6.29.0"`), pag-ios (`from: "4.5.106"`, a large clone), SVGAPlayer-Lite (`from: "1.0.8"`).
  **Verified 2026-12-12 (SwiftPM 6.2.1):** with `traits: ["Lottie", "Rive", "PAG", "SVGA"]` the graph fails with
  `exhausted attempts ... pag-ios, rive-ios, svgaplayer-lite` unless the app also lists those packages as its **own direct dependencies**
  (then it resolves: rive-ios 6.32.0, pag-ios 4.5.106, SVGAPlayer-Lite 1.0.8); the `Lottie` trait alone resolved without a direct dependency.
  Newer SwiftPM (6.3+) is **UNVERIFIED** here. Before Swift 6.3, `traits: []` still downloads engine packages.
  [Example/CYLMenuExampleDependencies/Package.swift](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/Example/CYLMenuExampleDependencies/Package.swift) shows the pattern.
- **Putting a list on a tab page** ([Example/CYLMenuExample/CYLSearchCategoryViewController.swift](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/Example/CYLMenuExample/CYLSearchCategoryViewController.swift)): create one `CYLTagListView` per page
  view controller, pin it to `view.safeAreaLayoutGuide`, and give `CYLTabBarController(viewControllers:tabBarItemsAttributes:imageInsets:titlePositionAdjustment:styleType:context:)`
  the pages (the short form `CYLTabBarController(viewControllers:tabBarItemsAttributes:)` also exists; `CYLTabBarStyleType` has `.default`, `.system`, `.flatDesign`, `.liquidGlass`). A nested tab bar needs its own `context` string. Checked in the released mirror 1.101.2.
- Rules the examples follow: the tab bar is at the bottom, also when nested; a pushed screen sets `hidesBottomBarWhenPushed = true`;
  set `navigationItem.title`, not the tab root's `title` (it replaces the item's title). A page under the floating bar runs full
  screen: give the list `bottomOverlayInset` for the area the bar covers instead of a fixed number or a spacer.
- Style: one `CYLTabBarStyleType` switch (Liquid Glass first, flat design) is read when the bar is built; a switch builds a new bar.

## 5. With CYLSearchViewController (search bar)

- Dependency: `.package(url: "https://github.com/ChenYilong/CYLSearchViewController-Swift.git", from: "0.1.4")`, product `CYLSearchViewController`.
  Its manifest (0.1.4) depends on the CVCM mirror (`from: "1.0.1"`), the tab bar mirror (`from: "1.100.2", traits: []`),
  CYLTableViewPlaceHolder-Swift (`from: "2.0.0"`) and CYLDeallocBlockExecutor-Swift (`from: "1.4.0"`), all by URL, so one
  `CYLSearchViewController` brings the other four. Your app must reach CVCM through the mirror URL too (section 2). Depending on
  the main repository URL or a different path gives a package-identity conflict ("Conflicting identity"). In this repository's own
  examples the clash is solved with a local root package named like the mirror (`scripts/spm-build.sh` in https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/scripts/spm-build.sh, step `override`); a third-party
  app does not need that, it only uses the mirror URL.
- Use `CYLSearchBarView` (`import CYLSearchViewController`): `searchBar.delegate = self` (`CYLSearchBarViewDelegate`, e.g.
  `searchBarViewSearchButtonClicked(_:)`), `placeholder`, `text`, `contentInsets`, `fieldHeight`, `fieldCornerRadius`, `trailingAccessoryViews`.
- Search bar and tag lists (`CYLSearchCategoryViewController`): put the bar in `navigationItem.titleView` (frame height 44,
  `contentInsets` top/bottom 4) and remove `.top` from `edgesForExtendedLayout`; a tap on a tag writes `source.item(at:).title` into
  `searchBar.text` from `menu(_:didSelectItemAt:)`. Change `searchBar.placeholder` when the category changes.
- **How CYLSearchViewController itself uses this library** (its 0.1.4 sources): the suggestion tags are a
  `CYLTagListView(foldControl: CYLMenuFoldControl(position: .tail, content: .icon))`, exposed as `CYLSearchView.suggestionsTagView` so the host
  can style it (`style`, spacing, rows, colours) and give it a data source; the header's refresh icon changes a copy of the style
  (`list.style.copy() as! CYLMenuStyle`) and sets it back. Reuse that pattern instead of building a second tag list next to the search bar.
- A search bar never covers a view (not the list, not a sibling, at every Dynamic Type size). Lay it out against the safe area beside
  the content.

## 6. With CYLTableViewPlaceHolder (empty-state placeholders)

- Dependency (verified to resolve with the other three, section 1a):
  `.package(url: "https://github.com/ChenYilong/CYLTableViewPlaceHolder-Swift.git", from: "2.0.3")`, product `CYLTableViewPlaceHolder`.
  `CYLSearchViewController-Swift` already depends on it, so an app that uses the search bar gets it without a line of its own; add the line
  only to call its API directly. It forwards the traits `Lottie`, `Rive`, `PAG` and `SVGA` to the tab bar mirror (its manifest asks the
  mirror for `from: "1.100.6"`), so choose engines once, in the app's own dependency on the tab bar (section 4), and give the placeholder
  the same trait names if the app depends on it directly.
- The rule is the same as in section 4: one CYLTabBarController URL (the mirror) and one revision for all of them.
- CYLTableViewPlaceHolder's HarmonyOS part vendors this library's `classifymenu` module (its sync script is
  `sync-harmonyos-classifymenu.sh` in that repository) and its example uses the tag list with `titleMaxLines` 3.
- **Using it** (from the released 2.0.3 sources and its consumer CYLSearchViewController 0.1.4; this repository calls none of it):
  - A table or collection view: `tableView.cylPlaceholderViewBlock { table in <UIView> }` (Objective-C `cyl_placeholderViewBlock:`; collection
    views have the same call). The block's view shows whenever a reload or update leaves no rows and goes away when content returns; pass `nil` to turn it off;
    the block must not retain the table or its owner strongly. `cylReloadData()` (`cyl_reloadData`) is the older call: it reloads and checks for emptiness.
  - The view: `CYLPlaceholderStackView(scenario: .noSearchResults, actions: nil)` (other scenarios are in `CYLPlaceholderScenarioCatalog`), or
    `CYLPlaceholderStackView(components:actions:)` for your own icon, title, hint and button.
  - **An empty tag list is not a table**, so the automatic call does not apply. Do what CYLSearchViewController does with its empty view: keep one
    `CYLPlaceholderStackView`, add it above the list when `numberOfSectionsInMenu()` is 0 (`isHidden = false`), hide it when data arrives, then `reloadMenuData()`.
  - Not run here (UIKit): the calls are checked against the sources, not by a build.

## 7. Checklist before you ship

1. One URL and one version rule for CYLTabBarController (mirror, `from:`), CYLDeallocBlockExecutor and CVCM across all four libraries; a clean resolve.
2. Xcode 16.3+ (Swift 6.1) resolves. Leaving unused engine packages out of the download needs Swift 6.3+ (Xcode 27): a cold `swift package resolve` of the current pin with Swift 6.2.1 and `traits: []` fetched lottie-spm (93 MB), the CI runner with 6.3.3 did not (reviewer measurement of 2026-12-17; an older measurement on mirror 1.100.1 saw 6.2.1 prune, see `docs/swift-package-manager.md`). Check with `du -sk .build/repositories/*` (no `lottie-spm` or `rive-ios` means they were skipped).
3. The host keeps the data source alive; `reloadMenuData()` after every data change.
4. Animated icons: the engine traits and direct engine dependencies are in; otherwise static images show (not a bug).
5. Tab bar at the bottom, `hidesBottomBarWhenPushed` on pushed screens, `bottomOverlayInset` on full-screen pages.
6. Search bar covers nothing; accessibility labels and localized strings on everything the host adds.
7. Do not reach into the library's resource bundle by path; use the public API.
8. A web page (H5) instead of an app: the checklist at the end of section 8a.

## Continued in other files

Read the file that covers your task; the sections were moved there word for word.

- [docs/instructions/skills/integrate-collectionviewclassifymenu.md](../../../docs/instructions/skills/integrate-collectionviewclassifymenu.md): 8. Other platforms, and web pages (H5); 9. Where to look
