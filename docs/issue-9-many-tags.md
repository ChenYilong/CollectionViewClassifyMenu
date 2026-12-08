# Issue #9: many tags (标签太多的时候卡顿)

[Issue #9](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/9) reports that the classify menu stalls
when it has many tags. This page shows what caused the stall on iOS, how it was fixed, how it is tested, and how iOS
compares with Android on the same data.

Short answer: the stall the issue names (computing the dynamic widths) is fixed: each tag is now measured once per
layout pass instead of tags × badged tags times. What remains is linear: one view per tag (see the last section).

## Cause (iOS)

`UICollectionViewFlowLayout` asks the menu for the size of every tag whenever it lays the menu out: on load, on reload,
when a section expands, and when the width or the text size changes. It does not ask while scrolling.

- `cellHeight()` went over every badged tag and built a new `CYLMenuStyle` for every size request. One layout pass
  cost tags × badged tags. On master, 1,000 tags took 26 s to load and expand, 2,000 tags took 147 s, and 10,000 tags
  did not finish in 20 minutes (CYLLargeDataScrollTests, which lays the menu out without drawing it).
- Each section's expand completion invalidated and prepared the whole layout again. Expanding 10 sections of 1,000
  tags measured every tag 11 more times.
- The widths of the titles were measured again on every pass. The multiple filter did the same.

The 2017 comment about copying layout attributes is not the cause: the layout copies its attributes already.

## Fix

The same approach as Android's `CYLClassifyMenu`, which measures once per pass and caches badge metrics:

| Commit | Change |
|---|---|
| f83a80c | The menu computes the tag height once per layout pass, and caches each tag's width (unclamped; clamped when used). The multiple filter caches its font and each tag's size. The caches are cleared when the data, the width or the text size changes. |
| b775ef9 | An expand completion only resizes the menu, without laying it out again. The caches are also cleared when Bold Text changes. |

## Tests and the example

- `CYLLargeDataScrollTests` (the menu suite: `scripts/unit-tests.sh menu`; tag count from `CYL_PERF_TAGS`, default
  10,000). Its window is not drawn, so it counts layout work; the frame rates come from the example below:
  - C1: scrolling measures no tag (0 size requests while the content offset moves through the whole list).
  - C2: the first layout measures each title once; the scroll is driven by `CADisplayLink` for 4 s.
  - Bold Text: a cached width grows when Bold Text is turned on.
- The example has the same screen on both platforms. It is in the Style tab: "大量标签：滚动帧率（issue #9）".
  - iOS: `-CYLExampleScreen many-tags-10000` opens and runs it.
  - Android: `adb shell am start -n com.cyl.classifymenu.example/.menu.CYLManyTagsActivity --ei tags 10000`.
  - Both use the same data and steps: load, expand every section, wait for the first draw, then scroll 4 s at
    2,000 pt (dp) per second. Both print the same `CYLPerf` line.

## Acceptance criteria

| # | Criterion | Result (simulator, Debug) |
|---|---|---|
| A1 | Scrolling measures no tag (test) | 0 size requests while scrolling, 1,000 and 10,000 tags |
| A2 | Load + expand: each tag measured once per pass (test), time linear in the tag count (example) | test: 26.5 s → 0.76 s at 1,000 tags; example: 1.8 s at 1,000, 18.3 s at 10,000 (10×) |
| A3 | Scroll hitch ratio under 5 ms/s (Apple's "good" band) at 1,000 tags | 0.0 ms/s, 60 fps |
| A4 | A real device (Instruments, about 1,200 tags) | UNVERIFIED: no device connected |

## iOS and Android on the same data

Simulator and emulator on the same Mac, Debug. These numbers compare the platforms with each other; they are not a
device's frame rate.

| Tags | Platform | Load + expand | First draw | Memory | Scroll |
|---|---|---|---|---|---|
| 1,000 | iOS (fix) | 1.8 s | 33 ms | +95 MB | 60 fps, hitch 0 ms/s |
| 1,000 | Android | 4.9 s | 1.8 s | +117 MB | 60 fps, hitch 0 ms/s |
| 2,000 | iOS (fix) | 3.2 s | 62 ms | +189 MB | 60 fps, hitch 0 ms/s |
| 2,000 | Android | 10.3 s | 3.8 s | +188 MB | 60 fps, hitch 0 ms/s |
| 10,000 | iOS (fix) | 18.3 s | 162 ms | +946 MB | 59.4 fps, hitch 9.2 ms/s |
| 10,000 | Android | OutOfMemoryError (192 MB heap) | | | |

Before and after on iOS, measured by the test (layout only, no drawing; both include a 0.5 s wait):

| Tags | master 3dfab2b | fix b775ef9 |
|---|---|---|
| 1,000 | 26.5 s | 0.76 s |
| 2,000 | 147.3 s | (not run) |
| 10,000 | did not finish in 20 min | 3.3 s |

iOS is not worse than Android: it loads 2.7–3.2× faster. Neither platform reuses tag views: every tag gets its own view,
so memory grows with the tag count. At 10,000 tags this means 946 MB on iOS and an OutOfMemoryError on Android.
Expanding 10,000 tags still blocks the main thread for 17.6 s on iOS.

## Re-evaluation (advisor, 2026-12-09): not acceptable yet

The owner asked whether the result above meets expectations. It does not:

- An OutOfMemoryError is a crash, so Android fails at 10,000 tags. The many-animations screen (below) also runs out of
  memory on Android at ×50 (500 sections, about 2,200 animated tags; the stack ends in `SVGAParser.readAsBytes`, one
  decode per view).
- +946 MB on the simulator would very likely get the app killed on a real iPhone.
- The earlier note "reusing views is outside this issue" is withdrawn: the owner asked for view reuse.

Why iOS has no reuse in the menu: its `UICollectionView` has scrolling turned off and is as tall as all its content, inside
a `UIScrollView` (`CYLClassifyMenuViewController.addCollectionView` / `updateViewHeight`). To UIKit every cell is visible, so
all 10,000 exist at once. `CYLTagListView` scrolls its own collection view: at ×50 animations (500 sections) it keeps
about 20–32 cells alive and loads in 1.7 s. Android's `CYLTagListView`, classify menu and filter create one view per tag.

## Scoring rubric: memory, fps, out-of-memory crashes (100)

Any out-of-memory crash or jetsam kill caps the total at 50.

| Area | Points | Pass condition (each measured on iOS and Android) |
|---|---|---|
| Crash | 25 | 10,000 tags and the ×100 animations screen: three full scroll passes, no crash; Android with the default heap (no `largeHeap`) |
| Memory | 35 | Live tag views bounded by the viewport (about 3 screens) at 1,000 and 10,000 tags (15); memory at 10,000 tags at most about +150 MB (1,000 tags cost +95 MB today) (15); no growth after scrolling down and back (5) |
| Fps | 25 | A real-touch fling at 10,000 tags: at least 55 fps and hitch at most 5 ms/s (15); iOS load + expand at most about 5 s (layout alone is 3.3 s) (10) |
| Behaviour | 10 | Selection, fold, badges, reorder, `scrollTo`, accessibility and pause-while-scrolling unchanged; the existing suites green |
| Evidence | 5 | Every number names its harness, before and after in the same table; the real-device row stays UNVERIFIED until a device is connected |

Current score: about 30 / 100 (Android crashes, so the cap applies; iOS memory fails the bound).

## Suggestions (advisor), carried out by the default model

1. iOS menu: print the live cell count, then make the collection view the scroller or a viewport-sized window inside the
   scroll view, so cells are reused.
2. iOS embedded use: keep the self-sizing mode only as an explicit opt-in, documented as "no reuse".
3. Android `CYLTagListView.ContentView`: create views only for frames within `scrollY` ± one screen (frames are computed
   without views already), with a recycle pool per cell type.
4. Android: audit every place that assumes all cells exist (`forEachTagButton`, `cellAt`, play on select, reorder,
   accessibility); state comes from the model, not from views.
5. Android classify menu and multiple filter (they crashed at 10,000): the same windowing, or rebuild them on the list.
6. Recycle and bind: on recycle stop the animation and leave `CYLTagScrollPause`; on bind play again. Retest "icons that
   appear during a scroll wait" on Android, which only becomes real with reuse.
7. SVGA: share decoded data per URL instead of one decode per view (the tab bar session's `CYLAnimatedItemView`).
8. HarmonyOS: after the key fix, move to lazy rendering with reuse (`LazyForEach` / `@Reusable`, if the container allows).
9. Mini program: render only the sections near the viewport.
10. React Native and Flutter: check that the wrapper does not size the native view to its full content height (the same
    trap as the iOS menu).
11. CI gate: a unit test that live views stay under the bound at 10,000 tags, and `liveViews=` in the `CYLPerf` line.
12. Measurement: flings (not only slow drags), three passes, and the same table before and after.

## View reuse and CYLDealloc

CYLDealloc can supply the moments, not the pool. The pool needs the layout (which frames are near the viewport) and
belongs to the list.

- Use what exists: `didEnterScreen` / `didLeaveScreen` (already in `LifecycleEvent`) for a cell's release and replay.
- Begin/end scroll events cannot drive windowing, which needs every offset change.
- Gap found here: CYLDealloc's Android core 1.4.0 has no reporter for a plain `ScrollView`, so `CYLTagScrollPause.kt`
  reports the scroll itself. Request for the CYLDealloc session: a `ScrollView` / `NestedScrollView` scroll reporter in the
  core, optionally with an offset-changed event.

![iOS and Android with 1,000 to 10,000 tags](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-many-tags-ios-android.png)

## Many animated tags: pause while scrolling

The Style tab's "大量动效：滚动暂停（issue #9）" repeats the Animations tab's sections ×1 / 10 / 50 / 100 from
`Example-Shared/Database/cyl_tag_animation_sections.json`. Every engine is kept (Lottie, PAG, Rive, SVGA, GIF); each icon
plays as soon as its tag shows and loops. The core pauses the icons while the user scrolls, and resumes them from the
same frame when the scroll ends. This is on by default (`CYLTagButton.pausesAnimationWhileScrolling`,
`CYLTagListView.pausesAnimationsWhileScrolling`) and works through CYLDeallocBlockExecutor's scroll events: on iOS
`cylObserveScrolling(of:)`, on Android a `LifecycleController` (`CYLTagScrollPause.kt`). A counter at the bottom shows how
many icons play and how many are paused, and every change prints a `CYLAnim` line.

- iOS: `-CYLExampleScreen many-animations-50`.
- Android: `adb shell am start -n com.cyl.classifymenu.example/.menu.CYLManyAnimationsActivity --ei repeat 10`.

Each run is a 4-second drag by a real touch (iOS `axe swipe --duration 4`, Android `adb shell input swipe … 4000`).

| Platform | Repeat | Load | During the drag | After the scroll ends |
|---|---|---|---|---|
| iOS 27.2 simulator (iPhone 18 Pro, Xcode 27.2) | ×50 (500 sections) | 1.7 s | playing 0, paused 23–32; icons that appear start and pause at once | all 32 resume within 9 ms |
| Android 15 emulator (API 35) | ×10 (100 sections, 390 animated tags) | 7.8–8.5 s | playing 0, paused 390 | all 390 resume in the end-of-scroll callback |
| Android 15 emulator (API 35) | ×50 | OutOfMemoryError (`SVGAParser.readAsBytes`) | | |

The Android ×50 crash is the missing view reuse described above. It is not caused by the pause.

## View reuse: results (2026-12-09)

iOS: the classify menu keeps its logical content frame and sizes its collection view to a window (the visible rect ± half a
screen), updated on every layout of its scroll view (`CYLClassifyMenuViewController.updateCollectionWindow`, b52ca20).
Android: `CYLCellRecycler` keeps views only for model frames in a window around the visible area, with a pool per cell
type, in the tag list, the classify menu and the filter (5552945).

| Run (example app) | Before | After |
|---|---|---|
| iOS 27.2 simulator, 1,000 tags | 1.8 s, +95 MB | load 188 ms + expand 269 ms, +7.2 MB, 77 live views |
| iOS 27.2 simulator, 10,000 tags | 18.3 s, +946 MB, 59.4 fps | load 801 ms + expand 2,426 ms, +14.7 MB (12.3 MB after scrolling), 60 fps, hitch 0, 77 live views |
| Android 15 emulator, 1,000 tags | 4.9 s, +117 MB | about 1.3 s, +56 MB, 95 live views, 56–59 fps |
| Android 15 emulator, 10,000 tags | OutOfMemoryError | about 4 s, +29 MB, 95 live views, 59.8 fps, hitch 4 ms/s |
| Android, animations ×50 / ×100 | OutOfMemoryError / not measured | 160 MB / 198 MB total PSS, no crash |

The many-animations screen also offers exactly 1,000 and 10,000 animated tags ("1k" / "10k"):

| Platform | 1,000 animated tags | 10,000 animated tags |
|---|---|---|
| iOS 27.2 simulator | load 775 ms, phys_footprint 66 MB, 20 playing | load 6.2 s, phys_footprint 70 MB, 20 playing |
| Android 15 emulator | load 3.4 s, 142 MB total PSS | load 14.1 s, 302 MB total PSS, no OOM (section headers and cards are not windowed yet) |

Tests: iOS menu 44/44, example 259/259, swift 22/22; Android JVM 316/316 with `CYLTagListViewReuseTest` (10,000 tags, at
most 300 cells); HarmonyOS 261/261. Not done yet: a real-touch fling at 10,000 tags, a real device, Android `androidTest`.

Score with the rubric above (self-assessed, before review): Crash 20 / 25 (no OOM at 10,000 tags or ×100; three full
passes not measured), Memory 33 / 35 (Android growth after scrolling back not measured), Fps 22 / 25 (auto-scroll, not a
real-touch fling), Behaviour 7 / 10 (three Android tests changed to a tall screen; `androidTest` not compiled),
Evidence 4 / 5 (real device UNVERIFIED): **about 86 / 100**, up from about 30.

## Animated icon size and display mode (2026-12-09)

- The small icons in the 10,000-tag screenshot were partly the files' own loop frames (the image-asset Lottie files
  shrink to nothing and bounce back once per second), and partly the slot: an animated icon got the static `imageSize`
  (28 pt in a 44 pt tag) while animation files carry transparent margins.
- Owner decision: with `animationSize` unset, an animated icon beside its title fills the tag's inner height
  (`CYLMenuStyle.resolvedAnimationSize`: `itemHeight` minus the top and bottom content insets, never smaller than
  `imageSize`). 44 pt tag → 34 pt (was 28); the default style → 20 pt (was 14). iOS, Android, HarmonyOS, mini program.
- The display mode follows CYLTabBarController's `tabBarItemAnimationViewContentMode()` (iOS,
  `CYLTagButton.animationContentMode`); its default implementation is aspect fit, so the default look is unchanged.
