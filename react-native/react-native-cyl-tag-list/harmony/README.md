# HarmonyOS (RNOH) component of cyl-collection-view-classify-menu-react-native

`CylTagListRNView.ets` is the React Native for OpenHarmony (RNOH) component `CylTagListView`: an ArkTS component over the core's
`CYLTagListView` (`cyl-collection-view-classify-menu`, the HAR module `harmony/classifymenu` of the repository). It is not a
separate package yet: copy it into your app's entry module and wire it as the example does.

1. Add the core HAR and the tab bar/animation modules to your app's `oh-package.json5` (see `../harmony-example/harmony`).
2. Run `react-native codegen-harmony`; it reads this package's `harmony.codegenConfig` (package.json, spec
   `src/CylTagListViewNativeComponent.ts`) from `node_modules` and generates `generated/components/CylTagListView`, which the
   component imports relatively (`./generated/components/CylTagListView`).
3. Copy `CylTagListRNView.ets` next to the generated folder (`entry/src/main/ets/`) and register it in your page builder
   (`arkTsComponentNames: [CylTagListRNView.NAME]`), as `../harmony-example/harmony/entry/src/main/ets/pages/Index.ets` does.

Events sent to JavaScript, the names `codegen-harmony` derives from the spec: `tagTap`, `selectionChange`, `contentHeightChange`,
`tagLongPress`, `tagDelete` and `expandedChange` (payloads as `TagEvent`, `SelectionEvent`, `ContentHeightEvent`, `PositionEvent`
and `ExpansionEvent` in the spec). Command: `playAll`. The configuration is the JSON string prop, replaced as a whole.

Versions: RNOH 0.86.1 needs React Native 0.86.3 (the iOS and Android example uses 0.88). Props: `configuration`,
`animationSpeed`, `animationLoops`, `bottomOverlayInset` and `animationContentMode`.

Codegen: the `harmony.codegenConfig.specPaths` block of this package's `package.json` is what RNOH's `codegen-harmony` reads from an
installed dependency (`@react-native-oh/react-native-harmony-cli@0.86.1`, `core/PackageJSON.js`). The example's `setup.sh` relies on it
(it installs the library into `node_modules` with its own `package.json` and keeps no copy of the spec); checked 2026-12-18 by running
`codegen-harmony` that way, which generated `tagLongPress`, `tagDelete` and `expandedChange`.

Status: the long press, delete and fold events were added on 2026-12-18; the component compiled in the example (hvigor
`assembleHap`) but has not been run on a device or emulator yet; see `docs/harmony-flutter-rn.md`.

## Scrolling and height

The list takes the view's room and scrolls itself; only then do icons pause during a scroll and only the views near the
screen exist. With `scrollEnabled: false` and a view shorter than the content, the rest is clipped (until 2026-12-31 an
outer `Scroll` of the component scrolled it): size the view from `contentHeightChange`. A view sized that way inside a
ScrollView is as tall as the content, so the list sees no scroll. Compiled, not run on a device.
