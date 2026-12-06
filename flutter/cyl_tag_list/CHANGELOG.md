## 1.0.2

* The plugin takes the library's version: one tag releases the iOS library, its SwiftPM mirror and this plugin.
* Swift Package Manager: the published package depends on `CollectionViewClassifyMenu-Swift` at the same version
  (`scripts/flutter-release.sh`); inside the repository it keeps the local path to the core.
* iOS and Android: `bottomOverlayInset`, for a list that runs under a tab bar the native view does not know
  (`Scaffold.extendBody`): the list stays full screen and its last row scrolls above the bar.
* HarmonyOS (`cyl_tag_list_ohos`): `bottomOverlayInset` too. Not verified on a device or emulator.
* Android and iOS: section header titles wrap by default (`style.headerMaxLines` `'unlimited'`); set `1` for the one-line header.
* Document the header keys `style.headerMaxLines`, `style.headerHeight`, `style.sectionBoardInset`, the fold control
  `rotatesImageWhenExpanded`, the glass border rule and the dark-glass adaptation (Map based, no API change).

## 0.0.1

* Initial plugin: the native CYLTagListView as a platform view on iOS and Android.
