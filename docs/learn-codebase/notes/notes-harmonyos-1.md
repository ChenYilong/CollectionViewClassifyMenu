# HarmonyOS port, part 1: modules, build and the library (harmony/classifymenu)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (read, not built or run). Replaces the notes of commit 03707ba2.
Part 2 (example app, tests, scripts, docs): notes-harmonyos-2.md. The copied CYLTabBarController modules: notes-vendored-1.md.
Per-declaration detail: api-reference/harmonyos-library-part1.md to part4.md.

Reading depth: the small files of `classifymenu` were read in full (CYLTag, CYLTagListModel, CYLMenuDataSource head, CYLTagListCache head and
policies, CYLTagListConfiguration keys, CYLTypes, CYLMenuFoldControl constants, CYLTagLongPressAction, view and state headers). The large ones were
read by declaration outline plus selected regions: `CYLTagListState.ets` (178 KB, 4189 lines), `CYLTagButton.ets` (85 KB), `CYLTagListView.ets`
(71 KB), `CYLMenuStyle.ets` (48 KB), `CYLTagListConfiguration.ets` (42 KB), `CYLClassifyMenuViewController.ets` (31 KB),
`CYLImageTagGroupView.ets` (32 KB). Unread in detail: imagetag geometry, `CYLFilterBaseController`, `CYLIndexPathButton`, the media and string resources.

## Project layout (verified from build-profile.json5 and the oh-package files)
- `harmony/build-profile.json5`: product `default` (compatible and target SDK `5.0.0(12)`, runtime HarmonyOS, `useNormalizedOHMUrl`), build modes
  debug / release / `emulatorTest`. Modules: classifymenu, cylbadge, cylutils, cyltabbar, cylanimateditem, cylanimateditem_lottie, _pag, _rive,
  cylanimateditemrive, cyldeallocblockexecutor, entry. Only `entry` has targets: `default` and `emulator`.
- `harmony/oh-package.json5`: devDependency `@ohos/hypium` 1.0.21; `overrides` pins `@tencent/libpag` to 4.4.31 so the HAP carries one libpag.
- Module names (ohpm) differ from folder names: `cyl-collection-view-classify-menu` (classifymenu), `cyl-animated-item`, `cyl-animated-item-lottie`,
  `-pag`, `-rive` (re-exports), `cyl-animated-item-rive-engine` (cylanimateditemrive), `cyl-badge`, `cyl-utils`, `cyl-dealloc-block-executor`,
  `cyl-tab-bar-controller` (cyltabbar). All vendored modules carry version 1.101.2 except the executor (1.4.0).
- Dependency chain (file: links): classifymenu -> cyl-animated-item, cyl-badge, cyl-utils. cyl-animated-item -> cyl-badge, cyl-utils. cyl-badge ->
  cyl-utils. cyl-utils -> cyl-dealloc-block-executor (re-exports it). cyltabbar -> animated item, lottie engine, rive engine, badge, utils, @ohos/lottie,
  @ohos/rive. entry -> classifymenu, cyltabbar, animated item and the three engine modules, @ohos/lottie 2.0.38, @tencent/libpag 4.4.31, @ohos/rive 1.0.4.
  `classifymenu` itself depends on no animation library and not on cyltabbar. `cylliquidglass` (old notes) no longer exists: glass lives in
  `cylanimateditem` (`CYLLiquidGlass`, `CYLAnimatedItemBackgroundModifier`).
- `harmony/cyltabbar.pin` = `1.101.2+pr847 65cb34370d8c...` (the one pin for every vendored module); `scripts/sync-harmony-vendored.sh` copies, `--check`
  compares. Nothing in CI runs `--check` against the real pin; only `scripts/test-sync-harmony-vendored.sh` (stand-in repository) runs in `ios.yml`.
- classifymenu is a HAR (`module.json5` type har, devices phone, tablet, 2in1). `harmony/classifymenu/oh-package.json5`: name
  `cyl-collection-view-classify-menu` 0.1.0, main `Index.ets`.

## Build targets, ABI rules (verified in entry/build-profile.json5 and scripts)
- entry targets: `default` (arm64 libs kept), `ohosTest`, `emulator`. Build option `emulator` sets `nativeLib.filter.excludes ["**/arm64-v8a/*.so"]`.
  `buildModeBinder`: modes debug and release map target `emulator` -> option `emulator`; mode `emulatorTest` maps target `ohosTest` -> option `emulator`.
  Outputs: `entry/build/default/outputs/{default,emulator,ohosTest}/entry-<target>-unsigned.hap`.
- `scripts/build.sh [task]`: `ohpm install`, then `assembleHar` for `classifymenu@default`, then `assembleHap` (all targets, so both HAPs). DEVECO defaults
  to the Windows path when it exists, else the macOS app. `scripts/unit-test.sh`: `hvigorw -p module=entry@default test`, then greps
  `entry/.test/default/intermediates/test/coverage_data/test_result.txt` and requires `Failure: 0, Error: 0`.
- x86_64 emulator: the `emulator` HAP has no `.so`; Rive and PAG items show their still images (`CYLAnimatedItemEngines.isSupportedOnDevice`). The
  vendored component also contains the x86_64 debug engine kit and `tools/cyl_hap_x86_64.py` (see notes-vendored-1.md); `ui-test.sh` does not use it.

## Library structure (harmony/classifymenu/src/main/ets)
Folders: `core/` (value types, data source, style, configuration, cache, strings), `components/` (state model and views), `tagviews/` (tag button, cells),
`classify/` (classify menu and multiple filter), `imagetag/` (tags on a picture). `Index.ets` re-exports the public surface, including the whole of
`TagViewsIndex`, `ClassifyIndex`, `ImageTagIndex` and, from `cyl-animated-item`, `CYLAnimatedItemView`, `CYLAnimatedItemEngines`, `cylIconColorFilter`.
Removed since 03707ba2: `core/CYLTagModel.ets` and `tagviews/CYLTagView.ets` (replaced by `core/CYLTag.ets`, `tagviews/CYLTagButton.ets` and
`CYLTagListCell.ets`); no remaining reference except a test describe-name.

### core/
- `CYLTypes`: UIKit value types in ArkTS (CYLEdgeInsets, CYLSize, CYLPoint, CYLRect, CYLFont, CYLControlState bit flags, CYLColor '#AARRGGBB' strings,
  `CYLImage = ResourceStr | PixelMap`, symbol resources type 40000). Lengths vp, fonts fp.
- `CYLTag` / `CYLTagDataSource`: a tag with title, subtitle (callout text), images, `keepsImageSize`, `animationURL`, enabled / deletable, per-tag style
  and colors, badge fields (`badgeValue`: undefined none, '' a dot, else text; `badgeAttributes` by `CYLBadgeAttributeKey`; `badgeText` + `badgeColor`
  shorthand; `badgeAccessibilityLabel`). `styleBasedOn(baseStyle)` merges the tag's look over the list style; `CYLTagDataSource` is the one-section source
  with a per-tag style cache cleared by `invalidateStyles()`.
- `CYLMenuDataSource` / `CYLMenuDelegate` / `CYLMenuDefaults`: optional-method interfaces (ArkTS has no protocol defaults, `CYLMenuDefaults` gives the iOS
  defaults); `CYLMenuItemType` tag or create.
- `CYLMenuStyle` (48 KB): the whole look. Defaults read: `itemHeight` 30, `interitemSpacing` and `lineSpacing` 10, `sectionInsets` (10,16,10,16),
  `sectionStyle` insetGrouped, `sectionCornerRadius` 10, card padding 12, header separator none (thickness 0.5), header font 17 bold, `backgroundStyle` flat,
  `imageSize` 14x14, `imageTitleSpacing` 4, `badgePlacement` topTrailing, `rowAlignment` leading, `animationSpeed` 1. Enums: image placement, content
  alignment, background style (flat / liquidGlass), row alignment, delete placement, badge placement (topTrailing / inline), section style, header separator,
  layout direction; `CYLTagTitleMaxLines` and `CYLHeaderTitleMaxLines` (single / unlimited). Colors for card, band, separator, grouped background are
  `$r('app.color.cyl_*')` resources; tint luminance threshold 0.179.
- `CYLTagListConfiguration`: key classes (`CYLTagListKey` sections, style, selectionMode, foldStyle, longPressAction, defaultVisibleRows, maxItemHeight,
  selectedItems, foldControl, title..., tags; section, item and style keys including badge, animation, animationOptions, animationRestingProgress,
  keepsImageSize, animationContentMode, headerMaxLines, section/header style keys), `CYLConfigurationValue` readers (strings work for every key; SF Symbol
  names map to system symbols), `CYLMenuConfigurationError`, `cylAddingAnimationOptions` (options in the URL fragment).
- `CYLTagListCache`: `CYLTagListCachePolicy` none / database (`relationalStore`, `tags.db`) / userDefaults (`preferences`) / sandboxFile (JSON); `CYLTagListStore`
  answers from a process-wide memory map until the database has opened, then writes through; items are saved in a companion `<section>#items` key as
  "identifier US title" (US = \u001F). `CYLTagListLoadPolicy` cacheThenNetwork (default) / cacheFirst / networkFirst; `CYLTagListRemoteSource`.
- `CYLMenuResources`: images by name ($r needs literals, so each is listed) and `CYLMenuLocalizedString`; strings in `CYLCoreStrings.ets` are generated by
  `scripts/export-core-strings.py` from `CollectionViewClassifyMenu/Resources/Localization/*.lproj/CYLClassifyMenu.strings` (`--check` for staleness).
  Language order: `preferredLanguage`, system, English.
- `CYLUIContext` (remembers the first view's UIContext for measuring; host tests fall back to display density), `CYLImageOwnSize` (reads an image's own size
  with ImageKit; replaceable in tests), `CYLTagAnimationContentMode` (image fit order: style, host mode, `ImageFit.Contain`; the vendored item draws every
  animation itself so the mode has no visible effect yet, per its own comment), `CYLMenuFoldControl` (position, content, size cap constants 1.3 and 1.65,
  header width fractions 0.4 / 0.3), `CYLMenuGestureState.shared` (containers stop scrolling during a drag or smear), `CYLTagLongPressActions` (reorder,
  callout, report, none, handler; a list takes the first action whose `canBegin` passes), `CYLAccessibilitySelected` (API 13+ modifier; library targets API 12).

### components/
- `CYLTagListState` (the UI-free controller, host tests drive it): data source and delegate, selection (none / single / multiple, exclusive items, smear
  selection for the word picker), fold (header button, footer chevron, inline tail cell, truncate), measuring (`widths`, `rowsFor`, row-aligned heights,
  `layoutSections()` frames, a measured-text cache of up to 50,000 entries keyed by fp scale, font and text), editing (add, rename, delete, drag-reorder,
  cache save and `loadSectionsWithKeys`), long press and callout placement (above or below, clamped to the safe area), RTL (`layoutDirection` mirrors
  header, insets, card and rows), animation playback (`playAllAnimations`, speed, loops, per-item play tokens), bottom overlay inset, config via
  `applyConfiguration`. `canMoveItem` (CYLTagListState.ets:2726) now rejects invalid, inline-fold, create-type and non-editable-section items and
  `canReorderItem` delegates to it (2875). Metric helpers `CYLTagButtonMetrics`, `CYLTagFoldMetrics`, `CYLTagCreateItem` live in this file.
- `CYLTagListView` (@Component): props `configuration` (JSON string, @Watch reload), `animationSpeed`, `animationLoops`, `controller` (`CYLTagListController.
  playAll()`), `layoutDirection` (default from system language), `tagList`, `onTagTap`, `onSelectionChange`. It resolves render items from the state in
  `refresh()`. Many-tag handling (issue #9): only a window of items exists, from one screen above to two below, re-cut when the offset crosses a quarter of
  the height; deferred animation loading while scrolling (4 loads per 32 ms step after the scroll stops); plain cells for tags that draw only title and
  badge. Rive items keep frame-free keys because a key change disposes the view and `@ohos/rive` crashes on dispose. Gestures: `parallelGesture(PanGesture)`
  smear, long press then pan, callout via `bindPopup`; `Scroll` with a `Scroller`, nested scroll SELF_FIRST.
- `CYLTagListModel`: the legacy cross-platform JSON model (`parseConfiguration`, `CYLTagSelection`, `foldedHeight`, `CYLTagListController`).
- `CYLTagAnimatedIcon` wraps the vendored `CYLAnimatedItemView` for the icon slot (ArkTS structs cannot subclass); `CYLAnimationPlayer` / `CYLAnimationSource`
  are the engine-free handle and URL type (`cylAnimationEngine(url)` by extension); `CYLAnimatedItemPlayerAdapter` drives the vendored player.
- `CYLTagListAddItemView` (the add-tag text field model), `CYLTagListSupplementaryView` (header and footer model).

### tagviews/
- `CYLTagButton` (85 KB): icon + title + delete / rename indicators + badge + animated icon; layout is a manual pass (`setBounds`, `intrinsicSize`);
  background through `CYLTagListGlassModifier` (flat or Liquid Glass, tint, pressed tint, elevation shadow); colors resolved with
  `CYLAnimatedItemColorResolver` and lifted against glass by `CYLAnimatedItemContrast` (title 4.5:1, icon 3:1, dark glass only); badge by `CYLBadge`
  (`cylMakeTagBadge`, `CYLTagBadgeMetrics` reserves room; top-trailing or inline). Posts `cyl.tagButton.animationDidLoad` on its `lifecycle`
  (`LifecycleRegistry` from cyl-utils). `CYLTagButtonComponent` draws it, `CYLTagButtonHost` draws it inside an `@ComponentV2` parent.
- `CYLTagListCell` (state + `CYLTagListCellComponent` + `CYLTagListPlainCellComponent` + `CYLTagRipple`), `CYLTagCreateCell`, `CYLTagFoldButton`,
  `CYLTagFoldCell` (accessibility id `CYLTagListFoldControl`), `CYLTagListAccessibility` (stable ids, for example `CYLTagListItem-<section>-<item>`).

### classify/ and imagetag/
- Classify menu: `CYLClassifyMenuViewController` (logic, layout frames, fold, `scrollViewDidScroll`) + `CYLClassifyMenuView` (render);
  `CYLClassifyMenuWindow` is pure window math (half a viewport above and below); `CYLCollectionViewLeftAlignedLayout` (flow layout, frames per section);
  `CYLFilterHeaderView`, `CYLRightImageButton` (the More / collapse button), `CYLIndexPathButton`, `CYLCollectionViewCell`.
- Multiple filter: `CYLFilterBaseController` (a panel sliding in from the leading edge over a blurred, dimmed host, 50 vp visible, Reset and Apply;
  `hideShowingPanelForBackPress`), `CYLMultipleFilterController` (exclusive items select alone; throws on a conflicting selection),
  `CYLFilterCollectionCell`, `CYLFilterParamsTool` (settings dictionary keys).
- `imagetag/`: `CYLImageTagGroupView` (dot, lines, tags, ripple, show / hide animation, taps, long press, drag), `CYLImageTagView` (a picture with groups,
  edit mode), `CYLImageTagModel` (geometry after shellljx/TagViewGroup, Apache-2.0).

## Findings state at this commit (re-checked in the code)
- Earlier finding 11 (canMoveItem has no caller): fixed here, `canReorderItem` calls `canMoveItem`.
- Earlier V1 (pause-while-scrolling turned speed 0 into 1): fixed upstream in the vendored player, which now has a separate `paused` flag
  (CYLAnimatedItemPlayer.ts:67-90, 338-345).
- Still open: stale vendoring comments in `Index.ets:~97` ("vendored at commit 618ac11a") and `components/CYLTagAnimatedIcon.ets:3` ("fe5c3ae"); the pin is
  65cb3437.
