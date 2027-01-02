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
