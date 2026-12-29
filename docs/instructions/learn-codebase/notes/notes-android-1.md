# Android (android/)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (read only; nothing was built, run or tested).
Replaces the notes of commit 03707ba2. Per-declaration detail: api-reference/android-library-part1.md to
android-library-part4.md, android-examples-part1.md, android-examples-part2.md, android-tests.md, android-scripts.md
(regenerated for this commit by a pattern-based script; a declaration can be missing or cut to its first line).
Reading depth: every build file, script, manifest, the new library files (CYLCellRecycler, CYLTagScrollPause,
CYLTagIconStills, CYLTagAnimationContentMode, CYLTagRipple) and the head of CYLTagButton were read in full; the large
library files (CYLTagListView 171 KB, CYLTagButton 76 KB, CYLMenuStyle 49 KB, CYLTagListViewConfiguration 53 KB), the
example screens and the tests were read through their declarations, comments and the diff against 03707ba2, not line by
line. Treat claims about their bodies as leads.

## What changed since 03707ba2 (verified by diff and file reads)
- The two translated ports are gone: android/AndroidTagView (co.lujun.androidtagview) and android/android-tagview
  (me.kaede.tagview) no longer exist, nor do their copies in the merged library (co/lujun, me/kaede, CYLTagView.kt), the
  kaede/lujun/tagcollection example packages and the Lujun*/Kaede*/AndroidTagview*/UpstreamPullRequests tests.
  android/ now holds TagViewGroup/, merged/, scripts/, gradle/libs.versions.toml and .gitignore.
- sync_merged_sources.py (android/scripts/sync_merged_sources.py:13-15, SOURCES) copies only TagViewGroup now; --check reports drift.
- Maven coordinates changed: io.github.chenyilong:cyl-collection-view-classify-menu (was com.cyl:classifymenu); version =
  -PclassifymenuVersion, default 0.1.0 (android/merged/library/build.gradle.kts, publication block). The animated item
  dependency is io.github.chenyilong:cyl-animated-item:1.101.1 (was cyltabbarcontroller-animateditem:1.100.0), hard coded in
  build.gradle.kts and read back by scripts/publish-platforms.sh:26 (sed on that line).
- Publishing: maven-publish + signing (in-memory PGP when SIGNING_KEY is set), sources and javadoc jars, full POM (name,
  description, url, developer, scm, MIT and Apache-2.0 licenses), repositories "build" (build/repo, for the React Native and
  Flutter hosts) and "central" (build/central-staging, Central Portal zip by scripts/publish-platforms.sh android).
  publishAnimatedItemToBuildRepository copies cyl-animated-item, cyl-badge and cyl-utils from the pinned CYLTabBarController
  build into build/repo first (a plain task, not Copy, so Gradle does not delete the library's own artifact).
- New android/scripts/check_build_repo.py: every io.github.chenyilong dependency in a POM of build/repo must exist there, and
  the Flutter and React Native example hosts must let JitPack serve com.github.ChenYilong (CYLDeallocBlockExecutor).
- gradle.properties pins CYLTabBarController at cyl.tabbar.commit ca4caa27e03347702916fb1f684b21394d123c52 (comment: newest
  release tag, 1.101.1). settings.gradle.kts sparse-clones it into android/merged/.cyltabbar/<commit> and includeBuild()s
  Example-Android with substitutions cyl-tab-bar-controller, cyl-tab-bar-controller-pages, cyl-animated-item; fallback is
  cyl.tabbar.localPath. FAIL_ON_PROJECT_REPOS; JitPack only for com.github.yyued and com.github.ChenYilong.*.
- Versions (gradle/libs.versions.toml): AGP 8.7.3, Kotlin 2.0.21, appcompat 1.7.0, fragment 1.8.5, material 1.12.0,
  recyclerview 1.3.2, customview 1.1.0, glide 4.16.0, lottie 6.6.2, libpag 4.5.98, rive 10.3.0, svgaplayer 2.6.1,
  robolectric 4.14.1. compileSdk 35, minSdk 23, Java 17. Unit tests: maxHeapSize 2g, includeAndroidResources,
  testOptions.targetSdk 35 (instrumented APK must not target below 24); robolectric.properties sets sdk=23.

## Library (android/merged/library, package com.cyl.classifymenu)
- Mirrors the iOS names. respondsToSelector becomes flags on CYLMenuDataSource (supportsMovingItems(), supportsRenamingItems(),
  decidesDeletableItems()). New default methods on CYLMenuDataSource: menuBadgeValueForItemAtIndexPath,
  menuBadgeAttributesForItemAtIndexPath, menuBadgeAccessibilityLabelForItemAtIndexPath, menuKeepsImageSizeForItemAtIndexPath;
  CYLTag gained badgeValue, badgeAttributes, keepsImageSize.
- CYLTagButton extends CYLAnimatedItemView (module cylanimateditem of CYLTabBarController; the library declares it with api()).
  Animation engines (Lottie, libpag, rive, SVGA) are reached by reflection; the core adds none. imageView/titleLabel alias
  iconView/titleView; deleteIndicatorLabel is the base class's accessoryView; drivesAnimationPlayback = false (the tag plays
  through the engine's player).
- Badges come from CYLTabBarController's com.cyl.tabbar badge API (cylBadge, CYLBadgeAppearance) via CYLBadgeHosting on
  CYLTagListCell; CYLMenuStyle.badgePlacement (TopTrailing or Inline) and CYLTagButton.inlineBadgeSpace lay it out.
- Animated icon display mode: CYLMenuStyle.animationContentMode (ImageView.ScaleType?), configuration key
  animationContentMode ("aspectFit" | "aspectFill" | "scaleToFill"); resolved by CYLTagAnimationContentMode: injected value,
  else the host (CYLTagAnimationContentModeProviding, implemented by CYLTagListView, CYLClassifyMenuViewController,
  CYLMultipleFilterController), else com.cyl.tabbar.CYLTabBarController.tabBarItemAnimationViewContentMode() by reflection,
  else FIT_CENTER. CYLTagAnimationSource wraps CYLAnimatedItemAnimationSource.shared to pass that mode.
- Issue #9 scrolling work (all new): CYLCellRecycler (internal) keeps cells only for frames within one screen above to two
  screens below the visible window, pools by cell type, binary-searches a running-maximum bottoms array; CYLTagListView,
  CYLClassifyMenuViewController and CYLMultipleFilterController compute frames from the model and bind through it.
  CYLTagScrollPause (internal, one per ScrollView, stored in the view's tag R.id.cyl_tag_scroll_pause) pauses animated icons
  during a user scroll (touch ACTION_MOVE plus a scroll change), resumes at IDLE_MS = 120 ms after the end, defers loading of
  animations bound mid-scroll (LOADS_PER_FRAME = 4 per frame afterwards), and runs an idle still fill. It uses
  com.chenyilong.cyldeallocblockexecutor (LifecycleController, LifecycleRegistry), reached through the animated item module;
  callbacks hold the pauser weakly because that library keeps registries in a static map. Opt out: CYLTagButton.
  pausesAnimationWhileScrolling = false or CYLTagListView.pausesAnimationsWhileScrolling = false (default true).
  CYLTagIconStills: 4 MB LruCache of bitmap stills keyed by file/size/state/colour, MAX_STILL_BYTES 512 KB, 2 ms per frame
  capture budget while scrolling, TextureView read-back (PAG, Rive) only when idle, reflection on currentImage/getCurrentImage.
  CYLTagListView.playsAnimationsOnDisplay (default false), hostVisibleRect (a host that scrolls outside the view tree, such as a
  Flutter platform view), playAllAnimations(), bottomOverlayInset, maxItemHeight.
- CYLTagRipple (internal): the ripple of a style (rippleColor, rippleAlpha, rippleDuration), skipped with Reduce Motion.
- CYLMenuStyle additions: HEADER_BOARD_TITLE_PADDING 8, HEADER_BOARD_SPACING 4, badgePlacement, animationContentMode,
  resolvedAnimationSize, headerMaxLines (CYLHeaderTitleMaxLines.UNLIMITED), explicitIconColorForState, default glass tint
  alphas taken from CYLAnimatedItemView. Fold control: CYLMenuFoldControl.isSizeCapped, CYLTagFoldButton
  MAXIMUM_UNCAPPED_FONT_SCALE 1.65 and MAXIMUM_HEADER_WIDTH_FRACTION 0.4.
- Retained from the older notes: lengths are dp, colors ARGB ints, night mode resolved from the Context; CYLTagListView is a
  ViewGroup (title CYLTagButton + ScrollView + content); Android only backdropSource must be set to a non-ancestor view for real
  glass; cells expose TalkBack custom actions; CYLClassifyMenuViewController and CYLFilterBaseController are Fragments;
  CYLTagListStore keeps SQLite with in-memory fallback, SharedPreferences or JSON; configuration parses JSON / plist into
  CYLTagListConfigurationSource. Default look: sectionStyle insetGrouped (rounded card, grouped background), header divider and
  band off (android/merged/README.md documents the migration to plain).
- Resources: strings in src/main/resources/CYLClassifyMenuResources/{en,zh-Hans,zh-Hant}.lproj/CYLClassifyMenu.strings (read
  through CYLMenuResources), res/values (androidtagview_attrs.xml, androidtagview_strings.xml, tagviewgroup_attr.xml, cyl_ids.xml
  with the new cyl_tag_scroll_pause id), core images as a CYLClassifyMenuImages.bundle folder (btn_slide_*, cyl_fold_chevron,
  cyl_more, cyl_tag_plus, home_btn_shrink, tag_btn_background_highlighted) at 1x/2x/3x. META-INF/classifymenu has LICENSE (MIT),
  LICENSE-APACHE-2.0 and NOTICE.
- AndroidManifest of the library is empty; the example adds INTERNET and two exported measuring activities
  (CYLManyTagsActivity, CYLManyAnimationsActivity, extra "repeat").

## TagViewGroup (android/TagViewGroup, namespace com.licrafter.tagview)
API-compatible Kotlin reimplementation of shellljx/TagViewGroup (GPL-3.0 original, no code copied; behavior written after
CYLImageTagGroupView). Library and sample modules, built through android/scripts/gradle.sh TagViewGroup. Its sources are
mirrored into the merged library under com/licrafter/tagview with the R import rewritten.

## Merged example (android/merged/example, mirrors iOS)
MainActivity builds a CYLTabBarController from assets/cyl_merged_tabbar.json (tabs ViewGroup, Classify, Filter, Editor, Menu,
About, plus a raised "New" button) with a page registry (licrafter, about, classify, filter, editor, menu, plus); a "Liquid
Glass" switch in the action bar (CYLExampleLook.glass) and a moving gradient backdrop (CYLExampleBackdrop, STILL_EXTRA
"cylStill" freezes it). Packages: classify/ (ClassifyDemoDataSource, ClassifyMainFragment, ClassifyPlacesDatabase, results view,
FilterDemoFragment), menu/ (MenuFragment navigator; screens for query scenarios, reviews, search, discover, tag animation,
tag cloud, tag style, word picker; new CYLTagSampleScreens with the kaede/AndroidTagView samples re-done on CYLTagListView;
new CYLManyTagsScreen and CYLManyAnimationsScreen for the issue #9 measurements), licrafter/ (TagViewGroup samples),
tageditor/ (TagEditorFragment, TagEditorSupport). The build syncs the iOS example bundles (CYLTagEditorExample.bundle,
CYLMenuExample.bundle), PAG files and Assets.xcassets PNGs into build/generated, fetching PAG files with
scripts/fetch-animation-resources.py when Example-Shared/PAGResources/pag-ios/tab_home.pag is missing; the shared SQLite
database is Example-Shared/Database. Important: ClassifyDemoDataSource.menuTitleForItemAtIndexPath returns the LOCALIZED title;
sourceTitle(indexPath) returns the database title. Query with sourceTitle.

## Tests
library/src/test: 56 Kotlin files with about 400 @Test (Robolectric 4.14.1, sdk 23), e.g. CYLApiParityTest (22),
CYLTagSectionStyleTest (58), CYLTagScrollLoadTest, CYLTagIconStillsTest, CYLTagStillKeyTest, CYLMenuAndFilterReuseTest,
CYLTagListViewTagsTest, CYLTagListViewBadgeTest, CYLTagInlineBadgeTest, CYLTagTitleBoardGapTest. library/src/androidTest: 5
device tests (badge matrix, editing icons, empty section board, title board gap, title fit) with CYLDeviceTestActivity;
example/src/androidTest: AnimationContentModeTest, FullScreenTest, InlineBadgeTest. Neither suite was run in this pass.

## Scripts (android/scripts)
- gradle.sh <TagViewGroup|merged> <tasks>: rsyncs android/ and the shared example folders into a mirror (ANDROID_MIRROR) and
  runs Gradle there (macOS `._*` files break Gradle); JDK 17 from ANDROID_JAVA_HOME or a default folder under the home
  directory, ANDROID_HOME default under the home directory; falls back to a gradle-9.3.1 wrapper dist.
- sync_merged_sources.py, check_build_repo.py (above); android_public_api.py writes docs/android-ios-api.md (score = rows with
  an iOS counterpart / all rows); ios_public_api.py writes the reverse table and no longer reads TagCollectionView;
  api_map_from_kotlin.py adds verified same-name mappings to android/merged/api-map.json (ios-map.json holds hand entries).

## Open leads (unverified)
- library/build.gradle.kts:1-3 and settings.gradle.kts:1-2 comments still say the library merges android-tagview and
  AndroidTagView; both ports were removed.
- library/src/main/resources/META-INF/classifymenu/NOTICE:8-11 still credits AndroidTagView and android-tagview as translated
  code, and the POM lists Apache-2.0 (build.gradle.kts, pom licenses). Whether translated code remains (res/values/
  androidtagview_attrs.xml, CYLTagRipple "AndroidTagView", CYLMenuStyle and CYLTagColors mentions) needs an owner decision
  before the attribution is dropped; keeping it is safe.
- The cyl-animated-item version is hard coded in two places in effect (build.gradle.kts api() line and
  gradle.properties cyl.tabbar.commit); a pin move must change both, and publish-platforms.sh:26 reads the first.
- CYLTagScrollPause imports com.chenyilong.cyldeallocblockexecutor, which library/build.gradle.kts does not declare; it
  arrives transitively (cyl-animated-item, cyl-badge, cyl-utils). A consumer of the published POM needs JitPack for
  com.github.ChenYilong (check_build_repo.py only checks the two example hosts).
- android/scripts/gradle.sh falls back to a Gradle 9.3.1 wrapper-dist path and uses macOS default JDK and SDK folders; it is not portable.
