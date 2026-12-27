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
| HarmonyOS (x86_64 emulator, animated list, `repeat` 100) | Not met: the frame was lost when the list dropped the cell | Fixed (`99c7e87c`) | 55 restores (Lottie 33, SVGA 14, GIF 8), all equal to the saved progress, and the rebuilt player shows it; playing icons hold their frame during a scroll |
| Mini Program | `npm test` 438 passed, 1 failed, 3 skipped | Unchanged | Not run in WeChat DevTools |
| React Native, Flutter (Android) | Use the Android library | Same as Android | Not run |
| React Native, Flutter (HarmonyOS) | Not run | Unchanged | Code reading only: both wrap the list in an outer `Scroll`, so it may neither window nor see scroll events; `flutter/cyl_tag_list_ohos` registers no animation engine |
| H5 | No animated icons | Not applicable | `CrossPlatform/h5/src/cyl-tag-list.js` draws text tags |

Restored tags bound during a scroll on Android (emulator timings, median): Rive 8.9 ms before, 2.1 ms after. PAG still
loads during the scroll (6.7 ms): only the loaded icon can show its frame.

Checks: Android `:library:testDebugUnitTest` passed (the new test included); HarmonyOS `unit-test.sh` 365 / 365 and
`build.sh` passed.

### Gaps (TODO)

- HarmonyOS: the shared players only play from frame 0, so a restored icon shows its frame while the list scrolls and
  starts over afterwards. Needs "play from a progress" in CYLTabBarController's `cylanimateditem`.
- Rive, SVGA, GIF report no progress on Android (and Rive none on HarmonyOS), so they come back from the start. Needs a
  readable and settable position in CYLTabBarController.
- PAG and Rive playback is not verified on HarmonyOS: the x86_64 emulator shows the placeholder for them at all times,
  scrolled or not. Needs an arm64 emulator or device.
- A tag that was never loaded still shows the placeholder while a scroll defers its first load (owner's answer recorded
  on PR #105).

Score: 90 / 100 (pass 60). Missing: -5 PAG and Rive unverified on HarmonyOS, -5 HarmonyOS does not play on from the frame.
