# TODO (branch fix/tag-list-stutter-non-ios): verify PR #105 on emulators and fix the gaps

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
