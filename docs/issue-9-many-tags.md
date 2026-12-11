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

| # | Criterion | Result (simulator, Debug) | Android (Windows emulator) | Flutter (Android) | React Native (Android) | HarmonyOS | Mini program |
|---|---|---|---|---|---|---|---|
| A1 | Scrolling measures no tag (test) | 0 size requests while scrolling, 1,000 and 10,000 tags | frames from the model; `CYLViewReuseTest` / `CYLMenuAndFilterReuseTest`: cells bounded while scrolling 10,000 tags | native list (Android) | native list (Android) | not measured | not measured |
| A2 | Load + expand: each tag measured once per pass (test), time linear in the tag count (example) | test: 26.5 s → 0.76 s at 1,000 tags; example: 1.8 s at 1,000, 18.3 s at 10,000 (10×) | 10,000 tags: load + expand 1.6–2.3 s (GPU emulator) | 10,000 tags: 2.8 s (fill) / 3.0 s (in a Flutter scroll view) to the first content height | 10,000 tags: 1.0 s (fill) / 0.9 s (in a `ScrollView`) to the first content height | not measured | not measured |
| A3 | Scroll hitch ratio under 5 ms/s (Apple's "good" band) at 1,000 tags | 0.0 ms/s, 60 fps | 10,000 tags: 59.8–60 fps, hitch 0–4.1 ms/s (`CYLPerf`) | flings at 10,000: p50 17 ms, p99 19–34 ms | flings at 10,000: 58–61 fps, p50 17 ms, p99 17–18 ms | not measured | not measured |
| A4 | A real device (Instruments, about 1,200 tags) | UNVERIFIED: no device connected | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED | UNVERIFIED |

Harness of the non-iOS columns: AVD `CYL_Second_API_37` (Android 17, API 37), `-gpu host`, Debug; Flutter 3.50.0 example with
`--dart-define=CYL_PERF_TAGS=10000` (`many_tags_page.dart`, the same data as the native many-tags screens); flings are three
passes of 15 + 15 `adb shell input swipe` between y = 700 and y = 2000.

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

| Area | Points | Pass condition (each measured on iOS and Android) | Android (Windows) | Flutter (Android) | React Native (Android) | HarmonyOS | Mini program |
|---|---|---|---|---|---|---|---|
| Crash | 25 | 10,000 tags and the ×100 animations screen: three full scroll passes, no crash; Android with the default heap (no `largeHeap`) | 25: no crash (10,000 tags, ×100, 10,000 animated tags, five reloads) | 10,000 tags, both modes, three passes: no crash (animations screen not measured) | 10,000 tags, both modes, three passes: no crash (animations screen not measured) | not measured | not measured |
| Memory | 35 | Live tag views bounded by the viewport (about 3 screens) at 1,000 and 10,000 tags (15); memory at 10,000 tags at most about +150 MB (1,000 tags cost +95 MB today) (15); no growth after scrolling down and back (5) | 35: bounded; PSS under 101 MB; flat over passes and reloads | views 1,510 → 2,055 (fill) / 1,507 → 2,020 (scroll view); PSS 257–277 MB, +11 to +20 MB over three passes | views 1,509 → 2,063 (fill) / 1,511 → 2,068 (`ScrollView`); PSS 97–110 MB, flat after pass 1 | not measured | not measured |
| Fps | 25 | A real-touch fling at 10,000 tags: at least 55 fps and hitch at most 5 ms/s (15); iOS load + expand at most about 5 s (layout alone is 3.3 s) (10) | 23: p95 18 ms, 59.8 fps; load + expand 1.8 s | flings p50 17 ms; 50–58 fps after the first pass | 58–61 fps, p50 17 ms, p99 18 ms in both modes | not measured | not measured |
| Behaviour | 10 | Selection, fold, badges, reorder, `scrollTo`, accessibility and pause-while-scrolling unchanged; the existing suites green | 8: JVM 322/322 + new tests; reordering by hand not re-checked | Dart tests 4/4 (content mode); the in-scroll-view mode was blank after scrolling, fixed (`hostVisibleRect`) | Jest (src) 10/10, tsc clean; the `ScrollView` mode shows the tags after scrolling (native scroll ancestor: no fix needed) | not measured | not measured |
| Evidence | 5 | Every number names its harness, before and after in the same table; the real-device row stays UNVERIFIED until a device is connected | 5 | 5 | 5 | 0 | 0 |

Current score: about 30 / 100 (Android crashes, so the cap applies; iOS memory fails the bound).

> Superseded (2026-12-09): this score predates view reuse. For the non-iOS platforms see "Non-iOS status (advisor,
> 2026-12-09)" at the end; for iOS see "Score (iOS part of the rubric, this harness)".

## Suggestions (advisor), carried out by the default model

> Superseded (2026-12-10): see "Re-evaluation and next optimization plan (2026-12-10)" at the end of this page.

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

## Android on the Windows emulator: baseline, branch head and the ports (Windows session, 2026-12-09)

The Windows session re-measured the Android part of the rubric on its own machine. It found two costs while scrolling and
one memory gap that the view reuse (5552945) still had, and ported fixes on top of `CYLCellRecycler`:

| Change | Where |
|---|---|
| `displayedTitleForTitle` skips the grapheme split when nothing can be cut. `Regex("\X")` builds an ICU break iterator per call: about 48 % of main-thread time while binding tags (simpleperf, call graph) | `CYLMenuStyle.kt` |
| A recycled cell sets `isPressed` only when it was pressed: the setter redraws the whole tag appearance and asks for a layout | `CYLTagListView.kt`, `CYLClassifyMenu.kt`, `CYLMultipleFilter.kt` |
| The recycler holds back the host's layout requests while it binds cells (`holdLayout`). Each bind laid out every frame again | `CYLCellRecycler.kt` and its three hosts |
| Tag list: headers, inline fold cells, footers and glass boards exist only for the sections near the window (`didUpdate` → `updateSectionViews`); glass boards and fold cells are pooled | `CYLTagListView.kt` |
| Tests: the classify menu and the filter at 10,000 tags (cells bounded while scrolling to the end and back; a reused cell reports its own item; a tap selects through the model); a tag list with 1,000 sections keeps its views bounded and makes a far section's header after `scrollToSection`. The unit tests run with a 2 GB heap: the combined suite ran out of 512 MB | `CYLMenuAndFilterReuseTest.kt`, `build.gradle.kts` |

Harness: AVD `CYL_Second_API_37` (Android 17, API 37, x86_64), default heap (`heapgrowthlimit` 192m, no `largeHeap`), Debug,
Gradle 9.3.1 / JDK 17, Windows 11.
- "SW" is `-gpu swiftshader_indirect`. "GPU" is `-gpu host`, a fresh boot per build, 60 s idle, then one warm-up launch. Later
  runs in the same boot slow down, especially after the animations screen, so each row is an early run of its boot.
- `CYLPerf` is the example's own line: a Choreographer-driven scroll, 4 s at 2,000 dp/s.
- A fling run is three passes of 12 `adb shell input swipe` flings down and 12 up.
- Frame times come from `dumpsys gfxinfo` and memory from `dumpsys meminfo` (TOTAL PSS after load, then after each pass).

| Screen | d82efe49 (before the reuse) | 61452ee5 (branch head) | Ports (this commit) |
|---|---|---|---|
| 10,000 tags, SW | **OutOfMemoryError** | | |
| 10,000 tags, GPU, `CYLPerf` | | 60 fps, hitch 0, load + expand 3.4 s, 95 views | 59.8 fps, hitch 4.1 ms/s, load + expand 1.8 s, 95 views |
| 10,000 tags, GPU, fling | | median 31 ms, p95 46 ms, janky 14.6 %; PSS 101 → 105 → 122 → 104 MB | median 17 ms, p95 18 ms, janky 2.0 %; PSS 92 → 95 → 93 → 101 MB |
| 1,000 tags, GPU, fling | median 17 ms, janky 4.3 %; PSS 209 → 181 MB | | |
| Animations ×50 / ×100, SW | **OutOfMemoryError** both | | |
| Animations ×100, GPU, fling | | load 5.9 s; PSS 226 → 307 → 316 → 362 MB; median 89 ms | load 3.3 s; PSS 154 → 258 → 284 → 332 MB; median 73 ms |
| 10,000 animated tags, GPU | | load 11.4 s; PSS 290 → 374 MB (third run of its boot) | load 5.8 s; PSS 141 → 228 MB (third run of its boot) |

No run of the head or of the ports crashed: 10,000 tags, ×100 animations and 10,000 animated tags each took three fling
passes. Android unit suite: 320 / 320.

### Score (Android part of the rubric, Windows harness)

| Area | Points | Result |
|---|---|---|
| Crash | 25 / 25 | Three fling passes, with no crash, on 10,000 tags, ×100 animations and 10,000 animated tags; default heap |
| Memory | 32 / 35 | Views bounded: 95 tag cells, section views only near the screen (15). 10,000 tags under 101 MB PSS (15). No growth on plain tags, but the animated screens keep growing in native memory (2 / 5) |
| Fps | 23 / 25 | 10,000 tags: 59.8 fps, fling p95 18 ms on the GPU emulator, not a device (13 / 15). Load + expand 1.8 s (10) |
| Behaviour | 8 / 10 | Unit suite green; contact-list reordering not re-checked by hand on the emulator |
| Evidence | 5 / 5 | Same harness for every column; the device row stays UNVERIFIED |
| **Total** | **93 / 100** | |

Open (TODO):
- Animated tags grow in native memory pass after pass, and a fling frame takes 70–150 ms. This was there before the reuse:
  ×10 grew 415 → 582 MB on d82efe49.
- A software-emulator profile showed decoding per view in CYLTabBarController's `CYLAnimatedItemView`
  (`SVGAParser.readAsBytes`) and about 9 % of main-thread time in `CYLAnimatedItemResources.id` / `cyl_getTag`. simpleperf
  was refused on the GPU boots. Request for the tab bar session (suggestion 7): share decoded data per URL and cache the
  resource ids.
- A real Android device.

## Android: fast scrolling on the many-animations screen (Windows session, 2026-12-09)

The owner asked for a fast-scroll frame-rate test of the many-animations screen (×50, 2,200 animated tags).

Harness: AVD `CYL_Second_API_37` (API 37, 60 Hz), `-gpu host`, one fresh boot per build, a warm-up launch, then on
`CYLManyAnimationsActivity --ei repeat 50`:
- a pass is 15 fast flings down and 15 up (`input swipe … 60`, no pause), three passes;
- fps is frames rendered (`dumpsys gfxinfo`, reset per pass) divided by the time of the flings;
- memory is TOTAL PSS from `dumpsys meminfo`.

Causes found with simpleperf (call graphs, software-GPU boot) and a temporary log of layout requests:
- **×1 (44 tags, no cell bound while scrolling):** the main thread is only 9 % busy. The CPU goes to the animation engines'
  threads (`Thread-2` 52 %, PAG's `tgfx`), the RenderThread (31 %) and Lottie drawing. Even this screen scrolls at only about
  45–52 fps on this emulator: that is the engines' ceiling.
- **×50:** a third of the main thread was `CYLTagListView.onMeasure`. Each pass measured all 500 section titles again
  (`heightThatFitsWidth` → `headerHeight` → `wrappedTextHeight`) and every frame (`computeFrames`).
  - The passes came from layout requests: 17 of 19 in ten flings came from `CYLAnimatedItemView.updateIcon` →
    `ImageView.setImageDrawable`, when an animation finishes loading (CYLTabBarController).
  - One came from `CYLTagButton.updateAppearance` → `TextView.setMaxLines` on a press, which asks for a layout even when the
    value does not change.
- **Fix:** a layout request from a tag cell, an inline fold cell or a glass board now stops at the list's content. Only that
  child is measured and placed again, at its model frame. Changes made by the list itself (rebuild, refresh, a drop) and
  requests from headers, footers or the add-item view still lay out the whole list.
- **Test:** `CYLMenuAndFilterReuseTest.aTagsOwnLayoutRequestDoesNotLayOutTheWholeList`. A tag's request does not mark the
  list, the tag is laid out again at the same frame, and a style change still widens the tags.

| ×50, fast flings | e9756259 | this commit |
|---|---|---|
| Pass 1 | 44 fps; frame time p50 23 ms, p90 48 ms, p99 650 ms | 45 fps; p50 23 ms, p90 42 ms, p99 500 ms |
| Pass 2 | 43 fps; p50 25 ms, p99 550 ms | 43 fps; p50 18 ms, p99 150 ms |
| Pass 3 | 31 fps; p90 125 ms | 16 fps; p50 48 ms, p90 117 ms |
| PSS after load → after pass 3 | 158 → 335 → 523 → 588 MB | 149 → 256 → 320 → 348 MB |

Reading:
- Fast scrolling holds about 43–45 fps for two passes, close to the ceiling of the engines (×1: 45–52 fps).
- Both builds slow down by the third pass while their memory grows: the animation engines' native memory grows with every
  bind and is not given back during the scroll.
- With this commit the memory grows less (348 MB instead of 588 MB) and the worst frames of pass 2 are shorter (p99 150 ms
  instead of 550 ms).
- A forced GC to separate a real leak from late freeing was not possible: `kill -10` from the shell is refused.

Open (TODO):
- CYLTabBarController's `CYLAnimatedItemView`: decode once per animation and share it between views, give native memory back
  when a view is recycled, and skip `setImageDrawable` when the icon did not change (request for the tab bar session).
- `CYLTagButton.updateAppearance` (Mac session): call `setMaxLines` only when the value changes.
- A real device.

## iOS CI gate on live cells, and a test harness that never laid out (Mac session, 2026-12-09)

- Gate (suggestion 11): `CYLLargeDataScrollTests.testClassifyMenuWithTenThousandTags` now asserts, at 10,000 tags, fewer
  than 1,000 cells made at load, the collection window over the visible rect after the 4 s drive, and between 1 and 300 live
  cells. The multiple filter's test already bounded its load cells. Android has the same gates (`CYLTagListViewReuseTest`,
  `CYLMenuAndFilterReuseTest`), and both `CYLPerf` example lines already print `liveViews=`.
- Harness bug found by the gate: the test window was `UIWindow(frame:)` with no window scene. It was never shown, so no
  layout pass ran while the driver scrolled. The collection window stayed at the top (frame y 0 at offset 8,000), and the
  scroll numbers of this test left out every layout. The window now joins the host app's scene. The core was right: one
  forced layout moved the window to y 7,578.
- With layout running (iOS 27.2 simulator, iPhone 18 Pro, `CYL ClassifyMenu TODO`, Debug, 4 s at 2,000 pt/s):

| Test, 10,000 tags | Load | Cells at load | While scrolling | Frames |
|---|---|---|---|---|
| Classify menu | 3,432 ms | 39 | 0 size requests, 270 cells bound | 240, 60.0 fps, hitch 0, longest 16.7 ms |
| Multiple filter | 714 ms | 56 | 0 size requests, 338 cells bound | 240, 60.0 fps, hitch 0, longest 16.7 ms |

- Android follow-ups of the Windows sections done by the Mac session: `CYLTagButton.updateAppearance` sets `maxLines` only when
  it changes (c0c9ef6); `androidTest` compiles and runs (`AnimationContentModeTest`, 1/1 on emulator-5562, f1f6c72).

## React Native and Flutter wrappers (suggestion 10, Mac session, 2026-12-09)

- Both wrappers fill the size their parent gives them and scroll inside by default, so the native reuse applies.
- Only sizing the view to its content gives every tag a live view: Flutter `CylTagListView(sizesToContent: true)`, and
  React Native `style={{ height }}` fed by `onContentHeightChange` inside a `ScrollView`. That is the trap of the iOS menu
  before b52ca20.
- The React Native example's tag list page does this, with a few demo tags. The classify page caps the height at half the
  window.
- Both APIs now say so in their doc comments: fine for a short list; a long one keeps the default.

## Android: leaked lists, and fast scrolling re-measured (Windows session, 2026-12-09)

**Correction to the section above.** The "fast scrolling on the many-animations screen" runs swiped from y = 300, on the
count-button bar. The bar scrolls sideways, so a vertical swipe still clicked "×50", and the screen loaded a new list in
the middle of a pass. The long frames, the third-pass slowdown and the memory growing "pass after pass" came from those
reloads and from the leak below. The runs here swipe between y = 700 and y = 2000, and each run checks that the list loaded
once.

**Leak: no removed tag list was ever freed.** Reloading ×50 five times added 674 views per reload (`dumpsys meminfo`
"Views", unchanged after a forced GC). Heap dumps (`am dumpheap`, a small HPROF reader for the shortest paths from GC
roots) found four holders in CVCM, each a long-lived object referring back to the list:

| Holder | Fix |
|---|---|
| `configurationSources`, a static WeakHashMap whose value (the configuration data source) held its key (the list) as `owner` | The source holds the list weakly; the list keeps the source through `menuDataSource` |
| `CYLTagScrollPause.pausers`, a static WeakHashMap whose value held its key (the scroll view) | The pauser lives in the scroll view's tag (`R.id.cyl_tag_scroll_pause`) |
| CYLDeallocBlockExecutor's static registries (owners weak, callbacks strong) → the scroll-pause callbacks, which captured the pauser | The callbacks reach the pauser through a `WeakReference`. Not a CYLDealloc bug: a callback must not capture its owner strongly (see docs/todo/20261209/cyldealloc-callback-capture.md) |
| The callout's `OnScrollChangedListener`, added in the constructor and never removed, so it moved into the window's tree observer | Added in `onAttachedToWindow`, removed in `onDetachedFromWindow` |

After those, the last holders were messages queued by CYLTabBarController's `CYLRiveTabBarItemAnimationView`: its loop
re-posts itself after the view leaves the window. The list now stops its tags' animations when it leaves the window, and
plays them again when it comes back (with `playsAnimationsOnDisplay`). The fix in the engine belongs to the tab bar request.

Test: `CYLTagListConfigurationLeakTest`. A list made from a configuration is garbage-collected. It fails without the first
three fixes, which run without a window; the callout listener and the Rive loop need a window and were checked on the
emulator. Android unit suite 322/322.

Harness: AVD `CYL_Second_API_37` (API 37, 60 Hz), `-gpu host`, fresh boot per build, Debug.

| ×50, five reloads (one boot, same order) | c0c9ef6c | this commit |
|---|---|---|
| Views after load → after each reload | 701 → 1,375 → 2,049 → 2,723 → 3,397 → 4,071 | 701 every time |
| PSS after load → after the fifth reload → after a GC | 157 → 348 → 354 MB | 124 → 177 → 151 MB |

| Fast flings, 3 passes (fresh boot each) | c0c9ef6c | this commit |
|---|---|---|
| ×1 (44 tags) | 53 / 60 / 60 fps; p50 22–28 ms | 55 / 60 / 62 fps; p50 22 ms |
| ×50 (2,200 tags) | 26 / 22 / 26 fps; p50 32–34 ms; janky 59–61 % | 25 / 23 / 27 fps; p50 30–34 ms; janky 52–57 % |
| ×50 memory over the passes | 148 → 247 MB, views about 1,150 | 153 → 223 MB, views about 1,130 |

What the numbers say:
- Within one list, memory and views stay bounded on both builds; the growth seen before came from reloads.
- The ×1 screen scrolls at 60 fps, so the animation engines are not a ceiling there. ×50 runs at about 25 fps. Its cost is
  binding cells while flinging: each newly shown tag loads and starts its animation (Lottie parse, SVGA decode, PAG and
  Rive setup) on the main thread. The scroll pause stops playback, but not loading.

Open (TODO):
- ×50 fling frame rate. Two possible fixes:
  - in CVCM, load a cell's animation only once the fling slows down or ends, showing the static icon meanwhile; this changes
    what a fast fling shows, so it is the owner's decision;
  - in CYLTabBarController, decode once per URL and share the result.
- CYLTabBarController request (Mac session's draft): `CYLRiveTabBarItemAnimationView` stops its loop when it leaves the window.
- Contact-list reordering by hand on the emulator; a real device.

## iOS: three real-touch fling passes (suggestion 12, Mac session, 2026-12-09)

Harness: iOS 27.2 simulator, iPhone 18 Pro (`CYL ClassifyMenu TODO`), Debug, Xcode 27.2, example at 90dc6e0, clean build.
- A pass is 12 `axe swipe` flings down and 12 up (0.08 s each, 0.25 s apart), real touch events through the simulator.
- Memory is `phys_footprint` from `footprint <pid>`, read after load and 2 s after each pass.

| Screen | After load | Pass 1 | Pass 2 | Pass 3 | Crash |
|---|---|---|---|---|---|
| 10,000 tags (`many-tags-10000`, after its auto run: 60.0 fps, hitch 0, 77 live views) | 44 MB | 46 MB | 46 MB | 46 MB | none |
| ×100 animations (`many-animations-100`, 4,400 tags, 39 playing) | 59 MB | 104 MB | 97 MB | 97 MB | none |

- Memory stays flat after the first pass on both screens, including after scrolling back to the top: no growth on iOS.
  Android's growth on animated screens was the leaked lists the Windows session is fixing.
- Not measured: fps during the touch flings (the example counts frames only in its own auto run). Not done: a real device.

### Score (iOS part of the rubric, this harness)

| Area | Points | Result |
|---|---|---|
| Crash | 25 / 25 | Three passes with no crash at 10,000 tags and ×100 animations |
| Memory | 35 / 35 | 77 live views (15); +14.9 MB at 10,000 tags (15); flat after scrolling back (5) |
| Fps | 23 / 25 | Auto-scroll 60.0 fps, hitch 0, also in the unit test now that it lays out; touch-fling fps not counted (13 / 15). Load + expand 0.9 + 2.6 s (10) |
| Behaviour | 10 / 10 | Menu 44/44, example 259/259, swift 22/22; live-cell gate in CI |
| Evidence | 4 / 5 | One harness per table; the real-device row stays UNVERIFIED |
| **Total** | **97 / 100** | Self-assessed; Android (Windows harness) 93 / 100 |

## Animated icon content mode: CVCM's own open API (owner, 2026-12-09)

CYLAnimatedItemView has no content-mode API: `reloadAnimation()` passes a fixed fit (iOS `.scaleAspectFit`, Android
`FIT_CENTER`) to its `animationSource`. CVCM therefore has its own API, shaped like CYLTabBarController's open
`tabBarItemAnimationViewContentMode()`.

| Way in | iOS | Android | React Native | Flutter | HarmonyOS | Mini program |
|---|---|---|---|---|---|---|
| Value | `CYLMenuStyle.animationContentMode` (nil = follow) | same name, `ImageView.ScaleType?`; configuration key `CYLMenuStyleAnimationContentMode` | `style.animationContentMode` (`CylTagAnimationContentMode`) | `style.animationContentMode` ([CylTagAnimationContentMode.name]) | `CYLMenuStyle.animationContentMode` (`ImageFit`: Contain / Cover / Fill); key `CYLMenuStyleKey.animationContentMode` | TODO |
| Subclass / host | open `tagItemAnimationViewContentMode()` on `CYLTagListView`, `CYLClassifyMenuViewController`, `CYLMultipleFilterController`, `CYLTagButton` | the same four | prop `animationContentMode` (the host's choice; a JS component has no subclass to override) | parameter `animationContentMode`, or a subclass overriding the widget's `tagItemAnimationViewContentMode()` | `tagItemAnimationViewContentMode()` on `CYLTagButton`, `CYLTagListState`, `CYLClassifyMenuViewController`, `CYLMultipleFilterController` (classes, so a subclass overrides it); interface `CYLTagAnimationContentModeProviding` | TODO |
| Native half | | | Android: `CylHostedTagListView` overrides the open method (this commit); iOS: Mac session | Android: `CylHostedTagListView` (this commit); iOS: Mac session | no visible effect yet: the vendored `CYLAnimatedItemView` draws with a fixed `ImageFit.Contain` (tab bar request item 7); no tab bar step (`cyltabbar` has no `tabBarItemAnimationViewContentMode()`) | |

- Default implementation, one chain: the injected value, else the tab bar controller's `tabBarItemAnimationViewContentMode()`,
  else aspect fit / `FIT_CENTER`. Unset means "follow the tab bar" (decision, owner can overrule).
- A tag uses the value injected in its own style first (a section's style can differ from its list's), then asks its nearest
  host (iOS responder chain; Android parent views, then the fragment), then the default. The view is made again only when the resolved mode changes (window, host, style).
- Names map across platforms: aspectFit = FIT_CENTER, aspectFill = CENTER_CROP, scaleToFill = FIT_XY. These are the modes every
  engine draws (Lottie, PAG, Rive, SVGA, GIF). "center" has no name: PAG and Android's GIF and Rive draw it as aspect fit.
- Tests: iOS example 260/260 (`testAnimatedIconContentModeCanBeInjected`: style value, configuration key, host subclass,
  views remade); menu 44/44, swift 22/22. Android JVM 323/323; device test on emulator-5562: the views Lottie, GIF and SVGA
  make carry the tab bar's mode, then the injected one.
- Limits:
  - iOS: `animationSource` exists only with the animation engine. SwiftPM always builds it. The CocoaPods spec now depends
    on `CYLAnimatedItem/Engine` (the factory, no animation library) and sets CYL_ANIMATION_ENGINE_AVAILABLE, so the React
    Native iOS example (CocoaPods) applies the mode too.
  - The Android configuration key waits for `CYLTagListViewConfiguration.kt` (held by the Windows session).
  - HarmonyOS and the mini program wait for the tab bar.
  - An app that sets its own `animationSource` replaces CVCM's and loses the mode.
- Request for the tab bar (not sent): an open content-mode method on CYLAnimatedItemView on every platform
  (docs/todo/20261209/, item 7).

### Content mode: evidence (2026-12-09)

![Content modes on iOS: aspectFit, aspectFill, scaleToFill with a wide PAG file, a Lottie file and a GIF · iOS 27.2 simulator, iPhone 18 Pro, Xcode 27.2 · 3a4cb33 · 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-animation-content-modes-ios.png)

- The wide PAG file shows the three modes: aspectFit letterboxes, aspectFill crops to the square slot, scaleToFill stretches.
  Square icons (Lottie, GIF) look the same in all three.
- Engine mappings read in CYLTabBarController 1.101.1: PAG (iOS switch, Android scale mode), Rive (iOS `contentMode` → fit,
  Android Fit), GIF (Android matrix), SVGA and Lottie (scale type / content mode) all honour the three names.
- React Native iOS (CocoaPods, `USE_FRAMEWORKS=static`): `pod install` resolves CVCM → `CYLAnimatedItem/Engine`; the build
  compiles CVCM with `-DCYL_ANIMATION_ENGINE_AVAILABLE` and the app binary contains `CYLTagAnimationSource`, so the real path is
  in the CocoaPods build. BUILD SUCCEEDED on the iOS 27.2 simulator.
- Tests: iOS example 262/262 (injection, configuration with list and section styles, precedence, names, screenshot), menu 44/44,
  swift 22/22; Android JVM 324/324 (style, host subclass, tag before host, classify menu fragment as host, names); Android
  device test (emulator-5562, API 35): Lottie, GIF and SVGA views made with the tab bar's mode, then the injected one.
- Open: the Android configuration key (after the Windows push of the leak fix), Flutter iOS not built in this round.

### iOS fling screenshots (suggestion 12)

![10,000 tags after three fling passes · iOS 27.2 simulator, iPhone 18 Pro · 90dc6e0 · 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-ios-fling-10000.png)
![×100 animations after three fling passes (back at the top) · iOS 27.2 simulator, iPhone 18 Pro · 90dc6e0 · 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-ios-fling-anim100.png)

Correction (Windows session, 2026-12-09): the Android fast-scroll numbers above that quote a "×1 ceiling of 45–52 fps" were
measured with swipes that started on the count bar and reloaded the list. Re-measured below the bar on fresh boots: ×1 about
60 fps (the engines are not a ceiling), ×50 about 25 fps; the cost at ×50 is loading each newly bound tag's animation on the
main thread.

## Flutter and React Native on Android: 10,000 tags, and the content mode ported (Windows session, 2026-12-09)

**Flutter (Android).** The example has a measuring page: `lib/many_tags_page.dart`. It opens with
`--dart-define=CYL_PERF_TAGS=10000`, adds `--dart-define=CYL_PERF_MODE=content` to place the list in a Flutter scroll view at
its content height, and prints a `CYLPerf` line. Harness: AVD `CYL_Second_API_37`, `-gpu host`, Flutter 3.50.0, Debug APK;
three fling passes (15 + 15 swipes between y = 700 and y = 2000).

| 10,000 tags | Fill (the list scrolls itself) | In a Flutter scroll view, before | In a Flutter scroll view, after the fix |
|---|---|---|---|
| Load (to the first content height) | 2,804 ms | 2,914 ms | 3,016 ms |
| Views (meminfo) after load → pass 3 | 1,510 → 2,055 | 1,510 → 1,510 | 1,507 → 2,020 |
| PSS after load → pass 3 | 260 → 271 MB | 256 → 269 MB | 257 → 277 MB |
| Flings, passes 1 / 2 / 3 | 32 / 53 / 53 fps; p50 17 ms, p99 34 / 19 / 19 ms | 34 / 35 / 35 fps | 50 / 50 / 58 fps; p50 17 ms, p99 34 / 34 / 19 ms |
| What shows after scrolling | the tags | **blank** | the tags (screenshot checked: tags 449–483 after six flings) |

- No out-of-memory crash in either mode. Fill mode was already fine: the native list scrolls itself, and its reuse applies.
- In a Flutter scroll view, the native list is as tall as its content and Flutter scrolls it outside the native view tree. The
  list could not see that scroll, kept the first screen's tags, and showed blank space below. That is what view reuse
  changed for this mode: before reuse it made every tag, and ran out of memory at 10,000 tags.
- Fix:
  - `CYLTagListView.hostVisibleRect` (new, Android only): the visible part, given by the host.
  - The Dart widget sends its visible part (`setVisibleRect`) on every scroll of the enclosing `Scrollable`, and the plugin
    sets it.
  - Test: `CYLMenuAndFilterReuseTest.aHostThatScrollsTheListTellsItWhatIsVisible`.
  - iOS needs no counterpart: a Flutter platform view there is a real UIView inside the scroll view.

**Content mode on React Native and Flutter** (the iOS / Android design of 1a842d55, three names). Each step is asked only if
the one before gives no mode:

1. A tag's style value, from configuration key `style.animationContentMode`.
2. The host: the React Native prop `animationContentMode`, or the Flutter parameter `animationContentMode` / an override of
   the widget's `tagItemAnimationViewContentMode()`.
3. The tab bar controller's `tabBarItemAnimationViewContentMode()`.
4. Aspect fit.

On Android both wrappers host the list in a `CylHostedTagListView`, whose open `tagItemAnimationViewContentMode()` returns
the wrapper's mode before the library default; a change rebinds the tags, so their animation views are made again.

- Android also got the configuration key `CYLMenuStyleAnimationContentMode`: names only, any case. Test:
  `CYLTagAnimationContentModeConfigurationTest`, 2/2 (unknown names and numbers are ignored). The api-map entry is set.
- Flutter: Dart tests 4/4 (`test/animation_content_mode_test.dart`: creation parameter, null by default, subclass
  override, names). The Android plugin compiles in the example build.
- React Native: the codegen spec, the TypeScript type and prop, the Android view and manager, and a Jest test are written.
  **Not run or built yet**: the package has no `node_modules`, and the disk had about 3 GB free.
- The tab bar's own React Native and Flutter packages expose no `tabBarItemAnimationViewContentMode()` in JS/Dart. Step 3
  comes from the native tab bar controller, when the app has one.

Open (TODO):
- React Native: install, run Jest, build the Android example, and measure 10,000 tags (fill, and inside a `ScrollView` with
  `onContentHeightChange`).
- HarmonyOS: the content-mode API in the CVCM modules (value + host method; no visible effect until the tab bar's
  `CYLAnimatedItemView` takes a mode), suggestion 8 (lazy rendering), and a 10,000-tag page.
- Mini program: suggestion 9 (viewport rendering), the content mode, and a measuring page.
- Flutter: the ×100 animations screen and 10,000 animated tags; a runtime mode change checked on screen.

## HarmonyOS: the content-mode API (Windows session, 2026-12-09)

- The same order as iOS and Android. Each step is asked only if the one before gives no mode:
  1. the tag's `CYLMenuStyle.animationContentMode` (`ImageFit`), from configuration key `animationContentMode` (three names,
     any case; anything else ignored);
  2. the host's `tagItemAnimationViewContentMode()`: `CYLTagListState`, `CYLClassifyMenuViewController` and
     `CYLMultipleFilterController`, which are classes, so a subclass overrides it; the tag reaches its list through
     `CYLTagButton.contentModeHost`;
  3. no tab bar step: `cyltabbar` has no such API;
  4. `ImageFit.Contain`.
- On HarmonyOS the items of the classify menu and the filter (`CYLIndexPathButton`) draw no animated icon, so only the tag
  list asks its host. The two controllers keep the method so the API is the same on every platform.
- No visible effect yet. CYLTabBarController's `CYLAnimatedItemView` (vendored, not edited) draws with a fixed
  `ImageFit.Contain`; tab bar request item 7 asks for a mode.
- Tests: `entry/src/test/TagAnimationContentMode.test.ets`, 3/3. Local suite 264/264 (`harmony/scripts/unit-test.sh`, after an
  `ohpm install` that brought the renamed `cyl-*` modules into `entry/oh_modules`).
- Parity (docs/harmony.md): the 8 new rows are mapped. Score 95.8 → 96.5 / 100 (1032 / 1069).


## React Native iOS example on Swift Package Manager (Mac session, 2026-12-09)

Owner: "remove pod install use spm instead". The React Native example's iOS project no longer uses CocoaPods.
- Set up with React Native 0.88's `npx react-native spm add --deintegrate`. Xcode resolves React Native's prebuilt frameworks,
  the component (`react-native-cyl-tag-list/ios/Package.swift`, hand-written), the core from this repository and
  `example/ios/CYLTabBarTraits` (Lottie, Rive, SVGA). No `pod install`, no workspace. `example/ios/Podfile` stays as a marker
  with no pods: the React Native CLI finds an app's iOS project only by its Podfile.
- The component is three SwiftPM targets: the Swift bridge, the Objective-C++ Fabric view, and the protocol
  `CylTagListBridging` between them (an Objective-C++ file cannot import a Swift module without C++ modules).
- Evidence (c2df92d, iPhone simulator CB9BDA60, iOS 27.2, Xcode 27.2): Debug and Release build; the app's debug dylib has 32
  `CYLTagAnimationSource` symbols (the content-mode path is compiled in), the bridge, Rive and SVGA. Release launches and draws
  the Lottie, Rive and SVGA tags and the tab bar:
  ![React Native iOS example on SwiftPM, Release, iOS 27.2 simulator, 2026-12-09, c2df92d](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue9-rn-ios-spm-launch-c2df92d.png)
- Supersedes the earlier CocoaPods evidence above ("verified in the React Native iOS build" with
  `-DCYL_ANIMATION_ENGINE_AVAILABLE`): that was the CocoaPods build. `CylTagList.podspec` stays for CocoaPods users; this
  change was not rebuilt with CocoaPods (the example has no Podfile pods any more).
- Not yet: the published npm package resolves the core from the mirror `CollectionViewClassifyMenu-Swift` from 1.0.6, which
  is not released yet (1.0.5 lacks `tagItemAnimationViewContentMode()`).

## React Native on Android: 10,000 tags (Windows session, 2026-12-09)

The example has a measuring page: `example/src/ManyTagsPage.tsx`, the same data as the native and Flutter pages.
`MainActivity` passes `adb shell am start -n cyltaglist.example/.MainActivity --ei cylPerfTags 10000 [--es cylPerfMode content]`
as launch options, read by `src/Root.tsx`; the page logs a `CYLPerf` line (logcat `ReactNativeJS`).

Harness: release APK (x86_64), React Native 0.88, AVD `CYL_Second_API_37`, `-gpu host`, three fling passes.

| 10,000 tags | Fill (the list scrolls itself) | In a `ScrollView`, sized by `onContentHeightChange` |
|---|---|---|
| Load (to the first content height) | 1,040 ms | 940 ms |
| Views after load → pass 3 | 1,509 → 2,063 | 1,511 → 2,068 |
| PSS after load → pass 3 | 100 → 108 MB | 97 → 110 MB |
| Flings, passes 1 / 2 / 3 | 58 / 60 / 60 fps; p50 17 ms, p99 18 ms | 59 / 61 / 61 fps; p50 17 ms, p99 18 ms |
| What shows after scrolling | the tags | the tags (screenshot: tags 454–491 after six flings) |

- No out-of-memory crash, and live views stay bounded in both modes. Unlike Flutter, the `ScrollView` mode needs no host
  rect: React Native's `ScrollView` is a native Android scroll view, so the list's window follows its ancestors' scroll.
- Tests: Jest (src) 10/10, including the `animationContentMode` prop and style key; tsc clean.
- The two `animationContentMode` entries in `CylTagLayoutKeys`, one from each session, are merged into one.
- Windows build notes: the release build of `@op-engineering/op-sqlite` (CMake) fails to link libc++ when the Android SDK
  path has a space (`C:/Users/Chen Yilong/...`). Build with `ANDROID_HOME=C:/AndroidSdk` (a junction to the SDK) and from a
  folder without spaces.

Open (TODO): the animated-tag screens on React Native, and a runtime change of the `animationContentMode` prop checked on
screen. The example's section titles still say "pod …". They come from the shared
`Example-Shared/Database/cyl_tag_animation_sections.json` and are localization keys on every platform, so renaming them
(SwiftPM traits) is a separate, cross-platform change.

## Non-iOS status (advisor, 2026-12-09)

> Superseded (2026-12-10): see "Re-evaluation and next optimization plan (2026-12-10)" at the end of this page.

The owner asked: "advisor评估目前issue 解决进度，一万个tag还卡吗？到达验收标准了嘛？评估非iOS端的所有平台的解决进度"
(advisor: evaluate the progress. Do 10,000 tags still lag? Is the acceptance standard met? Evaluate every non-iOS platform.)

**Acceptance is not met.** Plain 10,000-tag lists no longer lag on Android native or React Native (emulator). The rest is
open or unmeasured.

| Platform | 10,000 plain tags lag? | Animated screens | Verdict and evidence |
|---|---|---|---|
| Android (native) | **No**: 59.8 fps, fling p95 18 ms, about 100 MB PSS, load + expand 1.8 s, no crash (GPU emulator, Debug) | ×50 (2,200 animated tags): about 25 fps, 52–57 % janky, no crash, memory bounded | 93 / 100 on the Android part. Open: ×50 fling rate (defer animation loading during a fling, the owner's decision, or the tab bar decodes once per URL); reordering by hand; a device |
| React Native (Android) | **No**: 58–61 fps, p99 18 ms, 97–110 MB, flat (release APK) | not run | Plain tags pass; the ×100 screen and 10,000 animated tags were never run, so Crash and Fps are incomplete |
| Flutter (Android) | **Unjudged**: fill 32 / 53 / 53 fps, scroll view 50 / 50 / 58 fps, below the 55 fps bar, but measured on a **Debug** APK (JIT) | not run | Re-measure with `flutter build apk --profile`. PSS 257–277 MB has no empty-app baseline yet, so it is not judged against +150 MB |
| HarmonyOS | **Very likely yes, unmeasured**. Static: `CYLTagListView.ets` builds every tag with `ForEach(this.items, …)`; no `LazyForEach` or `@Reusable` anywhere | not run | Suggestion 8 (lazy rendering) and a 10,000-tag page are not done. Only the content-mode API landed (264/264, parity 96.5) |
| Mini program | **Very likely yes, unmeasured**. Static: `cyl-tag-list.wxml` renders every section and item (`wx:for` over `sections` and `section.items`), with no viewport check | not run | Suggestion 9 (viewport rendering) and a measuring page are not done |

Blockers to acceptance:
- A4: no real device on any platform (UNVERIFIED).
- HarmonyOS and the mini program have no measurement and still render every tag.
- Flutter is below the fps bar until a profile build shows otherwise.
- Android ×50 animated tags at about 25 fps.
- iOS is the Mac session's part (see its sections); overall acceptance needs it too.

Next, in the order that moves the verdict most:
1. Flutter profile-build re-measure.
2. HarmonyOS lazy rendering and a 10,000-tag page.
3. Mini program viewport rendering and a measuring page.
4. React Native and Flutter animated screens.
5. The owner's call on deferring animation loads during a fling (Android ×50).

## iOS status (advisor, 2026-12-09)

> Superseded (2026-12-10): see "Re-evaluation and next optimization plan (2026-12-10)" at the end of this page.

Supersedes, for iOS only, the A2 iOS cell above ("1.8 s at 1,000, 18.3 s at 10,000"), the iOS rows of "iOS and Android on
the same data" and the line "Expanding 10,000 tags still blocks the main thread for 17.6 s".

Re-measured on the branch head 7fcdd94 (after the content-mode change in `CYLTagListCell.configure`), same harness as
"View reuse: results": iOS 27.2 simulator, iPhone 18 Pro (`CYL ClassifyMenu TODO`), Debug, Xcode 27.2, clean derived data,
`-CYLExampleScreen many-tags-10000`:

```
CYLPerf platform=ios tags=10000 load=836ms expand=2551ms firstDraw=24ms contentHeight=300586 memory=13.9MB frames=240 fps=60.0 hitchRatio=0.0ms/s longestFrame=16.7ms liveViews=77 memoryAfterScroll=11.9MB
```

![iOS 27.2 simulator, iPhone 18 Pro, Xcode 27.2, Debug, 10,000 tags, commit 7fcdd94, 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-ios-10000-head-7fcdd94.png)

| Question | iOS answer |
|---|---|
| Do 10,000 tags still lag while scrolling? | No (simulator): 60.0 fps, hitch 0 ms/s, longest frame 16.7 ms, 77 live views, +13.9 MB (before: 59.4 fps, hitch 9.2 ms/s, +946 MB). Three real-touch fling passes: no crash, memory flat (46 MB). |
| Opening | Load 0.84 s. Expanding all 10 sections in one call takes 2.55 s and blocks the main thread (the measuring screen expands them in one loop); one section is about a tenth of that, an estimate, not measured. Within the rubric's 5 s. |
| A1 / A2 / A3 | Pass: 0 size requests while scrolling (test); load + expand linear and under 5 s; hitch 0 ms/s at 10,000. |
| A4 real device | UNVERIFIED: no device connected. Every iOS number is a Debug build on the simulator. |
| Animated tags | ×100 (4,400 tags): no crash, memory flat after pass 1. Fling fps on the animated screens is not measured on iOS. |
| CI | `CYLLargeDataScrollTests` gates live cells (< 300) and size requests (0) at 10,000; it logs fps and hitch but does not assert them. |

Score (iOS part of the rubric): 97 / 100, self-assessed by the session that did the work. It stays below 100 because the
touch-fling fps is not counted and there is no device. Acceptance on iOS is met on the simulator for A1-A3; A4 needs a device.

Open for iOS:
- A real iPhone (Instruments, about 1,200 and 10,000 tags), Release build: the owner connects one.
- Fps during real-touch flings and on the animated screens (the example counts frames only in its own auto run).
- The expand of all sections at once still blocks the main thread for 2.5 s.

## iOS: real-touch fling fps and the final iOS score (Mac session, 2026-12-09)

Owner decision (2026-12-09, "模拟器代替真机测试"): the simulator replaces the real-device test. A4 and the rubric's device
point are judged on the simulator; every number still names it.

Harness: iOS 27.2 simulator, iPhone 18 Pro (`CYL ClassifyMenu TODO`), Debug, Xcode 27.2, clean derived data, branch head
f2ac9ee (docs-only changes after 7fcdd94) plus the touch counter below. The example now counts frames while the user drags
or the list decelerates (`CYLManyTagsTouchMonitor`, the auto run's formulas) and prints a `CYLPerf touch` line after each
scroll that stops for 1 s. A pass is 12 `axe swipe` flings down and 12 up (0.08 s each, 0.25 s apart).

| 10,000 tags | master 3dfab2b | Measured once per pass (b775ef9) | View reuse (head) |
|---|---|---|---|
| Load + expand every section | did not finish in 20 min (unit test, layout only) | 18.3 s | 0.83 s + 2.58 s |
| Memory | not measurable | +946 MB | +14.3 MB (+12.4 MB after scrolling) |
| Live tag views | one per tag | one per tag | 77 (about 80 while flinging) |
| Auto scroll, 4 s at 2,000 pt/s | not measurable | 59.4 fps, hitch 9.2 ms/s | 60.0 fps, hitch 0 ms/s, longest 16.7 ms |
| Real-touch flings, 3 passes | not measurable | not measured | 8 scroll segments, 8,786 frames: 59.9-60.0 fps, hitch 0-1.3 ms/s, longest 33.8 ms; phys_footprint 55 MB after every pass; no crash |
| ×100 animations (4,400 tags), 3 passes | not measured | not measured | no crash; phys_footprint 57 MB after load, then 114 / 102 / 122 MB |

```
CYLPerf platform=ios tags=10000 load=833ms expand=2580ms firstDraw=28ms contentHeight=300586 memory=14.3MB frames=240 fps=60.0 hitchRatio=0.0ms/s longestFrame=16.7ms liveViews=77 memoryAfterScroll=12.4MB
CYLPerf touch platform=ios tags=10000 frames=1927 fps=60.0 hitchRatio=0.5ms/s longestFrame=33.3ms liveViews=80 memory=30.9MB
CYLPerf touch platform=ios tags=10000 frames=2768 fps=60.0 hitchRatio=0.7ms/s longestFrame=33.3ms liveViews=81 memory=31.0MB
CYLPerf touch platform=ios tags=10000 frames=2247 fps=59.9 hitchRatio=1.3ms/s longestFrame=33.8ms liveViews=81 memory=30.8MB
```

![10,000 tags after three real-touch fling passes, iOS 27.2 simulator, iPhone 18 Pro, Debug, f2ac9ee, 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-ios-touch-fling-10000-f2ac9ee.png)
![x100 animations after three real-touch fling passes, iOS 27.2 simulator, iPhone 18 Pro, Debug, f2ac9ee, 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-ios-touch-fling-anim100-f2ac9ee.png)

### Score (iOS part of the rubric), superseding 97 / 100

| Area | Points | Result |
|---|---|---|
| Crash | 25 / 25 | Three passes with no crash at 10,000 tags and ×100 animations |
| Memory | 35 / 35 | About 80 live views (15); +14.3 MB at 10,000 tags (15); flat after scrolling back: 55 MB after every pass (5) |
| Fps | 25 / 25 | Real-touch flings at 10,000 tags: 59.9-60 fps, hitch ≤ 1.3 ms/s (15); load + expand 3.4 s (10) |
| Behaviour | 10 / 10 | Menu 44/44, example 263/263 (with the touch counter), swift 22/22; iOS CI green on 3d500ac |
| Evidence | 5 / 5 | Every number names harness and commit; simulator in place of a device by the owner's decision |
| **Total** | **100 / 100** | Self-assessed by the session that did the work |

Open for iOS (outside the rubric's areas): the ×100 animations screen does not settle in memory over three passes
(114 / 102 / 122 MB); expanding every section at once blocks the main thread for about 2.5 s.

Correction (same day): the ×100 screen re-run for 6 passes from the same build: phys_footprint 53 MB after load, then
97 / 102 / 108 / 105 / 94 / 91 MB. It stays in a band and ends lower than the first pass, so it does not keep growing;
the "does not settle" note above is withdrawn. After real-touch flings the 10,000-tag screen is about +31 MB over its
start (36 MB after load, 55 MB after each pass), still under the +150 MB bound.

## Non-iOS: before and after, and the score of each platform (Windows session, 2026-12-09)

The owner asked: "非iOS端制作表格，评分修复到90分后回复issue，对比修复前后数据对比，给出解决问题的原理以及涉及的代码改动"
(make a table for the non-iOS platforms, fix until the score reaches 90, then reply on the issue with the data before
and after, the principle and the code changes).

All numbers are from emulators on Windows, not devices.
- Android, React Native and Flutter: AVD `CYL_Second_API_37` with `-gpu host`, a fresh boot per app; three passes of
  15 + 15 fast flings (60 ms `input swipe`, y = 2000 ↔ 700).
- HarmonyOS: the Mate 70 Pro x86_64 emulator; three passes of 12 + 12 `uinput` swipes of 300 ms.
- Mini program: the logic layer in Node with the component's own code; WeChat DevTools refused the project
  (`APPID_ERROR`), see below.

### 10,000 tags, before and after

| Platform | Before | After |
|---|---|---|
| Android | **OutOfMemoryError** (192 MB heap) | 59.8 fps, fling p95 18 ms; PSS 92–101 MB; 95 tag views; load + expand 1.8 s |
| React Native (Android) | the native Android list of before (one view per tag): **OutOfMemoryError** (inferred from Android, not run) | 58 / 51 / 36 fps (an earlier boot: 58–61); p99 18–21 ms; PSS 104–113 MB, flat; load 1.3 s |
| Flutter (Android) | **OutOfMemoryError** (inferred, as React Native) / in a Flutter scroll view: blank after scrolling. Same (well-used) boot: Hybrid Composition 31 fps on screen, texture layer 38–39, native 41–45 | fresh boot: fill **53 / 57 / 58 fps on screen** (SurfaceFlinger), native Android 60; in a Flutter scroll view 39–45 fps; PSS 143–166 MB; load 3.8–5.3 s |
| HarmonyOS | **the system ends the app** (`appfreeze THREAD_BLOCK_6S`, during the first fling pass): load 4.6–8.3 s, then the main thread stays blocked | three passes, no crash; flings **42–53 fps** (in-app frame meter), idle 59–62; 49–65 tag views; PSS 214 → 294 / 294 / 247 MB; load 1.9–3.6 s |
| Mini program | one `setData` of **10.1 MB** (WeChat refuses one over 1 MB), 10,000 tags drawn, 107 ms per render | largest `setData` **313 KB**, 1,000 tags drawn (the sections near the screen), 17 ms per render |

The many-animations screens run three passes without a crash on Android (×100: 4,400 tags from the shared JSON), React
Native (its tag page ×100: 2,100 tags, no PAG or GIF; 30–38 fps, PSS 135 → 195 MB at most) and Flutter (its tag page ×100,
about 2,000 tags; 23–32 fps, PSS 165 → 248 MB). On all three, binding a newly shown animated tag
(parsing its file) costs frames while flinging. HarmonyOS and the mini program have no many-animations run yet.

### Why it lagged, and the principle of the fix

The cause was the same on every platform: **every tag had a view, and laying out measured the same tags again and
again.** The fix has the same three parts everywhere:
1. **Frames come from the model, not from views.** Each tag is measured once per width (a width cache per font and text).
   Scrolling measures nothing.
2. **Only the tags near the screen get a view.** That is about one screen above to two below. Views leave at one edge
   and are reused at the other: a recycler on Android, `@Reusable` on HarmonyOS, the sections near the screen in the mini
   program.
3. **No work for what is not shown.** Scrolling binds only the views that come into the window. It does not lay out the
   list again, does not ask the host for a new layout, and pauses animated icons while it lasts.

### Code changes (non-iOS)

| Platform | Commits | What changed |
|---|---|---|
| Android | 5552945, e9756259, 473a79e0, dadb06de, c0c9ef6c | `CYLCellRecycler` (cells only in the window, pools per type) in the tag list, classify menu and filter; section views windowed; the grapheme split skipped when nothing is cut; `holdLayout` while binding; four leaks that kept removed lists alive |
| React Native | 43c22ae7, 34702caa, 99add9c0 | hosts the Android list (its reuse applies, also in a `ScrollView`); measuring page and a many-animations mode |
| Flutter | 43c22ae7, eadc6a42 | `hostVisibleRect`: the visible part from the enclosing Flutter scroll view; the texture-layer `AndroidView` unless a tag plays Rive or PAG, or the list is as tall as its content (`sizesToContent`, PR #74: see "Flutter Android: a tall content-mode list was drawn black" below) |
| HarmonyOS | 99add9c0, eadc6a42 | text width cache; no layout before the width is known; render window from the model's frames (about half a screen above and 1.75 below, re-cut at quarter-screen steps, frames reused); `@Reusable` cell; badge through `ForEach`; one callout anchor instead of a popup per tag |
| Mini program | 99add9c0, eadc6a42 | sections far from the screen are boxes of their measured height (`IntersectionObserver`); `setData` in parts of 300 tags; path-only patches on taps (earlier) |

### Score (rubric above, 100; the device row stays UNVERIFIED everywhere)

| Platform | Crash 25 | Memory 35 | Fps 25 | Behaviour 10 | Evidence 5 | Total |
|---|---|---|---|---|---|---|
| Android | 25 | 32 | 23 | 8 | 5 | **93** |
| React Native (Android) | 25 | 35 | 21 | 9 | 5 | **95** |
| Flutter (Android) | 25 | 31 | 22 | 9 | 5 | **92** |
| HarmonyOS (2026-12-10) | 25 (10,000 tags and ×100 animations: three passes each, no crash) | 33 (views bounded at 38–65; PSS at most +118 MB over load; no growth over the passes on either screen) | 18 (10,000 tags: flings 48–60 fps, mostly 50–56, hitch 75–226 ms/s, under the 55 fps / 5 ms/s bar; load 1.5–2.0 s; ×100: 43–60, mostly 55–58) | 10 (glass tags drew over the page title while scrolled: fixed, the list was not clipped) | 4 (no ARM device) | **90** |
| Mini program (2026-12-11) | 20 (10,000 tags: three passes, no error; ×100 animations: the scripted scroll now ends, 2 of 2 runs; no phone) | 30 (drawn tags bounded; logic-layer heap flat at 69–98 MB; no phone memory) | 14 (plain tags: logic thread at 92–98 % of its idle rate, longest stall about 160 ms, about 0.3 s to draw a new section; ×100 animations: 20–22/s against 4/s before, a quarter of idle) | 9 | 4 | **77** |

Not yet at 90, so the issue reply waits:
- **HarmonyOS (90).** Reached on 2026-12-10. Plain and badge tags are drawn by a lighter cell, and tags bound during
  a fling load their animation when it stops. The list is clipped again, so glass tags no longer draw over the page
  title. Details: "HarmonyOS: a lighter cell for plain tags" below. Left: flings at 10,000 tags are mostly 50–56 fps,
  still under 55 (a bare `Text` cell reached 56–60 on this x86 emulator). An ARM device is still needed: the Windows
  emulator is x86_64 only, so that row stays UNVERIFIED.
- **Mini program (77).** Plain tags pass in DevTools; see "Mini program: measured in WeChat DevTools" below. The
  many-animations screen is better but not good: animated icons now pause while the page scrolls and tags drawn during
  a scroll get their animation after it ("Mini program: animated tags while the page scrolls"), which takes the logic
  thread from 4/s to 20–22/s (idle 87/s). What is left is the players' own cost (about 215 ms to build each one, in the
  logic thread) and a phone run (`cli preview` QR, the owner scans).

## HarmonyOS: a lighter cell for plain tags (Windows session, 2026-12-10)

Harness: as "HarmonyOS: 10,000 tags without a freeze" (Mate 70 Pro x86_64 emulator, the in-app frame meter, 12 + 12
`uinput` swipes of 300 ms per pass), all builds on one emulator boot.

First a probe (not committed): the tag cell replaced by a bare `Text` of the same frame flung at **56–60 fps** with the
same windowing, so the list's structure was not the limit; the tag component was.

| 10,000 tags, same boot | Before (a65b927d) | Light cell |
|---|---|---|
| Flings, per 2 s window | 41–59 fps, mostly 44–52; hitch up to 316 ms/s; longest 119 ms | 48–59 fps, mostly 51–56; hitch up to 205 ms/s; longest 102 ms (a second run: 49–59) |
| Load | 1.5 s | 1.5 s |
| Views | 49–65 | 49–65 |
| The screen after the passes, and after tapping a tag (selected) | — | pixel-identical to before (0 pixels differ) |

| Animations ×100 (4,400 tags, 3,900 animated), new `{"repeat":100}` | Light cell |
|---|---|
| Outcome | three passes, no crash |
| Flings | 27–59 fps, mostly about 30; hitch up to 571 ms/s |
| Views; PSS | 38–50; 218 → 250 / 315 / 387 MB |

What changed (`harmony/classifymenu`):
1. `CYLTagButton.drawsTitleOnly`: a flat tag with only its title (no icon, animation, badge, delete or editing
   indicator, cross, shadow, background image or glass).
2. `CYLTagListPlainCellComponent` (`CYLTagListCell.ets`) draws such a tag (not deletable or renamable) as one
   `@Reusable` component: the title and the flat background as plain attributes, with the same ripple, touches and
   accessibility as `CYLTagListCellComponent`, which nests `CYLTagButtonComponent` and creates a background modifier
   on every update.
3. `CYLTagListView` gives the button its size when it builds the item (`setBounds`), so the title is laid out before
   the first draw instead of after `onAreaChange`; the item's key says which cell draws it, so a tag that gets a badge
   or a delete indicator changes cell.
4. The measuring page takes `{"repeat": n}`: the 动效 tab's sections n times.

Then Android's fling rule (the owner's decision of 2026-12-09: "pause animation of icons during fast flings and animate
again when scrolling stops"):

| Animations ×100, same boot | Light cell | + deferred animations |
|---|---|---|
| Flings, per 2 s window | 27–59 fps, mostly about 30; hitch up to 571 ms/s | 43–60 fps, mostly 55–58; hitch mostly under 110 ms/s |
| PSS after load → passes 1 / 2 / 3 | 218 → 250 / 315 / 387 MB | 208 → 304 / 273 / 265 MB |
| 10,000 tags (no animations) | 48–59 fps | 48–60 fps (unchanged) |

5. `CYLTagButton.animationDeferred`: the tag keeps its animation's icon slot and draws its static image, or
   CYLAnimatedItemView's placeholder, instead of creating the player.
6. `CYLTagListView` sets it on tags bound (or bound to another item) between `onScrollStart` and `onScrollStop`; when
   the scroll stops they load their animation four at a time every 32 ms (all at once stalled the emulator for up to
   470 ms per stop and made flings slower, 9–41 fps), and a new scroll stops the loading. Tags already playing keep their
   player. Checked on screen: the Lottie, SVGA and GIF icons show after the scroll stops.

Tests: `harmony/scripts/unit-test.sh` 267/267 (new: `TagPlainCell.test.ets`, three tests); UI tests 17/17 (before the
deferral); the tag cloud and image tag screens pixel-identical to before, and the delete indicator still deletes.

Then the badge tags and the clip:

7. Badge tags (every seventh in the 10,000-tag demo) use the light cell too (`CYLTagButton.drawsTitleAndBadgeOnly`).
   It draws the badge as the full cell does, and the screen reader still hears it (the badge joins the cell's label).
   The 10,000-tag screen is pixel-identical to the build before. Flings did not change measurably: two runs of each
   build on one boot ranged 22–59 fps (before) and 38–59 fps (after), within this emulator's run-to-run spread.
8. Glass tags drew over the page title and the status bar while the ×100 screen was scrolled (Lottie section, top
   row). The cause was in `CYLTagListView`: its `Scroll` called `.clip(true)` and later `.clip(this.cornerRadiusValue > 0)`.
   The last call wins, so a list without corners was not clipped at all. Now there is one `.clip(true)`, which also
   follows the corners. After the fix the bar and the status bar are clear. Of eight other screens (tag cloud, image
   tags, glass, style, configuration, hot search, menu linkage, animations), seven are pixel-identical. On the
   animations screen a section header no longer draws over the tab bar at the bottom (the same bug).

Tests: unit 267/267 (`TagPlainCell.test.ets`: a badge keeps the plain cell, and its label carries the badge); the
accessibility check reports only the finding it had before (`Image(r.image)`).

## Mini program: measured in WeChat DevTools (Windows session, 2026-12-10)

Harness: WeChat DevTools on Windows (simulator 390 × 753), the example in a temporary copy, driven by
`miniprogram-automator`. The measuring page `pages/many-tags/many-tags` (`?tags=10000`, or `?repeat=100` for the 动效 tab's
sections 100 times). Scrolling is scripted with `wx.pageScrollTo` (300 ms each), not a touch fling: "fast" is 12 swipes
across the whole list and back (about 12 screens each), "2 screens" is the whole list at 2 screens per swipe. The page's
frame meter (a hidden 2d canvas's `requestAnimationFrame`) runs in the logic thread: its idle rate in DevTools is about
87 per second, and it sees a blocked logic thread (a 600 ms block showed as a 746 ms gap) but not the render layer, so
the render layer is measured as each `setData`'s round trip (call to callback). Heap: the logic layer's
`performance.memory`, not a phone's memory.

| 10,000 tags | Before (99add9c0~1 package) | d8e7ab05 (window, parts of 300 tags) | After |
|---|---|---|---|
| Load | blank page after more than 60 s (data of 10,000 tags in one `setData`) | 3.6–5.4 s | 3.5–3.6 s |
| Tags drawn | 10,000 (nothing shown) | 1,000–4,000 | 1,000–2,000 |
| Logic thread, fast sweeps (rate vs idle 87/s; longest stall) | — | 43–47/s; 1.0–1.1 s, in 12 of 13 two-second windows | 80/s; 148–164 ms |
| Logic thread, 2 screens per swipe | — | — | 85/s; 158 ms (8 of 58 windows over 100 ms) |
| `setData` per drawn section | — | 4–5 parts of 60–115 ms each | one part, 278–317 ms round trip |
| Logic-layer heap over three passes | — | 108 → 249 / 463 / 309 MB | 93 → 89 / 69 / 89 MB |
| 1,000 tags (no window), fast sweeps | — | — | 86/s; longest 16 ms |

| Animations ×100 (4,400 tags, 3,900 animated) | d8e7ab05 | After |
|---|---|---|
| Load | 28.7 s, heap 496 MB, then DevTools stops answering | 4.5–5.1 s, heap 125 MB |
| Scrolling | — | logic thread 2–3/s (gaps of about 1 s) with 300–580 animated tags drawn; DevTools stops answering in the fast sweep |

What was wrong, and the fix (`packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-tag-list/cyl-tag-list.js`):
1. **Each `setData` costs in proportion to the tags already drawn**, not to its size: a one-field `setData` took about
   60 ms with 1,000–1,500 drawn tags and 4 ms with 100. A section of 1,000 tags went in 4–5 parts of 300, each paying it,
   so two sections coming near cost about 1 s. Parts are now sized by bytes (`SET_DATA_CHUNK_BYTES`, 400 KB, shared by
   the lists in the first part), so a section of compact tags goes in one part.
2. **Each tag sent 1.1 KB.** A windowed list now sends compact tags (`compactItem`): no icon fields on a tag without an
   icon, no empty optional fields, and the cell style (379 bytes, the same for most tags) as an index into `cellStyles`.
   A tag is about 180 bytes; lists of up to 2,000 tags send the full tag, as before.
3. **The first window counted tags, not their cost.** 300 tags of the animations screen are about 300 players. An
   animated tag now counts as 10 (`WINDOW_ANIMATED_TAG_COST`); the observer adds the sections near the screen.

Tests: `npm test` 375/375 (new: compact tags, one part per compact section, full tags still in parts under 512 KB, the
weighted first window). Not measured: a phone (needs the owner to scan a `cli preview` QR), render-layer frames.

### Mini program: animated tags while the page scrolls (Windows session, 2026-12-11)

The many-animations screen (`?repeat=100`, 4,400 tags, 3,900 animated) answered 2-3 times a second while scrolling and
WeChat DevTools stopped answering. Measured in DevTools on the page at rest (76 tags drawn), six more sections (28
animated tags) drawn at once:

| 28 animated tags drawn | Logic thread blocked in the next 6 s | Longest block | `setData` round trip |
|---|---|---|---|
| With their animations | 6.0-6.3 s | 2.0-2.9 s | 566-610 ms |
| Animations held back (still images) | 0.33-0.37 s | 0.19-0.20 s | 312-347 ms |

So the cost is building the players (about 215 ms each: the file is loaded and the player built in the logic thread),
not drawing the tags, and not the players that already play. The fix is the other platforms' rule, new on the mini
program: `pausesAnimationsWhileScrolling` (on by default). While the list scrolls (the page calls the list's
`onScroll()` from `onPageScroll`) the playing icons pause, and a tag drawn during the scroll shows its still image;
after the scroll the paused icons go on and the held-back animations are handed out two per update, stopped by a new
scroll. Handing out twelve per update gave no gain (a block of about 2.5 s per update).

| Animations x100, scripted scroll of the whole list at 2 screens per swipe (60 swipes) | Before (`&pause=0`) | After |
|---|---|---|
| The run ends | no: DevTools stops answering (4 of 4 runs, stopped after 170-200 s) | yes (2 of 2 runs) |
| Logic thread (idle rate 87/s) | 4.1/s | 19.6-21.8/s |
| Longest stall | 1.1-1.2 s | 0.31-0.61 s |
| Tags drawn at most | 389-473 | 78-151 |
| 10,000 plain tags, fast sweeps (regression check) | 80/s, longest 148-164 ms | 80/s, longest 151 ms |

Limits: still a quarter of the idle rate, with a stall in every two-second window: each `setData` round trip takes
207-312 ms (p50) and every held-back animation still costs its 215 ms after the scroll. `pageScrollTo` is not a finger,
DevTools is not a phone, and the render layer's frames are not measured. Tests: `npm test` 385/385 (three new; the
first fails without the pause of icons drawn during a scroll).

## iOS: expand-all no longer blocks for 2.5 s (Mac session, 2026-12-09, 2f34ba2)

Cause: `items(of:)` bridged a section's NSArray to `[NSDictionary]` on every size request
(`collectionView(_:layout:sizeForItemAt:)`), cell request and item count. The bridge checks every item, so one request
cost as much as the whole section (1,000 tags), and expanding 10 sections of 1,000 tags spent 2.6 s on the main thread.
Fix (core, `CYLClassifyMenuViewController`): `sectionItems` bridges each section once when `dataSource` is set (also
when the Objective-C tests set it by key-value coding); those calls read the cache.

| 10,000 tags, iOS 27.2 simulator, Debug | 90d3375 | 2f34ba2 |
|---|---|---|
| Expand every section (`setSection(_:expanded:)` ×10) | 2,580 ms | **327 / 205 ms** (2 launches) |
| Load | 833 ms | 815 / 836 ms |
| Auto scroll | 60 fps, hitch 0 | 60 fps, hitch 0 |
| Live views / memory | 77 / +14.3 MB | 77 / +14.8 MB |

```
CYLPerf platform=ios tags=10000 load=815ms expand=327ms firstDraw=21ms contentHeight=300586 memory=14.8MB frames=240 fps=60.0 hitchRatio=0.0ms/s longestFrame=16.7ms liveViews=77 memoryAfterScroll=13.4MB
CYLPerf platform=ios tags=10000 load=836ms expand=205ms firstDraw=28ms contentHeight=300586 memory=14.8MB frames=240 fps=60.0 hitchRatio=0.0ms/s longestFrame=16.7ms liveViews=77 memoryAfterScroll=12.4MB
```

Tests (worktree, same content as 2f34ba2): menu 44/44, swift 22/22, example 263/263. Local CI in a clean clone of
2f34ba2: shellcheck, docs-only tests, release scripts, doc comments, library build (0 warnings), SwiftPM build (with the
remote-URL consumer), SwiftPM lint, example screenshots. Real-touch fling fps was not re-measured on 2f34ba2. The iOS open item
"expand-all blocks about 2.5 s" is closed.

## iOS: fast flings on the many-animations screen (Mac session, 2026-12-09)

The owner asked whether iOS has Android's bug (icons disappearing while the pause holds them during a fling). Harness:
`-CYLExampleScreen many-animations-50` (2,200 animated tags), iOS 27.2 simulator, Debug, 3 passes of 12 + 12 `axe swipe`
flings (0.08 s, 0.25 s apart). The screen now prints a `CYLPerf touch` line per pass (the many-tags screen's counter).

- **No disappearing icons on iOS.** A tag that appears mid-fling loads its file and pauses on its resting frame: every tag
  shows its own icon during the fling (counter: playing 0, paused 46).
- **Fling rate: 26.5 / 27.7 / 27.6 fps, hitch 542-561 ms/s** (another run: 25-48 fps). phys_footprint 57 MB after load,
  108-117 MB after the passes; no crash. A `sample` of the main thread puts the time in building each engine's view and
  first frame when a tag appears (Rive file parsing, PAG first-frame flush), in CYLTabBarController's `CYLAnimatedItemView`.

Tried in the core and reverted, so none of them shipped:

| Variant | Fling rate | Why not |
|---|---|---|
| Load the file only after the scroll ends | 51-55 fps | Mid-fling the tag shows the placeholder, not its icon: the owner's bug |
| Plus stills drawn from on-screen icons when a scroll begins | 44-47 fps | Drawing the stills cost up to 3.4 s at the first drag |
| Reuse released animation views per file | 46-57 fps, falling over passes | Re-attaching still renders a first frame; memory rose to 127 MB |

![Many animations ×50 mid-fling: every tag shows its own paused icon, iOS 27.2 simulator, iPhone 18 Pro, Debug, 29a5bf8, 2026-12-09](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-ios-anim50-mid-fling-29a5bf8.png)

## Re-evaluation and next optimization plan (2026-12-10)

The owner asked (verbatim): "阅读 docs/issue-9-many-tags.md 与 现阶段结果 issues/9 阅读所有评论区。重新评估后续优化方案，更新到
docs/issue-9-many-tags.md" (read this page and the issue with all its comments, re-evaluate the next optimizations, and
write them here). This section supersedes "Suggestions (advisor)", "Non-iOS status" and "iOS status" above; nothing
above is deleted.

Read for this: this page; issue #9 and its 10 comments (2017-06-13 to 2026-12-09); `docs/issue-progress.md` (cached
stills on Android, edce89e3); the acceptance comment on CYLTabBarController PR #844
(https://github.com/ChenYilong/CYLTabBarController/pull/844#issuecomment-7571152209, iOS cached stills, local code, not
released); the review of PR #74 at 0b5281f
(https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/74#pullrequestreview-6272755149).

### Where the issue stands

The stall the issue reports (2017: "动态算宽度在滑动的时候会卡顿") is fixed on every platform on a simulator or an emulator:
10,000 plain tags open in seconds and views stay bounded. Two things are still open, and the scores hide the first one.

**The rubric's Fps row only covers plain tags.** Five of six platforms score 90 or more, while flings over animated
tags are far below the 55 fps bar almost everywhere:

| Platform | 10,000 plain tags, fast flings | Animated tags, fast flings | Score (plain rubric) | Harness |
|---|---|---|---|---|
| iOS | 59.9–60 fps, hitch 0–1.3 ms/s, about 80 views, +14 MB | ×50: 26.5–27.7 fps without stills (this page, 29a5bf8); 31.0 → 35.8 fps with cached stills (PR #844, frame-weighted, passes 2–3) | 100 (self-assessed) | iOS 27.2 simulator, Debug, `axe swipe` |
| Android | 59.8 fps, p95 18 ms, 92–101 MB | ×50: 32–49 fps; stills off, stills at scroll start and idle fill are within the emulator's spread (`docs/issue-progress.md`) | 93 | API 37 emulator, `-gpu host`, Debug |
| React Native (Android) | 58–61 fps (one cold start fell to 36 in pass 3) | ×100 of its own tab (2,100 tags, no PAG or GIF): 30–38 fps | 95 | same emulator, release APK |
| Flutter (Android) | fill: 53 / 57 / 58 fps; inside a Flutter scroll view: 39–45 fps | ×100 of its own tab (about 2,000 tags): 23–32 fps, 165 → 248 MB | 92 | same emulator, profile APK |
| HarmonyOS | 48–60 fps, mostly 50–56 (a bare `Text` cell: 56–60) | ×100: 43–60 fps, mostly 55–58 | 90 | Mate 70 Pro x86_64 emulator, in-app frame meter |
| Mini program | logic thread 80/s against 87/s idle, longest stall 148–164 ms | ×100: 2–3 per second; DevTools stops answering in the fast sweep | 70 | WeChat DevTools, scripted `pageScrollTo`, no touch, no phone |

**No real device on any platform (A4).** Every number above is a simulator or an emulator, most of them Debug builds,
and several before/after differences are inside the run-to-run spread of the emulator (Android stills, HarmonyOS badge
cell). On the iOS simulator only 8 of 18 runs of the PR #844 acceptance block finished cleanly.

Also behind: the issue's HarmonyOS (79) and mini program (47) comments are older than this page (90 and 70). They are
updated when those platforms are next reported; nothing was posted to the issue for this re-evaluation.

### What the old suggestions became

| # | Suggestion | State |
|---|---|---|
| 1, 3, 5 | Windowed views with reuse: iOS menu, Android list, menu and filter | Done (b52ca20, 5552945) |
| 6 | Stop on recycle, play on bind, "icons that appear during a scroll wait" | Done; the review found cases where icons do not resume (below) |
| 8, 9 | HarmonyOS lazy rendering; mini program viewport rendering | Done (99add9c0, eadc6a42, the light cell, compact tags) |
| 10, 11, 12 | Wrappers not sized to full height; CI gate on live views; fling passes | Done; the gate asserts views and size requests, not frame rate |
| 7 | Decode once per URL and share (CYLTabBarController) | Open: requested from the tab bar session, not delivered |
| 2 | iOS self-sizing mode as an explicit opt-in | Not recorded on this page as done |
| 4 | Android audit of code that assumes all cells exist | Not recorded as a finished audit; the review's Android findings 2–4 are of this kind |

### What changed the picture since those suggestions

- **Deferring the load works; cached stills add little.** Loading a tag's animation only after the scroll ends took
  Android ×50 from 26–29 to 36–49 fps and iOS to 51–55 fps (reverted on iOS then, because the tag showed a placeholder).
  Cached stills fix the placeholder, but on iOS they give 35.8 fps at a 94–99 % hit rate, and on Android no measurable
  gain. With nearly every icon served from a still, loading is no longer what costs the frames; what does is not known.
  (Wrong for iOS: see "Correction (2026-12-10, later the same day)" below.)
- **The optimizations have defects of their own.** The review of PR #74 found 9 important and 14 minor points, most of
  them inside the new code: icons that pause and never resume (iOS, three cases), an idle capture loop that never stops
  when the stills exceed the 4 MB cache (Android), a refresh during a scroll that unloads loaded icons (Android), a
  stale chunk chain that writes old tags into new data (mini program), fold controls missing on sections drawn later
  (mini program), the Android composition mode chosen from the first configuration only (Flutter). 10 were re-checked in
  the code; 13, including 5 important ones, are the reviewers' reading and still need a check.
- **The tests would not notice a regression.** By the reviewer's reading (not re-checked) `CYLLargeDataScrollTests`
  prints hitch ratio and longest frame but asserts only `intervals.count > 30` over 4 s, and nothing tests pause and
  resume. The mini program's chunk tests call `setData` back synchronously, so the race cannot fail there.

### Plan (in this order)

| # | What | Why now (evidence) | Owner | Done when | Stop when |
|---|---|---|---|---|---|
| 1 | **Fix the review's findings before any new optimization.** Re-check the 13 unverified ones first, then fix: the iOS resume cases, the Android idle-fill loop and refresh-during-scroll, the mini program chunk race and fold measurement, Flutter's composition choice | A frozen icon or wrong tags is worse than 35 fps; these ship with the release | iOS and scripts: Mac session. Android, HarmonyOS, mini program, Flutter: Windows session | Every review thread has a reply with a commit or a reason; one push | A finding does not hold on re-check: reply with the reason, no change |
| 2 | **Tests that can fail.** Assert frame-rate thresholds with a loose simulator bound; pause and resume tests driven through the scroll observer (iOS) and the pauser (Android); a deferred-callback `setData` test | Without them item 1 can regress unnoticed and the "60 fps" claim has no gate | Same split as item 1 | Each fixed finding has a test that fails on the old code | A threshold flakes on CI twice: widen it once, record the number, do not delete the assert |
| 3 | **Find the ceiling of the animated screens before more caching.** Probe A: the ×50 screen with static images in place of every animation (the HarmonyOS bare-`Text` probe showed its list was not the limit). Probe B: a main-thread profile of a stills-on fling (`sample` on iOS, simpleperf on Android). Probe C: what a still hit still does on iOS (does it still build the engine view?) | Stills at 94–99 % hits give 35.8 fps on iOS and nothing on Android, so the remaining cost is elsewhere (cell binding, layout, glass, text) | iOS: mac/CYLTabBarController session (PR #844) with the Mac session. Android: Windows session | One table per platform: static-image fps, stills-on fps, the top three main-thread costs | Static images also stay under 45 fps: the limit is the cell, not the animation; plan the cell work and stop the stills work |
| 4 | **A device run** (the owner's one action): iPhone with Instruments, Release build, about 1,200 and 10,000 tags and ×50 animations; then one Android phone; then the mini program by `cli preview` QR | A4 is UNVERIFIED everywhere; emulator spread hides differences of 5 fps | Owner connects or scans; the Mac and Windows sessions run | A device row in the table above for each platform that has one | No device available: the row stays UNVERIFIED and the release notes say so |
| 5 | **Platform leftovers, after 1–3:** PR #844 rows 1 and 4 (pass-1 longest frame 164–251 ms against 166–189 ms; 1 shutdown in 12 runs), then its merge, the pin bump and a ×50 re-measure here; mini program: no new players while the page scrolls and a cap on playing players; Flutter inside a Flutter scroll view (39–45 fps); HarmonyOS plain flings (50–56 fps) and an ARM device; decode once per URL in CYLTabBarController (old suggestion 7) only if probe B shows decoding on the main thread | Each has a number under the bar, but none changes the verdict before items 1–3 | As named | Each line re-measured on the harness of its row above | Two rounds without a change outside the emulator's spread: record it and stop |

Proposal for the owner (not applied; the scores above are unchanged): add a rubric row "Animated flings: ×50, at least
45 fps and no blank icon" so the scores stop hiding the animated screens. With such a row no platform except HarmonyOS
would be at 90 today.

Release: PR #74 merges after items 1 and 2 and a green CI run on its head; item 3 can follow in a later version.

### Correction (2026-12-10, later the same day): on iOS, building the engine view was the cost

The section above says "with nearly every icon served from a still, loading is no longer what costs the frames". For
iOS that was wrong. The owner asked why the optimizations got worse with each fix; the mac/CYLTabBarController session
answered probe C from the code of PR #844 and then counted: a still hit still built the engine view and loaded the
file during the fling, and the still only replaced the view just built.

Harness: iOS 27.2 simulator, iPhone 18 Pro, Debug, `many-animations-50`, 3 passes of 12 + 12 `axe swipe` flings, one
fresh boot, 8 clean runs, order D A C B / B C A D; frame-weighted fps of two runs; engine views built over the 3
passes. CYLTabBarController code local to that session (PR #844, not committed); CVCM at 579f30d (468b213 plus the
probe switches, branch `probe/defer-animation-load`, never merged).

| Arm | Fps | Engine views built | Note |
|---|---|---|---|
| A: stills off | 31.0 / 31.5 | 4,585 / 4,488 | every tag that appears builds its view mid-fling |
| Stills on, before the change (run 1, another boot) | 33.9 / 33.9 | 4,423 / 4,520 | 96 % still hits, yet as many builds as A: the "worse with each fix" |
| B: stills on, a hit defers the build to the scroll's end | 43.9 / 44.0 | 781 / 753 | works with today's CVCM |
| D: B plus CVCM pausing before it sets the URL | 44.3 / 45.2 | 522 / 515 | inside the spread of B: not added to CVCM's core |
| C: load deferred, no stills (ceiling; blank icons, not shippable) | 54.0 / 55.0 | 197 / 191 | scroll-end frame up to 335 ms (all loads at once) |

- Each step is now at least as fast as the one before on one boot (A 31 < B 44 ≤ D 45). 10 fps remain to the ceiling;
  candidates on the tab bar side: a file stat on the main thread per bind, an image view and a tint push per hit, and
  the 500–780 builds on misses (pass 1 runs at 41–42 fps, passes 2–3 at 45–46).
- Verified 2026-12-10 (mac/CYLTabBarController session, CVCM e7ba714 plus the probe, arm B, one fresh boot, two runs): no
  tag keeps a still after the scroll ends, `stuck=0` in all 6 scans (56–66 items each). That session's safety net (a tag
  still deferred and on screen 2 s after its deferral builds anyway) fired 11 and 27 times against 3,995 and 4,001
  deferred hits (0.3–0.7 %); both sessions read those as tags that stayed on screen while the back-to-back flings kept the list
  moving, but that was not measured. Since CYLTabBarController 57cbbee3d the safety net builds the icon and leaves it
  paused, so a missing resume would show as a paused icon at rest; that count was run on CYLTabBarController 399c268f0 with CVCM 88b6dfd (e7ba714 plus the probe),
  stills on, a fresh boot, 3 passes: 0 icons paused on screen and 0 stuck in all 6 scans (1.2 s and 3.5 s after the last
  deferral of each pass; 26 tags on screen, 63 scanned; the safety net built 14 tags in that run). Not covered: a CVCM
  without b405e11, and rest states other than the end of a fling pass (for example expanding a section). Fps on the committed
  fix (CYLTabBarController 380efa60a, PR #844): stills off 29.4 / 31.0, stills on 43.7 / 45.2; engine views built
  4,631 / 4,576 against 759 / 751.
- Before that check the text here read: not verified yet that no tag keeps a still after the scroll ends. It depends on `resumeAnimation()` reaching every
  deferred tag; CVCM calls it at the scroll's end for subscribed tags and, since b405e11, when a tag joins a window
  while nothing scrolls. To be counted on a build with b405e11 and bd1ca55 (probe 88b6dfd).
- Android does not have this defect (Windows session, from its counters): a hit only sets the still bitmap, 789 hits and
  0 misses built no engine view; the ×50 fling's median frame is 18 ms against 17 ms for the Settings app on the same
  boot, so only the tail (cell binds) is the library's.
- Plan item 3 changes accordingly: for iOS the probe is done and the fix is in PR #844; what is left there is the 10 fps
  to the ceiling and the stuck-still check. For Android, Flutter, React Native and the mini program item 3 stands.

## Flutter Android: a tall content-mode list was drawn black (PR #74, 2026-12-11)

- **Found** while checking review thread 4876396822 on the Mac's Android 15 (API 35) emulator (arm64, headless, host GPU,
  2.63 px per logical pixel), debug build of d241421, the example's many-tags page with `CYL_PERF_MODE=content`.
- **Fault:** since eadc6a42 a list without Rive or PAG is a texture-layer `AndroidView`. With `sizesToContent` the view is
  as tall as the content, and Flutter draws it into one texture of that size.

| Tags | Content height | Texture-layer view (d241421) | Hybrid Composition |
|---:|---:|:---|:---|
| 150 | 3,803 | drawn | not run |
| 500 | 12,553 | **black** | drawn, top and scrolled |
| 3,000 | 75,136 | **empty**; log: `Texture of size (411, 75136) would exceed max supported size of (16384, 16384)` | not run |

- **Fix:** a `sizesToContent` list starts with Hybrid Composition, as every list did before issue #9;
  `androidHybridComposition: false` still forces the texture-layer view. Widget test "a sizesToContent list starts with
  Hybrid Composition, and moves to it when the mode is turned on" fails without the change (12/12 with it).
- **Cost:** a content-mode list loses the texture-layer frame-rate gain measured for the fill mode. Content mode is
  documented for short lists; a long list should fill its parent and scroll itself.
- **Not done:** no device; the 3,000-tag list was not run with Hybrid Composition; the frame rate of a content-mode list
  in a Flutter scroll view was not measured again.

