# HarmonyOS (RNOH) component of cyl-collection-view-classify-menu-react-native

`CylTagListRNView.ets` is the React Native for OpenHarmony (RNOH) component `CylTagListView`: an ArkTS component over the core's
`CYLTagListView` (`cyl-collection-view-classify-menu`, the HAR module `harmony/classifymenu` of the repository). It is not a
separate package yet: copy it into your app's entry module and wire it as the example does.

1. Add the core HAR and the tab bar/animation modules to your app's `oh-package.json5` (see `../harmony-example/harmony`).
2. Run `react-native codegen-harmony` with this package's spec (`src/CylTagListViewNativeComponent.ts`); it generates
   `generated/components/CylTagListView` that the component imports.
3. Copy `CylTagListRNView.ets` next to the generated folder (`entry/src/main/ets/`) and register it in your page builder
   (`arkTsComponentNames: [CylTagListRNView.NAME]`), as `../harmony-example/harmony/entry/src/main/ets/pages/Index.ets` does.

Events sent to JavaScript, the names `codegen-harmony` derives from the spec: `tagTap`, `selectionChange`, `contentHeightChange`,
`tagLongPress`, `tagDelete` and `expandedChange` (payloads as `TagEvent`, `SelectionEvent`, `ContentHeightEvent`, `PositionEvent`
and `ExpansionEvent` in the spec). Command: `playAll`. The configuration is the JSON string prop, replaced as a whole.

Versions: RNOH 0.86.1 needs React Native 0.86.3 (the iOS and Android example uses 0.88). Props: `configuration`, `animationSpeed`, `animationLoops`, `bottomOverlayInset` and `animationContentMode`. The `harmony.codegenConfig.specPaths` block of
`package.json` is what RNOH's `codegen-harmony` reads from an installed dependency (read in `@react-native-oh/react-native-harmony-cli@0.86.1`, `core/PackageJSON.js`); the example's `setup.sh` does not use it, it copies the spec into its own `specs/`. UNVERIFIED: never run on a dependency Status: the long press, delete and
fold events were added on 2026-12-18 and have not been compiled or run on a device yet; see `docs/harmony-flutter-rn.md`.
