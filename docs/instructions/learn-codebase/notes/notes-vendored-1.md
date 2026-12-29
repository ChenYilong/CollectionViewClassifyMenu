# Vendored modules (copies of the owner's other libraries)

Commit read: 2e537dae (master). Date: 2026-12-16. Status: unverified (read, not built or run). Replaces the notes of commit 03707ba2.
Nothing was built or run. Do not edit these copies: fix upstream, bump `harmony/cyltabbar.pin`, and run `scripts/sync-harmony-vendored.sh`.

Reading depth: every `VENDORED.md`, `oh-package.json5`, `Index.ets`, `build-profile.json5`, the sync script, and the x86_64 section of the
`cylanimateditem` README were read in full. Sources: the head comments and declaration outlines of `cylanimateditem` (437 KB of source, of which
`CYLAnimatedItemView.ets` is 124 KB: props and the x86_64 engine code read, the rest skimmed), `cylbadge` (head of `CYLBadge.ets`, export lists),
`cyldeallocblockexecutor` (`Index.ets`, bridge head, controller method list), `cylanimateditem_lottie` (grep only), `cylanimateditemrive`
(grep only). Only skimmed or not read: `cyltabbar` (73 files, 1.3 MB; `Index.ets`, export outlines, `oh-package.json5`; the 30+ language string tables
and `CYLTabBarController.ets`, 2541 lines, were not read), `cylutils` (re-export only), `cylanimateditem_pag` (not opened beyond its manifest),
SVGA decoder / renderer, GIF engine, Stack model (41 KB), color and contrast code, the prebuilt `x86_64-debug-engines/*.so` files, the vendored tests.
The mini program copies were not re-read in this pass (see the last section).

## The pin (verified)
- `harmony/cyltabbar.pin`: `1.101.2+pr847 65cb34370d8c41ec189dfa0c35ac4dd147cbfe1f` (tag 1.101.2 of CYLTabBarController, copied 2026-12-08;
  earlier `ca4caa27` = 1.101.1, `538de076` = 1.100.6).
- `scripts/sync-harmony-vendored.sh [--check]` copies the nine modules `cylanimateditem cylanimateditem_lottie cylanimateditem_pag cylanimateditem_rive
  cylanimateditemrive cylbadge cyldeallocblockexecutor cyltabbar cylutils` from `CrossPlatform/harmonyos-cyltabbar/<module>` at that commit
  (partial fetch plus sparse checkout, three retries), keeps each `VENDORED.md` and only moves the commit in it; `--check` exits 1 when a module
  differs (it ignores `VENDORED.md` and ohpm's `oh-package-lock.json5`). `cyldeallocblockexecutor` also comes from the tab bar's copy (CYLDeallocBlockExecutor
  `7c636dde`, tag 1.4.0, package name `cyl-dealloc-block-executor`); CYLDeallocBlockExecutor 1.5.2 (`bcb07a61`) has newer screen-focus code that is not here.
- Added files per module: `VENDORED.md` and the lock file `oh-package-lock.json5`. License of all but the executor: CYLTabBarController's MIT `LICENSE`.
- `cylliquidglass` (the old notes) is gone; `cylbadge`, `cylutils` and `cyltabbar` are new in this repository since 03707ba2.

## Module map and dependencies (verified from oh-package.json5)
| Folder | Package | Role | Depends on (file:) |
|---|---|---|---|
| cyldeallocblockexecutor | cyl-dealloc-block-executor 1.4.0 | lifecycle / dealloc blocks | none |
| cylutils | cyl-utils | bottom layer; `export *` of the executor | executor |
| cylbadge | cyl-badge | animated badge for any node (`CYLBadge`, `CYLBadgeView`) | utils |
| cylanimateditem | cyl-animated-item | icon + title component, engines for GIF and SVGA, glass, colors | badge, utils |
| cylanimateditem_lottie | cyl-animated-item-lottie | `CYLAnimatedItemLottie.register()` | item, utils, @ohos/lottie ^2.0.38 |
| cylanimateditem_pag | cyl-animated-item-pag | `CYLAnimatedItemPAG.register()` | item, @tencent/libpag ^4.4.31 |
| cylanimateditem_rive | cyl-animated-item-rive | re-exports the Rive engine | rive engine |
| cylanimateditemrive | cyl-animated-item-rive-engine | `CYLRiveIcon`, loop policy, builder | item, utils, @ohos/rive 1.0.4 |
| cyltabbar | cyl-tab-bar-controller | tab bar with plus button, badges, configuration keys | item, lottie, rive engine, badge, utils, @ohos/lottie, @ohos/rive |
Used by this repository: `classifymenu` -> item, badge, utils. `entry` -> classifymenu, cyltabbar, item, lottie, pag, rive and the npm packages (see notes-harmonyos-1.md).
Integration points in this repository: `classifymenu/Index.ets` re-exports `CYLAnimatedItemView`, `CYLAnimatedItemEngines`, `cylIconColorFilter`;
`tagviews/CYLTagButton.ets` imports the item's stack view, background modifier, color resolver, contrast and `CYLLiquidGlass`, `CYLBadge` / `CYLBadgeView`
and `LifecycleRegistry`; `components/CYLTagAnimatedIcon.ets` wraps `CYLAnimatedItemView`; `entry` registers the five engines and builds the root bar from
`CYLTabBarController`.

## cyldeallocblockexecutor (HarmonyOS)
- Per-owner registry of lifecycle blocks: run in identifier order, a key replaces the earlier block, timings beforeSuper / afterSuper / end, optional
  forwarding to another owner; `LifecycleCenter` holds global observers; `LifecycleController<T>` maps ArkUI callbacks (`aboutToAppear`, `onPageShow`,
  `onPageHide`, `aboutToDisappear`, `onAreaChange`, scroll start / stop, color mode, memory level, avoid area) to iOS-style events;
  `CYLLifecycleBridge` feeds a controller from the page, the window and the ability. Teardown blocks run on aboutToDisappear; a torn-down controller
  never runs new teardown blocks. `whileUserScrolls(pause, resume)` is two keyed observers.
- Changed since 03707ba2 (diff stat): `CYLLifecycleBridge.ets`, `center.ts`, `registry.ts`, `index.ts` and `log.ts` (16 lines removed) changed with the move to
  the tab bar's 1.4.0 copy; the bridge docs now say the first light-to-dark switch needs `initialColorMode`. Not read line by line.

## cylbadge
`CYLBadge` (632 lines), `CYLBadgeAttributes` (apply attribute dictionary by `CYLBadgeAttributeKey`, accessibility text), `CYLBadgeAttributeParser.ts`
(pure parsing, tested by `test/CYLBadgeAttributes.test.mjs`), animation types None, Scale, Shake, Bounce, Breathe, LeftRightOnce, RightLeftOnce, FadeInOnce,
RollingOnce, ScaleOnce. Imports a generated `BuildProfile` from the module root (hvigor writes it). Moved unchanged from cyltabbar.

## cylanimateditem (HarmonyOS)
- `CYLAnimatedItemView` (124 KB): icon (still image or placeholder under the animation until loaded) + title + accessory + optional badge
  (`badgeValue`, `badgeAttributes`, `reservesBadgeSpace`, `badgeAccessibilityLabel`); props for playback (speed, loops, restart token, resting progress,
  shows-last-frame, image-when-ended), tint and color inputs in five layers (own, subclass, stack, built-in, component), background style flat / liquidGlass,
  countdown, accessibility and reduce motion. Reads AppStorage `cyl_colorMode` ('dark' / 'light') and the system `colorMode`.
- Engines: a registry of wrapped builders; views are created 50 ms apart (appfreeze avoidance). Each engine view calls `binding.update(state)`;
  `CYLAnimatedItemPlaybackDriver` applies selection, speed, loop and restart. Speed 0 now means paused: the player keeps its speed and sets `paused`
  (`CYLAnimatedItemPlayer.ts`), so the earlier finding V1 is fixed. `drivesPlayback` false hands the player to the host.
- Built-in types and ABI rules (`CYLAnimatedItemTypes.ts`): Lottie, PAG, Rive, SVGA, GIF; PAG and Rive require `arm64-v8a`; Lottie, SVGA and GIF are
  pure ArkTS. `canPlay(url)` false means `animationBuilder` is never called and the still image or placeholder shows; `isSupportedOnDevice`,
  `unsupportedReason`, `setDeviceAbis`, `setRequiredNativeAbis`; an ABI list set earlier wins over a later `register`.
- x86_64 debug engine kit (owner's Plan 1, verified in `README.md` section 5, `tools/cyl_hap_x86_64.py`, `CYLAnimatedItemView.ets:258`):
  `x86_64-debug-engines/rive` (libohos_rive.so of @ohos/rive 1.0.4 built for x86_64 + libc++_shared.so), `pag` (libpag.so of @tencent/libpag 4.4.31) and `pag-4.5.102`;
  each has a `kit.json`, license and README with provenance and SHA-256. `cyl_hap_x86_64.py install <hap>` (standard library only) asks the device for its ABI,
  strips libraries the device cannot load, and on x86_64 adds the kit for the engines the HAP uses in the exact package version it was built with, plus
  the marker rawfile `cyl_x86_64_debug_engines.json`. `CYLAnimatedItemEngines.loadX86_64DebugEngines(context)` reads the marker and adds `x86_64` to those
  engines' required ABIs. The README and the code comment say the debug-build guard was removed with the owner's approval on 2026-11-23; the marker and
  the x86_64 ABI are the guards, in debug and release builds. Without the marker nothing changes.
- Background modifier: one place for flat or drawn glass. Default tint light #1AE1DEDC, dark #0AFFFFFF; capsule radius constant 1000; glass content inset 14;
  1 vp rim and a sheen. Colors are lifted only on drawn dark glass (title 4.5:1, icon 3:1) against a floor of 0.4 white share.
- Tint: explicit `animationTint` wins; "title" = effective icon color; a fixed color yields to an explicit selected icon color when selected. Without a
  tint the rendering mode decides (item > URL option > stack > automatic); automatic tints only files detected as one color (Lottie fill / stroke colors,
  `CYLAnimatedItemColorCount`, or a GIF with 98 % of pixels in one 4-bit bucket).
- Countdown: stores the end time, ticks every 250 ms, optional cache "start,end,duration", closes on clock rollback. Source strings: "asset:" prefix,
  options after # or ?, percent-decoded, text starting with { or [ is inline Lottie JSON.
- GIF: decoded frames, then first frame, then ArkUI Image from a cache copy, then failure; delays of 10 ms or less become 100 ms. SVGA: own zlib inflate,
  protobuf decoder for SVGA 2.x and a canvas renderer; SVGA 1.x rejected; mattes unsupported; an arc is drawn as a line.
- Lottie engine: recoloring uses only the first color; restoring colors reloads the file; since 03707ba2 it downloads an http(s) file itself with the
  `http` kit before loading (`CYLAnimatedItemLottie.ets:156-160, 241`, needs the INTERNET permission); the earlier finding V4 (ready before the download
  ends) was not re-checked against this change. Rive engine: no playback speed; `CYLRiveIcon` + `CYLRiveLoopPolicy` shared; `cylanimateditem_rive` only
  re-exports. `CYLRiveIcon.ets:112` still calls `decodeURIComponent` unguarded (finding V5 stands).
- PAG: the player drives progress with a timer.
- StackModel / StackView: ordered items with actions, a background action, per-gap dividers (alpha 0.6 of an explicit icon color, else secondary label),
  accessibility rules for decorative items.

## cyltabbar (skimmed)
Exports (from `Index.ets` and the file list): `CYLTabBarController` (a component, 2541 lines), `CYLTabBarItemAttributes`, `CYLPlusButton` and
`CYLPlusButtonPageIndex`, `CYLTabBarStyleType` (LiquidGlass, FlatDesign, default), liquid-glass tokens and capsule modifiers (`CYLLiquidGlassTokens`),
configuration and manifest parsers, theme manager, color helpers reading AppStorage `cyl_colorMode`, a localization table covering about 30 languages
(1024 lines per `string.json`), `cyl_reportScroll` and `cyl_pausesAnimationsWhileUserScrolls`. Only the example depends on it.

## Documentation drift in the copies (cannot be edited here)
- `cylanimateditem/VENDORED.md` names `classifymenu/.../CYLTagAnimation.ets`; the file is `CYLTagAnimatedIcon.ets`.
- `cylanimateditemrive/VENDORED.md` says `entry/oh-package.json5` depends on `cylanimateditemrive` and that the example calls `cylRegisterRiveEngine(hostContext)`;
  entry reaches it only through `cylanimateditem_rive` and calls `CYLAnimatedItemRive.register()`.
- `cylanimateditem/Index.ets` header says it "depends on no other package" while its `oh-package.json5` depends on `cyl-badge` and `cyl-utils`.

## Mini program copies (not re-read in this pass)
`CrossPlatform/wechat-miniprogram/packages/cyl-tag-list-miniprogram/miniprogram_dist/` now holds `cyl-animated-item`, `cyl-animation-placeholder`, `cyl-badge`,
`cyl-utils`, `cyl-dealloc-block-executor` (and the package's own `cyl-tag-*` components). Their `COMMIT` files read `ca4caa27...` (1.101.1), while the HarmonyOS
pin is `65cb3437` (1.101.2): the two ports are on different CYLTabBarController commits. Details belong to notes-miniprogram-1.md; the earlier summary of the
mini program model, player capability table and contrast floor (0.37, calculated not measured) is kept there.

## Vendored tests (listed, not run)
- `harmony/cylanimateditem/test/*.test.mjs` (15 Node tests: badge anchor, built-ins, color count, colors, countdown, GIF fallback, missing resources, player,
  resources, source, stack model, stack tint, SVGA decoder and timing, types) and `test_cyl_hap_x86_64.py`; `cylanimateditemrive/test`; `cylbadge/test`.
  No CollectionViewClassifyMenu workflow runs them. The SVGA decoder test uses upstream-relative paths (finding V8).

Findings for these modules: V1-V8 in notes-findings-1.md (V1 fixed at this commit; V4 changed, unchecked; V5 stands).
