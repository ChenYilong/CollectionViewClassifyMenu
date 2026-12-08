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
Expanding 10,000 tags still blocks the main thread for 17.6 s on iOS. Reusing views would change the public view
hierarchy on both platforms; it is outside this issue and not done here.

![iOS and Android with 1,000 to 10,000 tags](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/issue-9-many-tags-ios-android.png)
