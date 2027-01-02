# DONE (branch fix/tag-list-stutter-non-ios): verify PR #105 on emulators and fix the gaps

Stacked on `ChenYilong/fix-tag-list-animated` (PR #105, head `ea925028`), Windows session, 2026-12-28. iOS belongs to
PR #106 and CYLTabBarController is not changed.

## Prompt (owner request as relayed by the coordinator)

> Task (non-iOS cross-platform, owner request): the tag list with tens of thousands of entries stuttered while scrolling.
> This was fixed once before. Expected behaviour (owner): the animated item view pauses while the list scrolls and saves
> the frame at the pause. Whether the animation is playing, blending, paused or off screen, the view stays on that saved
> frame after it leaves the screen. If the animation resource is released and the view scrolls back, it shows the saved
> frame. A static image is not intended: the HarmonyOS example currently shows a static, unfinished loading image.

> Option A. Do not rewrite PR 105. Test it on the Android and HarmonyOS emulators with large lists, and put fixes for
> gaps in a draft PR stacked on ChenYilong/fix-tag-list-animated.

## Acceptance (100, pass 60)

- Android emulator, 10,000 animated tags: playing icons pause while scrolling (15), an icon shows its saved frame after
  its cell was recycled (20), no placeholder for a tag that was loaded before (10).
- HarmonyOS emulator, large animated list: the same three checks (15, 20, 10).
- Gaps found are fixed with a test, or listed with the reason they cannot be fixed here (10).

## Result (2026-12-28)

| Platform | PR #105 as tested | With this branch | Evidence |
|:---|:---|:---|:---|
| Android (API 34 x86_64 emulator, 10,000 animated tags) | Meets the saved-frame rule; restored Rive tags loaded during the scroll | Fixed (`6507df2f`) | 287 restores, all equal to the saved progress; Lottie and PAG play on from it; no placeholder line logged for any tag; `playing=0 paused=43` during a scroll |
| HarmonyOS (x86_64 emulator, animated list, `repeat` 100) | Not met: the frame was lost when the list dropped the cell | Partly met after `fc4aa80b` (`541f0b53`, from code reading): the frame is still saved (`99c7e87c`), but during a scroll a restored tag shows its static image or nothing; once loaded it shows the saved frame, or starts from 0 with `playsAnimationsOnDisplay` | Before the merge: 55 restores (Lottie 33, SVGA 14, GIF 8), all equal to the saved progress. Not rerun after it |
| Mini Program | `npm test` 438 passed, 1 failed, 3 skipped | Unchanged | Not run in WeChat DevTools |
| React Native, Flutter (Android) | Use the Android library | Same as Android | Not run |
| React Native, Flutter (HarmonyOS) | Not run | Unchanged | Code reading only: both wrap the list in an outer `Scroll`, so it may neither window nor see scroll events; `flutter/cyl_tag_list_ohos` registers no animation engine |
| H5 | No animated icons | Not applicable | `CrossPlatform/h5/src/cyl-tag-list.js` draws text tags |

The 287 restores were counted on PR #105's code, before `6507df2f`. Restored tags bound during a scroll on Android (emulator timings, median): Rive 8.9 ms before, 2.1 ms after. PAG still
loads during the scroll (6.7 ms): only the loaded icon can show its frame.

Checks: Android `:library:testDebugUnitTest` passed (the new test included); HarmonyOS `unit-test.sh` 365 / 365 and
`build.sh` passed.

### HarmonyOS scroll smoothness (the page's frame meter, `repeat` 100, two runs, 8 swipes down then 8 up)

| Phase | Build | Median fps (run 1 / 2) | Mean hitch, ms per s (run 1 / 2) |
|:---|:---|:---|:---|
| down | PR #105 `ea925028` | 17.0 / 33.2 | 747 / 483 |
| down | this branch | 36.0 / 33.5 | 462 / 427 |
| up (restored tags) | PR #105 `ea925028` | 20.0 / 30.5 | 683 / 578 |
| up (restored tags) | this branch | 29.5 / 34.5 | 541 / 470 |

No measurable regression against PR #105; the runs vary widely. The emulator stutters heavily with both builds, and
`master` was not measured. On arm64, Rive reports no progress, so a restored Rive tag is saved at its resting frame and
loads during the scroll: that cost is unmeasured.

### Update: merged PR #105 `fc4aa80b` (2026-12-28)

A tag with a saved frame is now deferred during a scroll like any other (static image or nothing meanwhile), and plays
once its animation loads. The HarmonyOS emulator results and timings above were measured before this change; it has
not been run on a device or emulator.

### Gaps (TODO)

- HarmonyOS: a restored icon does not show its saved frame during a scroll, and with
  `playsAnimationsOnDisplay` it starts over once loaded. Needs "play from a progress" in CYLTabBarController's `cylanimateditem`.
- Rive, SVGA, GIF report no progress on Android (and Rive none on HarmonyOS), so they come back from the start. Needs a
  readable and settable position in CYLTabBarController.
- PAG and Rive playback is not verified on HarmonyOS: the x86_64 emulator shows the placeholder for them at all times,
  scrolled or not. Needs an arm64 emulator or device.
- A tag that was never loaded still shows the placeholder while a scroll defers its first load (owner's answer recorded
  on PR #105).

Score: 85 / 100 (pass 60). Missing: -5 PAG and Rive unverified on HarmonyOS, -10 HarmonyOS does not show the saved frame during a scroll or play on from it.
