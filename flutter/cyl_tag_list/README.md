# cyl_collection_view_classify_menu

Flutter wrapper of the native `CYLTagListView` of CollectionViewClassifyMenu: the same tag list, folding, selection and
animated icons on iOS (the Swift pod) and Android (the Kotlin port in `android/merged`).

```sh
flutter pub add cyl_collection_view_classify_menu
```

```dart
import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart';
```

Formerly `cyl_tag_list` (up to 1.0.5, now discontinued). To migrate, replace the dependency and the import as above (the library file
is now `cyl_collection_view_classify_menu.dart`, named after the package); the API is unchanged.

```dart
final controller = CylTagListController();

CylTagListView(
  controller: controller,
  configuration: {
    'selectionMode': 'multiple',
    'foldControl': {'position': 'tail', 'content': 'icon'},
    'sections': [
      {'title': 'Tags', 'items': [
        {'title': 'Home', 'image': 'system:house'},
        {'title': 'Home', 'animation': 'asset:assets/tab_home_animate.json'},
      ]},
    ],
  },
  onTap: (tap) => print(tap.title),
);

controller.setSpeed(2);   // every animated icon, at once
controller.setLoops(true);
controller.playAll();     // from progress 0
```

- `configuration` is the dictionary of `CYLTagListView(configuration:)` (keys `CYLTagListKey`, `CYLTagSectionKey`,
  `CYLTagItemKey`, `CYLMenuStyleKey`…; strings work for every value). A value `asset:<key>` becomes the path of that Flutter
  asset on the device.
- `foldControl` is a position string (`none`, `footer`, `headerTrailing`, `headerLeading`, `tail`) or a map
  `{'position': ..., 'content': ..., 'title': ..., 'collapseTitle': ..., 'color': ...}`. `content` strings: `iconAndTitle`
  ("More v" folded, only the chevron turned 180 degrees expanded), `title`, `icon`, and `titleAndIconAlways` (the title and the
  chevron in both states: "More v" folded, "Less ^" expanded). The old `titleAndIcon` string stays an alias of `iconAndTitle`.
  Unset, the tail and the footer show the icon only and the header shows `iconAndTitle`. A control in a section header shows only
  on a section that can fold, with a capped font and at most 40% of the header width (the section title truncates).
- `CylTagListController` holds the playback controls of `docs/example-demo-rules.md` (Play all, speed, loop) and
  `state()`, which reads what the native list holds.
- Status: iOS and Android pass the integration test and play the animated icons (see docs/cross-platform.md).

## Section card, header divider and tint (the default look changed)

A tag list now shows each section's tags on a rounded card by default (`sectionStyle` `insetGrouped`). If you never set
`backgroundColor`, the list background becomes the grouped background (#F2F2F7; black in dark mode). The header divider is
**off** by default. The header band (`headerBackgroundColor`) is off by default too.

`configuration` is passed to the native list as it is, so the keys go in its `style` map (strings and numbers work for every value; there is no typed Dart class for them):

- Remove the card: `'style': {'sectionStyle': 'plain'}`.
- Show the header divider: `headerSeparatorStyle` `line`, optionally with `headerSeparatorColor`, `headerSeparatorThickness`
  (default 0.5) and `headerSeparatorInsets` (default 0: it spans the same left and right edges as the card and the band).
- Optional header band: `headerBackgroundColor`, with `headerCornerRadius` and `headerContentInsets`.
- The card: `sectionBackgroundColor`, `sectionCornerRadius` (default 10), `sectionContentInsets` (default 12), and
  `sectionBackgroundStyle` `flat` (default) or `liquidGlass` (falls back to flat where the platform cannot draw glass).
- `tintColor`: the one color of the built-in header title, icon and More / Less control. Left out, it is black or white,
  whichever is legible on the background behind them.
- Every new color adapts to light and dark mode by itself; a color you set wins in both modes.

### Migration: the default look changed

This is a breaking visual change: a list that sets nothing now shows the rounded card and the grouped background. To get the
old look, set `sectionStyle` to `plain`. Screenshots and tests that depend on pixel positions need updating.

```dart
CylTagListView(
  controller: controller,
  configuration: {
    'style': {
      'sectionStyle': 'plain',              // remove the card; leave 'style' out for the default card
      'headerSeparatorStyle': 'line',       // the divider is opt-in
      'headerBackgroundColor': '#EFEFF4',   // optional band
      'sectionBackgroundStyle': 'liquidGlass',
      'tintColor': '#007AFF',
    },
    'sections': [{'title': 'Reviews', 'items': [{'title': 'All'}]}],
  },
);
```

`controller.applyConfiguration({'style': {'sectionStyle': 'plain'}})` changes a shown list; keys that are missing keep their values.

## Liquid Glass

Set `style.backgroundStyle` and `style.sectionBackgroundStyle` to `liquidGlass`, and paint the page behind the list in
your own Flutter code. Android's glass cannot sample Flutter's own picture, so on Android also pass the wrapper's
`backdrop` key and a clear list background; the wrapper draws the same gradient natively behind the list, which the
glass samples (API 31+):

```dart
{
  // Android only. Two or more colors; {} removes it. 'stops' (one per color) and 'spansWindow' are optional.
  'backdrop': {'colors': ['#A6FFE7', '#B8B9CA'], 'spansWindow': true}, // a dark pair in dark mode
  'style': {'backgroundStyle': 'liquidGlass', 'sectionBackgroundStyle': 'liquidGlass', 'backgroundColor': '#00000000'},
  // ...
}
```

The gradient runs from top left to bottom right; `spansWindow` runs it over the whole window, so that it continues a
gradient the app paints behind the whole screen (without it, over the list alone). The list does not apply a changed
`configuration` by itself: to switch looks, call `CylTagListController.applyConfiguration` with a `style` that sets
the same keys in both looks (a style is merged into the current one). The example does this in
`example/lib/glass_style.dart`, with its glass / flat switch. Details:
[docs/tag-liquid-glass-platforms.md](../../docs/tag-liquid-glass-platforms.md).

## A list under a tab bar (full screen)

With `Scaffold(extendBody: true)` the page runs under the tab bar. Do not wrap the list in a bottom `SafeArea` (it ends
the list at the bar's top); pass what is covered instead:

```dart
SafeArea(
  bottom: false,
  child: CylTagListView(
    configuration: configuration,
    bottomOverlayInset: MediaQuery.paddingOf(context).bottom,
  ),
)
```

The native list draws and scrolls under the bar, and its last row scrolls above it. Use it only for a list that reaches
the bottom of the screen. iOS, Android and HarmonyOS (`CYLTagListView.bottomOverlayInset`; HarmonyOS through
`cyl_collection_view_classify_menu_ohos`).

## iOS

Swift Package Manager (the example app, no Podfile): set `flutter: config: enable-swift-package-manager: true`. The core
comes with the plugin's Swift package, Lottie with CYLTabBarController's default traits; Rive and SVGA need a traits
package in the app, as `example/ios/CYLTabBarTraits`.

CocoaPods apps: the plugin's podspec depends on the `CollectionViewClassifyMenu` pod, which is a static framework: the app links
statically (`use_frameworks! :linkage => :static`) and lists the pod `CollectionViewClassifyMenu`. The core depends on
`CYLAnimatedItem`, which depends on `CYLBadge` and `CYLUtils`. None of them is on the CocoaPods trunk, so the app's
Podfile declares all three from the CYLTabBarController repository, at release tag 1.101.0, and
`CYLDeallocBlockExecutor` (which `CYLUtils` needs, `'~> 1.4'`). Animated icons need
`pod 'CYLTabBarController/Lottie'` (or PAG, Rive, GIF) in the app's Podfile (the core finds the engine at run time).

Build and test from a copy outside the exFAT volume:

```sh
cd example
flutter build ios --simulator --no-codesign --dart-define=CYL_AUTOPLAY=true   # 2x, loop and Play all after start
flutter test integration_test/tag_list_test.dart -d <simulator id>
```

## Android

The published plugin depends on `io.github.chenyilong:cyl-collection-view-classify-menu` at its own version, from Maven Central. Inside this
repository it names `0.1.0`, the Kotlin library of `android/merged`, from a local Maven folder: publish it first with `android/scripts/gradle.sh merged :library:publishReleasePublicationToBuildRepository`, and point
`cyl.classifymenu.repo` (in `example/android/gradle.properties`) at the `library/build/repo` folder when the build runs from
another directory. Then `flutter test integration_test/tag_list_test.dart -d <emulator>`.

That publish also puts the CYLTabBarController modules the library needs (animated item, badge, utils) into the folder. The app's repositories also need JitPack for the group `com.github.ChenYilong.CYLDeallocBlockExecutor` (the badge depends on it) and `com.github.yyued` (SVGA); see `example/android/build.gradle.kts`.

For the animated (Lottie) icons on Android, also build CYLTabBarController's engine with
`android/scripts/gradle.sh merged :Example-Android:cyltabbar:assembleRelease :Example-Android:tabpages:jar` and set
`cyl.tabbar.libs` in `example/android/gradle.properties` to a folder holding `cyltabbar-release.aar` and `tabpages-*.jar`.

## Header, fold icon and glass rules

These keys are Map based like every other key (strings and numbers work for every value; there is no Dart class for them).

- `style.headerMaxLines`: the line limit of a section header title. Default `'unlimited'`: the title wraps and
  the header grows taller. `1` is one line, truncated, the header
  exactly `headerHeight` high.
- `style.headerHeight`: the header's height (default 36). On a card with no header divider and no `headerHeight` set, the
  header is sized to its text; a value you set is then the minimum.
- `style.sectionBoardInset`: how far the board (card, header band, divider) extends beyond the tag column on the leading and
  trailing sides. `0` makes its edges coincide with the tags' edges; left out, it keeps the 12 of `sectionContentInsets`.
- `foldControl.rotatesImageWhenExpanded`: the icon turns 180 degrees when expanded; default `true`, `false` keeps it still.
  `foldControl.image` and `font` replace the chevron and the title font. A map without `content` shows the icon only; a bare
  position string picks the content that suits it (footer: icon, tail too on Android; headers: `iconAndTitle`).
- Badges: the item keys `badgeValue` (`""` a dot) and `badgeAttributes` (CYLBadge's keys, such as
  `{'color': '#0000FF'}`), on iOS, Android and HarmonyOS (the ArkTS list reads the same item keys).
- Glass border rule: a tag has no default border, glass tags included. A border shows only when `borderColor` / `borderWidth`
  is set in `style.normal`, `selected`, `disabled` or an item's own `style`.
- Dark-glass adaptation: the explicit color decides, and the shared item (not the tag, which has no contrast code) adapts
  explicit and built-in colors on drawn dark glass (title 4.5:1, icon 3:1). Light mode and flat tags never change.

Native versions: these keys need the core 1.0.2 or later (iOS: `CollectionViewClassifyMenu-Swift`; Android:
`io.github.chenyilong:cyl-collection-view-classify-menu`). The published plugin pins the core at its own version, so nothing extra is needed.
