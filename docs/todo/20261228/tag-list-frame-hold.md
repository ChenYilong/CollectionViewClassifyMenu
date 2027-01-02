# TODO (branch ChenYilong/fix-tag-list-animated): keep an animated tag icon's frame

Status: done on 2026-12-28, in a draft pull request. Recorded here rather than in `docs/issue-progress.md`, which the
open pull requests #103 and #104 already change.

## Context

The previous fix drew a static image for an animated icon that left the screen or was bound during a scroll. On
HarmonyOS that image is the loading placeholder, which is not what the owner asked for.

## Requirements and prompt (verbatim)

> cross-platform investigation and fix for CylannimatedItemView frame-hold behaviour in the tag list
> (CollectionViewClassifyMenu repo). Owner expectation: the animated icon pauses while the list scrolls, the view saves
> the frame at the moment of pause, and after the view leaves the screen, is released, or is reused and scrolls back into
> view, it must show that saved frame, not a loading image or a reset frame. Previous fix swapped the animated icon for a
> static image off-screen; the HarmonyOS example shows that static image is an unfinished loading image, so that fix
> misread the intent and must not be kept as the solution. Steps: 1) Read the code for every platform except iOS (iOS is
> owned by another bot; do not edit iOS or the docs/instructions and learn-codebase files touched by draft PR 103).
> Platforms: Android, HarmonyOS, React Native, Flutter, Mini Program, H5 or web, and CrossPlatform. Use
> codegraph_explore or codegraph explore, then Read. 2) For each platform, write down whether it meets the expectation,
> with file and line evidence. Where you can run it locally, run it (Android build and tests on this Windows computer;
> HarmonyOS if the toolchain exists here; otherwise state that it is unverified). 3) Fix every platform that does not
> meet the expectation, with the smallest change that keeps the saved frame across pause, off-screen, release, and
> reuse. Do not restore the static loading image. 4) Branch off origin/master. Open one draft PR per platform fixed or
> one combined draft PR, and do not merge or publish. Do not touch PR 103 or PR 104 files unless a conflict forces it,
> and then say so. 5) Final report: per-platform verdict with evidence, what changed, which tests ran with results,
> which platforms are unverified, and PR links with head SHAs. Stop at draft PRs; a PR opened by you is yours until it
> is ready to merge, so say so in the report.

## Acceptance criteria (100 points, pass 60)

Android, HarmonyOS and Mini Program keep the frame across pause (20), off-screen and reuse (30) and release (10);
every other platform has a verdict with evidence (20); the fixes are verified on a device or emulator (20).

## Verdict before the fix (line numbers on `origin/master` a1c62781)

| Platform | Verdict | Evidence |
|:---|:---|:---|
| Android | not met | recycling stops the icon (`CYLTagListView.kt` about 2367), so does detaching the list (about 2990); a deferred tag shows a still cached per file, or the placeholder (`CYLTagButton.kt` about 304) |
| HarmonyOS | not met | a deferred tag draws `cyl_animated_item_placeholder` (`tagviews/CYLTagButton.ets` about 1609); a rebuilt player goes to the resting frame (about 1300); a scroll does not pause playing icons |
| Mini Program | not met | a tag drawn during a scroll has no `animationUrl` (`cyl-tag-list.js` about 630); a section that leaves the window is destroyed and replays from 0 (about 740) |
| React Native | inherits Android and HarmonyOS | the Android module depends on the Kotlin core (`android/build.gradle:42`), the HarmonyOS view imports the ArkTS core; the web fallback draws no icons |
| Flutter | inherits Android | platform views only (`lib/cyl_collection_view_classify_menu.dart` about 412); Android depends on the Kotlin core; no HarmonyOS plugin |
| H5 | not applicable | `CrossPlatform/h5/src/cyl-tag-list.js` draws text tags only (about 193) |

`CrossPlatform/` holds only H5 and the Mini Program. iOS was not read or changed.

## Result and evidence

The frame is saved per item in each tag list; the vendored animated item views are unchanged.

| Check | Result |
|:---|:---|
| Android `:library:testDebugUnitTest` (Gradle 9.4.1, JDK 17) | 403 tests, 0 failures, 6 of them new |
| HarmonyOS `harmony/scripts/build.sh assembleHap` | succeeded |
| HarmonyOS `harmony/scripts/unit-test.sh` | 364 passed, 4 of them new |
| Mini Program `npm test` | 438 passed, 1 failed (also fails on `origin/master` here; the CI job passes), 3 skipped |
| Mini Program `npm run verify-package` | passed from a folder without a space in its path (it fails with one) |
| Emulator, device, WeChat DevTools | not run |

Score: 80/100 (passes); the 20 points for a device or emulator run are missing.

## TODO (missing points)

- Verify on an Android emulator, a HarmonyOS emulator and WeChat DevTools.
- HarmonyOS: a rebuilt icon shows its saved frame but cannot play on from it (the vendored player only plays from 0):
  ask CYLTabBarController for that. Rive and app-provided players cannot pause. No still is captured, so a tag that was
  loaded before loads at once even during a fling.
- Android: SVGA and Rive report progress 0, so only their still is kept, and they come back on frame 0. Stills are
  limited to 4 MB. DONE (2027-01-03, draft PR #130, `docs/todo/20270102/tag-list-moved-frames.md`): a moved or deleted item
  keeps its frame.
- Mini Program: only Lottie frames are saved.
- DONE (owner's decision, 2026-12-28): a tag that was never loaded keeps showing the loading placeholder mid-fling.
  Android and HarmonyOS did already; the Mini Program drew an empty slot and was fixed. A tag with a static image of its
  own shows that image, and Android shows a still of the same file when another tag already drew it.

## Follow-up (2026-12-29): review thread and SonarCloud on PR 105

Request: fix the two open review threads, then "FIX the SonarCloud issues for PR 105" (11 open).

- A tag selected and then deselected while it had no cell (Android) or no component (Mini Program) got its old frame
  back. Selecting it now drops the saved frame at once; one new test on each platform, both failing before the fix.
- `miniprogram_dist/cyl-tag-list` is the hand-written source (no generator), so it is edited directly.
- SonarCloud: two complexity findings (a helper extracted on each platform), one negated comparison, eight empty stubs in
  the test player (commented).

