# TODO (branch fix/tag-list-moved-frames): a moved or removed tag keeps its saved frame

Stacked on PR 105 (`ChenYilong/fix-tag-list-animated`). Open item in `docs/todo/20261228/tag-list-frame-hold.md`:
"A moved or deleted item loses its frame" (Android), which also applies to the Mini Program.

## Prompt (verbatim, the owner's latest message)

> continue fix todo

## Context

The saved frames are keyed by position: Android by `CYLIndexPath` (with the title and file), the Mini Program by the
`section-item` key. A tag whose frame was saved off screen and was then moved, inserted, removed or deleted came back
at its new position with no frame.

## Fix

- Android (`CYLTagHeldFrames.remap`, `CYLTagListView`): the saved frames and the frame keys of the bound cells follow the
  items, with the same index rules as the selection. A removed item's frame is dropped.
- Mini Program (`cyl-tag-list.js`, `_remapHeldFrames` and `keyAt`): the same for moves, cancelled moves, inserts,
  removals, delete, remove-all and the section item delete.
- The two platforms do not share code; each changes only its own tag list.

## Acceptance (100, pass 60)

Each platform: the frame follows a moved tag (20), a removed tag takes its frame and the others keep theirs (20), the new
tests fail without the fix (20), the full suites pass (20), device or emulator verification (20, not done: UNVERIFIED).

## Result

| Check | Result |
|:---|:---|
| Android `:library:testDebugUnitTest` (Gradle 9.4.1, JDK 17) | 412 tests, 0 failures, including 2 new tests |
| New Android tests without the fix | 2 of 2 fail (`aMovedTagKeepsItsFrameAtItsNewPlace`, `aRemovedTagTakesItsFrameAndTheOthersKeepTheirs`) |
| Mini Program `npm test` | 453 tests: 449 passed, 1 failed, 3 skipped. The failure is the page check that also fails on `origin/master` here |
| New Mini Program tests (`test/tag-list-held-frame-moves.test.js`) | 5 of 5 pass; 5 of 5 fail without the fix |
| Mini Program `verify-package` | Passed, from a folder with no spaces in its path |
| Device, emulator, WeChat DevTools | Not run: UNVERIFIED |

## Score

80 / 100 (pass 60). Missing: 20 for the device or emulator run. Still open, not in this change: HarmonyOS and the other
engines (see `tag-list-frame-hold.md`).

## Device check (2027-01-03, Android emulator, branch `fix/tag-list-moved-frames` at 53b35f8a)

Emulator: `Medium_Phone_API_37.0` (x86_64, Android 37), started for this check and stopped afterwards. Example app
`com.cyl.classifymenu.example` (debug build of `android/merged/example`), Menu > Animations (`Animated icons`), Lottie
sections. Screenshots stay in the ignored `android/merged/example/build/device-check` folder.

| Check | Result |
|:---|:---|
| Example app builds and installs (`:example:assembleDebug`) | Passed |
| Screen opens and shows the Lottie sections | Passed |
| A fling up then back does not crash or freeze the list | Passed (no crash; 2 of 2 runs) |
| Top Lottie icon keeps playing while idle | Passed: its pixels change between shots (idle0 vs idle1) |
| Icon pauses during a fling and shows its saved frame after returning | UNVERIFIED: the pixel match did not isolate the icon (best error 22.5 on every returned frame), and the fling stops too fast to take a frame mid-scroll |
| Moved or removed tag keeps its frame (edit mode) | Not run: covered by the unit tests only |

A first run swiped from y 500, which landed on the Speed slider and changed it to 2.25x; the run was discarded and the
app restarted before the valid run above.

HarmonyOS: not checked (the `hdc` tool is not on PATH; the HarmonyOS emulator `Mate 70 Pro` belongs to another session and was
left alone). WeChat DevTools: not checked.

Score after the device check: unchanged at 80 / 100. The 20 device points stay missing; the frame-hold check needs a way to
take one frame at the moment of the pause.

## TODO (open)

- Android: a way to take one frame at the pause (a screenshot timed to the fling, or an instrumented test that reads
  the icon's progress), to show the frame-hold directly on the emulator.
- HarmonyOS emulator (`hdc`), WeChat DevTools: device checks not run.
- Android insert (`insertTag` shifts the held frames by +1): no Robolectric test yet. In `CYLTagHeldFrameTest` a flat tag list binds
  only its first cell, so a moved tag cannot be read back there; the Mini Program test covers inserts.
- Mini Program, other engines (PAG, Rive, SVGA, GIF): blocked on the contract. The list reads a frame only through
  `cylLottieAnimation` (`miniprogram_dist/cyl-animated-item/cyl_engine_methods.js`, the vendored CYLTabBarController copy);
  no engine method returns a progress, so the list cannot save one. Needs a progress getter in that contract upstream.
- Android SVGA and Rive progress, HarmonyOS play-from-saved-frame: blocked on CYLTabBarController (see
  `tag-list-frame-hold.md`).

## Score update (head ea8a48bd, advisor review 79/100)

The advisor scored PR 130 at 79/100 at 4c5f51e2 (draft, stays draft). Steps done since:

- The debug-only broadcast trigger is removed (`ea8a48bd`); the library code is unchanged, so the device results above still hold.
- Android full library unit tests on `ea8a48bd`: 415 tests, 0 failures, 0 errors, 0 skipped (59 test classes).
- Crops of the same tag before and after each action are to be published under `CollectionViewClassifyMenu/docs/assets/` in
  the image repository (repo rule: attachments are not kept in this repository), linked by raw URL from the PR.
- WeChat DevTools: not started; it waits for the owner to log in (item 217).
