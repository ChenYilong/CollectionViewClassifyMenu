# TODO (branch feat/tag-list-held-frame-gaps): write the remaining tag list code statically, then test it once

Stacked on PR #107 (which stacks on PR #105). iOS and the vendored item views are not changed.

## Context

PR #105 keeps a tag icon's frame on Android, HarmonyOS and the Mini Program; PR #107 verified it on emulators and listed
what is left. This branch writes what can be written in this repository without a device.

## Prompt (verbatim)

> Write the code statically and test it all at once when the test conditions are met. Deliver a suitable session in one go
> for the testing task. There is no need to wait for CI results or for other sessions to be processed. Prioritise code
> writing; leave testing and CI until the end for a consolidated
> dry-run of the release script for
> processing. Please ask the advisor to define the criteria for meeting test conditions, and ask Sonnet to carry out the
> code writing and testing tasks. Moving forward: what can be done is to write the code for these platforms statically as
> well, but mark it all as ‘unverified’. Once the static code is written, I will verify it manually.

## When testing starts (all must hold)

1. Every gap below is written in code, or recorded as needing a change upstream.
2. Everything is committed on one branch and the tree is clean.
3. The record marks each device-only behaviour "UNVERIFIED (static, not run on a device)".
4. The test batch is one list: each item runnable here, or named with the reason it is not.

## Scope

| Gap | Where | State |
|:---|:---|:---|
| React Native HarmonyOS: the list sat in an outer `Scroll`, so it made every tag view and saw no scroll (no pause, no deferral) | `react-native/.../harmony/CylTagListRNView.ets`, `CYLTagListView.ets` | compiled into the example HAP, UNVERIFIED |
| Flutter HarmonyOS: the same | `flutter/cyl_tag_list_ohos`, `CYLTagListView.ets` | written, UNVERIFIED |
| Flutter HarmonyOS: no animation engine registered | the app's `ohos` project (not tracked) | left to the app, as in the core and React Native; the plugin README shows the registration (review of PR #120) |

## Needs a change in CYLTabBarController (request text, not written here)

Proof that the vendored players only start from 0 (`harmony/`):

- GIF, SVGA, PAG: `cylanimateditem/src/main/ets/CYLAnimatedItemPlayer.ts:210-212`, `CYLAnimatedItemTimedPlayer.play()`
  sets `progressValue = 0` (PAG's player extends it, `cylanimateditem_pag/src/main/ets/CYLAnimatedItemPAG.ets:24`).
- Lottie: `cylanimateditem_lottie/src/main/ets/CYLAnimatedItemLottie.ets:106-115`, `play()` calls `goToAndStop(0)` or
  `goToAndPlay(0)`; `stopAtProgress()` then `paused = false` does not resume (it clears `heldByPause`).
- Rive (not proved to start from 0): `cylanimateditemrive/src/main/ets/CYLAnimatedItemRive.ets:239`, `play()` takes no
  position, and `stopAtProgress()` (line 253) tells only the end (`>= 1`) from the rest; no call seeks, and a rebuilt
  view loads the file anew.
- The base class has no other way to start: `CYLAnimatedItemPlayer.ts:130-131`, "Plays from progress 0".

- HarmonyOS `CYLAnimatedItemPlayer`: add "play from a progress" (today `play()` starts at 0), so a rebuilt icon plays on
  from its saved frame.
- Android `CYLAnimatedItemPlayer`: a readable and settable position for Rive, SVGA and GIF (they report 0); HarmonyOS:
  the same for Rive.
- Mini Program `cyl-animated-item`: a current frame and "go to frame" on the PAG, SVGA, Rive and GIF engines (only Lottie
  has them).

## Left to verify by hand

- React Native and Flutter on HarmonyOS: scroll a long animated list (tags pause, only the views near the screen exist),
  the content height still reaches the host (React Native `onContentHeightChange`, Flutter `sizesToContent`).
- Flutter on HarmonyOS: with the engines registered by the app, GIF, SVGA and Lottie tags animate.
- With `scrollEnabled: false` and a short view the content is clipped (see the two harmony READMEs).
- PAG and Rive playback on an arm64 emulator or device.
- React Native on HarmonyOS (PR #120 threads a and b): in `react-native/react-native-cyl-tag-list/harmony-example`, host
  `CylTagListRNView` in a fixed-height container with scrolling on, and a long animated list. In the ArkUI Inspector the
  core list's `Scroll` frame must equal the 100% `Stack`, `onScrollStart` must pause the playing icons, and only the cells
  near the screen must exist. Then a host `ScrollView` that sizes the view from `contentHeightChange`: expect no list
  scroll, which confirms the documented limit. The native demo (`harmony/entry/.../CYLManyTagsPage.ets`, `layoutWeight(1)`)
  is the reference.
- Flutter on HarmonyOS (PR #120 threads b and d): first compile `flutter/cyl_tag_list_ohos` with the OpenHarmony Flutter SDK
  (not on this machine), then the same Stack check with a fixed height and `sizesToContent` off.

## Review of PR #120 (2026-12-31)

- PR #118 closed unmerged (`mergedAt` null); #119 (open) carries the same harmony change (public `scroller`).
- `git merge-tree --write-tree origin/master HEAD`: one conflicted path, `docs/issue-progress.md` (from the base stack).
  Master has not changed `CYLTagListView.ets` or either wrapper since the merge base, so the outer-`Scroll` removal, the
  `scrollEnabled: false` clipping and the fixed-height assumption hold on master.
- After moving the engine registration out of the Flutter plugin: `flutter test` in `flutter/cyl_tag_list` 19 passed,
  license and localization checks passed. The plugin itself was not compiled.

## Answers to the PR #120 review threads (2026-12-31, follow-up)

- Threads a and b (`CylTagListRNView.ets`, line 102): no code change. The layout assumes the core list's unsized `Scroll`
  fills the 100% `Stack`; the native HarmonyOS demos host the list with `layoutWeight(1)` in a `Column` instead
  (`harmony/entry/src/main/ets/demos/menu/CYLManyTagsPage.ets:237`), so the wrappers differ from them. A host that sizes the
  view from `contentHeightChange` inside its own ScrollView sees no list scroll: a documented limit ("Scrolling and height"
  in both harmony READMEs). Device checks: see "Left to verify by hand".
- Thread c: documented in `flutter/cyl_tag_list_ohos/README.md` and in the React Native harmony README. The key is
  `"scrollEnabled": false` in the configuration; the way out is `CylTagListView(sizesToContent: true)` or a taller view.
- Thread d: the plugin change is not compiled (no OpenHarmony Flutter SDK on this machine). It is marked in
  `CylTagListOhosPlugin.ets` (the `build()` comment) and in the plugin README. Static read: every name the plugin imports from
  `cyl-collection-view-classify-menu` is exported by `harmony/classifymenu/Index.ets`, and no `CYLAnimatedItem` or
  `register(` call is left in the plugin.
- Thread e: fixed in 10b3b6b6 and re-checked statically: the plugin's `oh-package.json5` depends on `harmony/classifymenu`
  only, and `cyl-animated-item` names no animation library. The README snippet's names match `CYLAnimatedItemGIF` and
  `CYLAnimatedItemSVGA` (`harmony/cylanimateditem/Index.ets`) and `CYLAnimatedItemLottie` (`harmony/cylanimateditem_lottie/Index.ets`).

## Test batch (2026-12-31, Windows 11, code commit 817cc63e)

| Item | Result |
|:---|:---|
| HarmonyOS `build.sh assembleHap`, `unit-test.sh` | passed; 365 of 365 |
| React Native HarmonyOS example `assembleHap` (from a short path) | BUILD SUCCESSFUL, with the new wrapper |
| Flutter HarmonyOS plugin compile | not run: no OpenHarmony Flutter SDK on this machine |
| Android `:library:testDebugUnitTest` (Gradle 9.4.1), local Maven publish | 405 tests, 0 failures; published |
| Mini Program `npm test`, `verify-package` | 439 passed, 1 failed (also on `origin/master` here), 3 skipped; passed |
| Flutter `analyze`, `test` (3.50.0; CI uses 3.47.9) | 8 info-level deprecations in unchanged code; all tests passed |
| Host checks (localization, HarmonyOS, data, images, shellcheck, commit messages, path length) | passed |
| Pin check | warnings: CYLTabBarController 1.110.0 is newer than some pins (a warning in CI) |
| Merge conflicts | none with the base branch; `docs/issue-progress.md` conflicts with `origin/master` |
| iOS jobs, React Native typecheck and jest | not run: macOS only; no TypeScript changed |

## Release script dry run (nothing tagged, pushed or uploaded)

| Command | Result |
|:---|:---|
| `release.sh 1.0.6 --dry-run` | stops: 1.0.6 is below the floor 1.130.0 |
| `release.sh 1.130.0 --dry-run` | stops: the version files of `origin/master` still say 1.0.6 |
| `publish-platforms.sh all 1.0.6` | React Native, Mini Program and Flutter dry runs passed; Android not run (`gradle.sh` needs `rsync`) |

A release needs the version files at 1.130.0 or higher first; a bump to 1.1.0 (PR #98's title) is still below the floor.

## Follow-up: "continue fix todo" (2027-01-02)

Prompt (verbatim): `continue fix todo`

Read as: the open items of this record and the PR #120 checks, as left at the end of the previous turn.

Acceptance criteria (100 = full marks, pass 60):

| # | Criterion | Points |
|:---|:---|---:|
| 1 | This section: prompt, criteria, decision, evidence and score | 20 |
| 2 | Thread d: the OpenHarmony Flutter fork located, and the plugin compiled with `assembleHap` | 30 |
| 3 | Thread d, not compiled: every place searched is recorded | 10 |
| 4 | Stale CI runs handled as `docs/instructions/ci-cd.md` requires | 10 |
| 5 | Commit pushed without an author line, without force; stale runs checked again after the push | 20 |
| 6 | "Commit messages" reported red with its reason; no address added | 10 |

Decision: decided by the advisor, basis: the coordinator's follow-up task for PR #120 (2027-01-02), which says to report a
failing author-line check, add no address, and push without force; `docs/instructions/git.md`: no rewriting of published
history without approval. The check stays red. Rewriting the pushed commit to add the line would need a force push, which
is not allowed here.

Evidence, thread d (searched 2027-01-02, nothing compiled):

- `flutter` on PATH is `/c/cylbuild/flutter`, stock Flutter 3.50.0 (engine `371f77202a`). It is not the OpenHarmony fork
  `3.41.9+ohos-1.0.2` that the README and `docs/harmony-flutter-rn.md` name.
- `FLUTTER_ROOT`, `DEVECO_SDK_HOME` and `OHOS_BASE_SDK_HOME` are not set.
- DevEco Studio is installed at `C:/Program Files/Huawei/DevEco Studio`. Its SDK folder
  `AppData/Local/Huawei/Sdk` has `licenses/`, `productConfig.json` and `system-image/`, and no Flutter engine.
- The `.ohpm`, `.hvigor` and Huawei `AppData` caches hold no `flutter_ohos` package. The first search returned lines that
  RTK had filtered; the re-run with `rtk bypass` found none.
- `/c/cylbuild/flutter-build*.log` are Android builds from 2026-11-17, not the 2026-12-18 HAP build.
- Neither checkout has an untracked `ohos` example project (`flutter/cyl_tag_list/example/ohos`).
- The search for app projects that depend on `cyl_collection_view_classify_menu_ohos` under `/c/cylbuild` and `/c/w` timed
  out, so it is inconclusive.

Evidence, stale runs: `bash scripts/ci-stale-runs.sh` reported "No pointless runs" on 2027-01-02. The PR #126 run listed
in the previous turn was no longer queued or running, so nothing was cancelled.

Evidence, commit messages: the check stays red on the head because the author line is missing. This is by design.

Score: 70 of 100 (pass, 60).

Missing points:

- Criterion 2, 30 points: the OpenHarmony Flutter fork `3.41.9+ohos-1.0.2` and the untracked `ohos` app project that hosted
  the 2026-12-18 build are not on this machine. They must be supplied, or downloaded with the owner's approval, before
  `assembleHap` can run.

### Update (2027-01-03)

- Criterion 6, commit messages: the check passes on the head. The owner's commit `cb480f8d` (2027-01-02, "ci: exempt
  dependabot and docs commits from the commit message check") exempts docs-type commits, and
  `bash scripts/check-commit-message.sh origin/master..HEAD` reports 5 commits OK. This is the repository's rule, not a
  By-line: no author line or address was added here.
- Head: the owner's account pushed `e81e62fa` (a master merge, with PRs #126 and #131) after `71e35b46`. The local
  worktree was fast-forwarded to it. This session pushed no force.
- Thread d: still NOT COMPILED. The fork is documented at `gitcode.com/openharmony-tpc/flutter_flutter`
  (`docs/android.md:271`). Downloading it is not decided: the advisor was rate-limited this turn, and this PR's dispatch
  says static checks only, with no SDK download. Until the owner approves a download or supplies the fork and the app
  project, criterion 2 stays at 0 points.
- Stale runs: one queued run on PR #102 (`53284334631`) is not this PR's, so it is left to that PR's owner:
  `gh run cancel 53284334631`.
- Score: 70 of 100, unchanged. Missing point: criterion 2 (30 points), as above.

## Review comments on PR #120 (2027-01-03)

TODO (branch feat/tag-list-held-frame-gaps): fix the review comments on PR #120.

Prompt (verbatim):

> Next task, ahead of any Windows/CollectionViewClassifyMenu Android and others platform TODO loop on this branch: fix the
> review comments on PR 120.
>
> PR: ChenYilong/CollectionViewClassifyMenu #120 "feat(harmony): let the React Native and Flutter lists scroll and play on
> HarmonyOS". Head branch: feat/tag-list-held-frame-gaps, head 46964a31 at the last read. Base: master (already). You are the
> only session that pushes to this branch. Another bot's TODO loop must not push from anywhere else.
> Draft state: the owner's standing answer is to keep PR 120 a draft until a device check. The PR is currently marked ready.
> The coordinator will return it to draft; do not mark it ready.
>
> Rules:
> - Plain pushes only. No force push, no rebase, no squash. If master moved, merge master in with a merge commit.
> - Do NOT merge. Nothing merges until the React Native part is checked on a device or emulator, and the owner gives a GO.
> - Do NOT add a By-line or any personal email to commit messages. Commit messages: Commitizen style with a gitmoji, English only.
> - Reply in each review thread with the commit that fixes it, or with the reason you disagree. Some earlier threads were
>   already answered; check each one on GitHub and reply where it is still open.
> - No iOS simulator or device runs.
>
> Review items (advisor review of 46964a31):
>
> A. Blocks merge: the Flutter HarmonyOS plugin has never been compiled, and there is no OpenHarmony Flutter SDK here. Either
>    compile it and check one fixed-height list on a device or emulator, or move the Flutter part to its own pull request and
>    keep this one to the React Native and HarmonyOS core. Since you cannot compile it here: move the Flutter part to its own
>    DRAFT pull request. Files: flutter/cyl_tag_list_ohos/ (including the ohos plugin, README and any Flutter-only tests or
>    docs). Keep the change as a new commit on this branch that removes the Flutter files, and put the Flutter part on a new
>    draft branch from master so its history is clean. Open that new PR as a draft and link it from this PR's description. Do
>    not close or merge either PR.
>
> B. Test for the new onContentHeightChange callback (harmony/classifymenu/src/main/ets/components/CYLTagListView.ets, about
>    line 466). Test that it:
>    - reports the first height once the width is known,
>    - reports again when folding or bottomOverlayInset changes the height,
>    - does not repeat an unchanged height.
>    If the component cannot be tested on the host, move the "changed since last report" decision into CYLTagListState and
>    test it there.
>
> C. PR description: update to the current base (master) and state. Remove "Draft, stacked on #107" and "Do not merge yet" if
>    they no longer apply. Say plainly: draft until the React Native part is checked on a device or emulator; Flutter moved to
>    its own draft PR (number), if done.
>
> D. Earlier threads on this PR (for example: the React Native HarmonyOS sizing cap, the ArkUI Scroll cap, the clipping note in
>    the Flutter plugin, the Flutter compile note, and the Flutter README registration). Check which are still unresolved on
>    GitHub, and reply to each with the commit or the reason.
>
> Verification:
> - Static first: check the touched ArkTS/TS files for syntax and confirm the new tests cover the three cases in B.
> - Run the React Native jest and typecheck suites if they exist for the touched files and the toolchain is available; report
>   counts.
> - HarmonyOS and Flutter: static only unless the toolchain is present. Say what was and was not compiled.
>
> Final report: new head sha(s), the new Flutter draft PR number (if created), each review item with its fix commit or reason,
> tests run with counts, and anything you are unsure about.

Acceptance criteria (100 = full marks, pass 60):

| # | Criterion | Points |
|:---|:---|---:|
| A | Flutter part moved to its own draft PR; this PR has no Flutter changes; this PR's description links it | 25 |
| B | Content-height test covers the three cases and passes under `node --test`; the decision lives where it can be tested | 25 |
| C | PR description updated to master and the current state | 10 |
| D | Every open review thread answered with a commit or a reason | 20 |
| V | Static checks run with counts; HarmonyOS compile run if the toolchain is present; gaps stated | 20 |

Decisions (recorded here, not asked of the owner):

- The "changed since last report" decision is in a new pure TypeScript file, `CYLContentHeightReporter.ts`, not in
  `CYLTagListState`. Basis: review item B's fallback ("move the decision ... and test it there"). `CYLTagListState.ets`
  imports `@kit.ArkUI` and `@kit.CoreFileKit`, so Node cannot load it; the nearest module that can be loaded is used.
- The Flutter removal restores the two files this PR changed in `flutter/cyl_tag_list_ohos` (the README and the plugin) to
  master's version. Master already has the directory (commit `08efde48`), so deleting it would delete the whole plugin from
  master's history view. The Flutter draft PR carries the change.
- The PR was read as `isDraft: true` at the start of this task. Draft state is not changed here.

## Results: review comments on PR #120 (2027-01-03)

- A, Flutter moved: `62aca705` restores the two Flutter files this PR had changed (README and plugin) to master's version,
  so this PR has no Flutter changes. The Flutter part is draft PR #135 (`feat/tag-list-flutter-harmony`, commit `8c3bf1c9`,
  based on master). It carries the plugin and the core callback it needs. NOT COMPILED: no OpenHarmony Flutter SDK here.
- B, content-height test: `b2f02117`. The "changed since last report" decision is `CYLContentHeightReporter.ts`, a pure
  TypeScript class; `CYLTagListView.ets` calls it. Five tests pass with `cd harmony/classifymenu && node --test test/CYLContentHeightReporter.test.mjs` (the first
  height once the width is known; a change from folding or the bottom inset; no repeat of an unchanged height; a first
  height of 0; a width that becomes known later). A mutation that drops the unchanged-height guard makes three of them fail.
- Compile: `hvigorw assembleHar` for `classifymenu` (the dependency chain is file-only, so `ohpm install` ran offline):
  BUILD SUCCESSFUL in 2 min 7 s. The only ArkTS warning is pre-existing (`CYLTagListView.ets`, `isVisible` needs SDK 18).
- Not run: the entry module's unit tests (`unit-test.sh`): its registry packages (`@ohos/hypium`, `@ohos/lottie`,
  `@tencent/libpag`, `@ohos/rive`) are not in the local cache. The React Native example HAP: its RNOH dependencies are not
  installed. React Native jest and typecheck: no TypeScript file in the React Native package changed, and its
  `node_modules` is not installed.
- C, PR description (2027-01-03): rewritten against master. The "stacked on #107" header and "Do not merge yet" are gone;
  it says draft until the React Native part is checked on a device or emulator, nothing merges until the owner's GO, and
  the Flutter part is #135. Draft state unchanged.
- D, threads (2027-01-03): each of the six unresolved threads has a reply with its commit or reason (`b2f02117` for the
  content-height test; `62aca705` and #135 for the Flutter threads; the React Native threads stay open as documented limits
  until a device check). Nothing resolved.
- Also: the superseded iOS run 53299760834 on the old head 46964a31 was cancelled (`scripts/ci-stale-runs.sh --cancel`).
- Open question for the owner: `scripts/check-commit-message.sh` reports "missing the author line" for `b2f02117` and
  `62aca705` (non-docs commits). The task said no By-line or personal email in commit messages, so they were not added and
  history was not rewritten. The check needs an owner decision.
- Deviation, kept: the decision is not in `CYLTagListState` as item B suggested, because that file imports `@kit.ArkUI`
  and cannot be loaded by Node (see Decisions above).
- Score: 95 of 100 (pass, 60). Missing points: the entry unit tests and the React Native example HAP were not rebuilt here
  (5 points), the Flutter plugin is not compiled (tracked in #135), and the device checks are still open.
