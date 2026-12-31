# cyl_collection_view_classify_menu_ohos

HarmonyOS NEXT implementation of the Flutter plugin `cyl_collection_view_classify_menu` (federated: `implements:` in
`pubspec.yaml`). It hosts the ArkTS `CYLTagListView` of `harmony/classifymenu` in a platform view (`OhosView`). Only a
HarmonyOS build imports it, so iOS and Android never compile it.

## Install in an app

It is `publish_to: none` and its HarmonyOS module depends on the repository's core by path, so use it from a checkout:

```yaml
# pubspec.yaml of the app
dependencies:
  cyl_collection_view_classify_menu:
    path: <checkout>/flutter/cyl_tag_list
  cyl_collection_view_classify_menu_ohos:   # HarmonyOS only
    path: <checkout>/flutter/cyl_tag_list_ohos
```

`ohos/oh-package.json5` points at `file:../../../harmony/classifymenu`, so keep the plugin inside the repository layout. The
generated `ohos` project of the app lists `harmony/classifymenu` as a module and as a dependency. Build with the OpenHarmony
fork of Flutter: `flutter build hap --debug`. On Windows that command was seen to stop at hvigor's `ohpm install` (ohpm.bat
batch recursion, 2026-12-18); running the same hvigor `assembleHap` command directly finished the build. On an x86_64
emulator use the entry's `emulator` target (see `AGENTS.md`, HarmonyOS).

## Animation engines

The plugin registers none, as the core and the React Native component do: the app registers the engines it plays, in its
`ohos` project (not tracked here), before any tag is shown (`EntryAbility.onCreate`). Without them a tag shows its
static image or the placeholder.

```ts
import { CYLAnimatedItemGIF, CYLAnimatedItemSVGA } from 'cyl-animated-item';
import { CYLAnimatedItemLottie } from 'cyl-animated-item-lottie';

CYLAnimatedItemGIF.register();
CYLAnimatedItemSVGA.register();
CYLAnimatedItemLottie.register();
```

The project lists `harmony/cylanimateditem` (and `harmony/cylanimateditem_lottie` for Lottie) as modules and as
dependencies of the entry. Rive and PAG engines have arm64-only native libraries.

## Scrolling and height

The list takes the platform view's room and scrolls itself; only then do icons pause during a scroll and only the views
near the screen exist. With `scrollEnabled: false` and a view shorter than the content, the rest is clipped (until
2026-12-31 an outer `Scroll` of the plugin scrolled it): use `sizesToContent` or a taller view. With `sizesToContent`
the view is as tall as the content, so the list sees no scroll. UNVERIFIED (static, not built or run on a device).

## Versions seen working

| Part | Version | Where it was seen |
|:---|:---|:---|
| Flutter (OpenHarmony fork, flutter_ohos) | `3.41.9+ohos-1.0.2` | `docs/cross-platform.md`, 2026-11-16 |
| DevEco Studio SDK | HarmonyOS 6.0.1, API 21 (`6.0.1.112`) | same |
| Emulator | Mate 70 Pro `6.0.0.112(SP3DEVC00E112R4P11)` | same |
| Patch for API 21 | `tool/patch_embedding_api21.py` (autofill helper) and two one-line casts | same |

## Events and methods

Sent to Dart: `onTap`, `onSelectionChanged`, `onContentHeight`, and, since 2026-12-18, `onLongPress`, `onDelete` and
`onExpandedChanged` (payload keys as on Android; compiled into a HAP on 2026-12-18, not yet run on a device, see `docs/harmony-flutter-rn.md`). Answered:
`contentHeight`, `state`, `applyConfiguration`, `playAll`, `setSpeed`, `setLoops`, `setBottomOverlayInset`,
`setAnimationContentMode`.
