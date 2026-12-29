# Example demo rules: Liquid Glass status per example

Moved word for word from [docs/instructions/examples.md](examples.md) on 2026-12-27, to keep that file at 200 lines or fewer.

### Status per example

Update the row when a platform changes.

| Example | Glass first | Switch | Gradient (light and dark) | Wave |
|:---|:---|:---|:---|:---|
| Flutter (Android) | DONE | DONE | DONE | DONE |
| Flutter (iOS) | DONE (macOS, `f8bf9cc0`) | DONE (macOS, `f8bf9cc0`) | DONE (macOS, checked on `40a0a0df`) | DONE (macOS, `1616c0cd`); status bar checked 2026-12-01 (light text in dark mode, dark text in light mode) |
| Flutter (HarmonyOS) | TODO | TODO | TODO | TODO; also the `cyltabbar` core tab bar |
| iOS (native, macOS) | DONE (`7b801b0e`) | DONE (`7b801b0e`; CYLTagEditorExample's tab bar: `cb2a8feb`, owner's choice to link the engine it needs) | DONE (`7b801b0e`) | DONE (`7b801b0e`) |
| React Native (JavaScript: macOS; Android check: Windows) | iOS DONE (macOS); Android DONE | iOS DONE; Android DONE (off, on, off, on without an exit, 2026-12-01, pin `a707c1ff`; the crash at `e4647950`, recorded as a known defect, did not occur) | iOS DONE (`9d79b828`); Android DONE | iOS DONE; Android DONE |
| Android (native) | DONE: tag lists and CYLTabBar (the Classify menu stays white, below) | DONE: one switch for tags and tab bar | DONE | DONE: moves; still with the system's animations off |
| HarmonyOS (native) | DONE: tag lists and CYLTabBar (`cyltabbar`) | DONE: one switch for tags and tab bar | DONE | Moves, still in test runs; **reduced motion TODO** |
| React Native OpenHarmony (Windows) | Tag lists: capsules seen; tab bar flat | TODO: none | TODO: none (light only seen) | TODO: none |
| Mini program | Code only, not run | Code only, not run (switch on the five tab pages; pushed tag lists follow it) | Light and dark: code only, not run | Code only, not run; reduced motion: CSS query, unverified (no base library setting) |

Flutter (iOS) wave, iOS 27.2 simulator, 2026-12-01 (`1616c0cd`): frames 3 s apart differ only low on the screen, light
and dark; with Reduce Motion they are identical; integration tests 2 / 2
([`ios-flutter-wave.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-flutter-wave.png)). iOS needs no native backdrop: the clear tag list shows Dart's
waves. Flutter reports iOS's Reduce Motion as `AccessibilityFeatures.reduceMotion`, which `disableAnimations` does not
include; the example checks both. The stop in the background was not observed. Correction (2026-12-01): the flat edge
above the tab bar on that sheet was a defect, the tag page cut off at the bar's top
([A page under CYLTabBar is full screen](examples-liquid-glass.md#a-page-under-cyltabbar-is-full-screen)); it was there without waves too.

Flutter (Android) wave, same emulator, 2026-11-30: two frames 3 s apart differ only in the wave band, light and dark
([`flutter-android-wave.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/flutter-android-wave.png)). Dart draws the waves behind the page and the native
backdrop draws the same shapes under the tag list, both from the wall clock. Android only; Flutter iOS is a separate
row. With all three animation scales at 0, two frames 3 s apart are identical (reduced motion, 2026-11-30, the code
of `fd9f339a`). The stop in the background is in the code and was not observed on the emulator; test runs set
`cylStillBackdrop`, and screenshots can use `--dart-define=CYL_STILL=true`.

React Native (Android), API 37 emulator, 2026-11-30, release APK at `340ba56a`, pin `8ef055f0`: light and dark with
glass first ([`react-native-android-backdrop.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/react-native-android-backdrop.png));
two frames 3 s apart differ only in the wave band; with the system's animations off they are identical. Turning the
Liquid Glass switch off exits the app (2 of 2): `ClassCastException`, `ReactImageView` cannot be cast to `ViewGroup`,
at `CYLTabBarController.kt:255` of `react-native-cyltabbar` (CYLTabBarController `8ef055f0`), while the bar that
`App.tsx` rebuilds through its `key` commits its pages. Inferred, not verified: the native pages container's view id
collides with a React Native view id. The flat look was therefore not seen.

Repeated on 2026-12-01 on pin `e4647950`, with the examples' capsule radius restored (the screenshot above is from this
run): the same results, tags are capsules, and the switch-off crash is unchanged. Flutter (Android) on the same code:
no crash, integration tests 2 / 2, capsule tags.

React Native (Android) on pin `a707c1ff`, same emulator, 2026-12-01, the tree of `f862e740` outside iOS
([`react-native-android-a707c1ff.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/react-native-android-a707c1ff.png)): the switch off and on again does
not exit the app, light and dark (same process, nothing in the crash log); tags and tab bar change together; two light
frames 3 s apart differ low on the screen. The new commit carries CYLTabBarController's fix of the pages container id
(`90e0da22`). The e2e script still stops at its 川菜 step, as before. Dark gap, flat: the Search and Me icons of the
Lottie group cannot be seen (macOS records the same on iOS).

Android (native), API 37 x86_64 emulator, 2026-12-01, `69dc7faf`, pin `a707c1ff`
([`android-native-example-rule-light-dark.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/android-native-example-rule-light-dark.png)): every tab and the
five pages under Menu, light and dark; the switch off and on twice; a change of appearance with the app open: no crash.
Wave frames 3 s apart differ only in the lower band, light and dark, on a page with no other animation; with the
system's animations off two light frames are identical.

Open on native Android, TODO:

- **The tab bar's bottom inset does not reach pages** (full screen). Probe with the edge-to-edge opt-out removed:
  a bottom-inset listener on each of five scrolling views, set after the view was attached, was never called, also after
  `requestApplyInsets` 500 ms later (the window's own inset was 63 px). CYLTabBarController gives the bar's height to
  its pages as that inset, and its code notes that AppCompat's action bar passes insets on only when they change. Not
  isolated: a screen without an action bar, and a page present at the first dispatch. The example works nothing out
  by itself without the owner's OK (core first).
- Removing the opt-out alone is not enough: the status bar text vanished in light mode, the separate tag list screen
  drew above its action bar, and pushed pages ran under the gesture bar. It was not committed.
- `CYLClassifyMenu` paints fixed whites, so the Classify page's menu stays white in dark mode (the iOS component fixes
  white too): the owner's decision.
- Dark: some black animated icons on the Animations page barely show. The action bar is opaque.

HarmonyOS (native), Mate 70 Pro x86_64 emulator, 2026-12-01, pin `a707c1ff`
([`harmonyos-example-rule-light-dark.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/harmonyos-example-rule-light-dark.png)): the root tab bar is
CYLTabBar (`cyltabbar`, [vendored](../../harmony/cyltabbar/VENDORED.md) unmodified), Liquid Glass at the start and
FlatDesign with the switch off; the switch is at the end of each root page's navigation bar. In Liquid Glass the pages
reach the screen's bottom and leave room under the floating bar (the tag list's `bottomOverlayInset`, or bottom
padding in a scroll view). Switching builds the pages again, so a selection is lost (Flutter keeps it): TODO. Two
frames 3 s apart differ in the wave band; with the launch parameter `cylStill 1` (UI tests and screenshots) the waves
hold still. The stop in the background was not observed. Unit tests 257 / 257, UI tests 17 / 17. Long tab titles
(场景一：评价筛选, 场景二：搜索分类) stay on one line inside the bar; at `e4647950` they wrapped out of it. Three rounds
of taps on every tab and the plus button kept the same process, with no new fault log: the freeze that
CYLTabBarController reports in its own example did not occur here (its cause is not known from here).

Open, in `cyltabbar` itself (the copy is not edited here):

- The plus button has no accessibility label of its own; without a visible title it is read as the generic plus button
  name, not 查询筛选 (from its code; no screen reader was run).
- The flat bar is laid out below the pages, not over them.

Not seen on a screen: a badge on a HarmonyOS tag. The tag's badge anchor is the icon's or the title's own frame, not
the zero-size anchor that CYLTabBarController `c262d60a` fixed, and no page of the example showed a tag badge in these
shots.

TODO in the example: the waves do not hold still when the system asks to reduce motion. Searched on 2026-12-01 in the
SDK of DevEco Studio 6.0.1: `@ohos.accessibility` has no reduce-motion query; `@ohos.settings` has
`settings.display.ANIMATOR_DURATION_SCALE` (0 ends animations at once), deprecated since API 21. Not tried on a
device, so it is not used yet. Dark gap: the black icons of two animated tags (搜索,
我的) still barely show on dark glass (the component's own colours).

Seen on pushed pages in dark mode, the same before and after this change (compared with screenshots of the previous
commit): blank titles on some hot-search and tag-container tags, and light gray Discover titles on the search discover
page. TODO.

React Native OpenHarmony, same emulator, 2026-12-01 (first run,
[`react-native-openharmony-first-run.png`](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/react-native-openharmony-first-run.png)): capsule tags; the tab bar is
flat and there is no switch, gradient or wave. Light mode only. TODO.

Gap on React Native Android: in light mode the status bar text stays white on the light backdrop. TODO.

Flutter (Android), API 37 emulator, 2026-11-30: both looks and the switch back, light and dark. Gap: CYLTabBar's
glass bar does not blur Flutter content. A static tab icon keeps its own colours by default, so an example with black
drawables sets `iconRenderingMode: 'template'` to let the bar's light and dark tint colours apply.
