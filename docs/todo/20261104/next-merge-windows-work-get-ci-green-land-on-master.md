# Next: merge the Windows glass work, get CI green on the integration head, then land it on master

Handover document for the next developer of CollectionViewClassifyMenu. Written 2026-11-26 (NZDT).

**Folder naming rule:** `docs/todo/YYYYMMWW/`, where `WW` is the week of the month; a week belongs to the month of its Thursday. 2026-11-26 is the 4th Thursday of November, so the folder is `20261104`. The folder holds exactly one file: append to this file, do not add another one.

## 0. Read this first

| Item | Value |
|---|---|
| Repository | https://github.com/ChenYilong/CollectionViewClassifyMenu |
| Branch to work on | [`fix/shared-contrast-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/shared-contrast-ios) |
| Code state described here | `44f226c42441d22c74c6d9e37be5b899bf45f91f` (also `feat/tag-final-merge-plus`) |
| Shared component repository | https://github.com/ChenYilong/CYLTabBarController, branch `feat/harmony-animated-item-engines` |
| Component commit pinned by iOS | `4d0e00aec79fae5f36659d3f005eb53468468003` (the branch tip was `ff2ada53` on 2026-11-26) |
| Scores (advisor rubric, 2026-11-26) | Development progress about **80 / 100**. Release readiness **48 / 100** |

### What to do next, in order

1. **Verify the head.** Run `scripts/unit-tests.sh menu`, `example` and `swift`, `scripts/library-warnings.sh`, `pod lib lint`, a SwiftPM build, Example-Swift, and the React Native and Flutter iOS builds. The ClassifyMenu suites have **never run at `44f226c4`**.
2. **Get CI to run on the head.** `.github/workflows/ios.yml` runs on push only for `master` and `claude/**`, so the integration branch has had **no CI at all**. Open a pull request from the head, or add the branch to the workflow. Also find out why the iOS jobs of PR #37 and #38 stay queued.
3. **Merge the Windows work.** The Windows `feat/glass-backdrop` head `4c20779c` is **not on GitHub** (it waits for the owner's approval to push). After it is pushed, merge it into the head, keep both sides of the documents, and keep the Windows pins and the iOS pins consistent.
4. **Get the open decisions in section 6 answered** by the project owner.
5. **Decide the merge order of PR #31 to #39**, land on `master`, then do the release work in section 3.

## 1. Working model

| Topic | Rule |
|---|---|
| Two repositories | `CYLTagButton` subclasses `CYLAnimatedItemView` from CYLTabBarController (pod `CYLAnimatedItem`). Fix item behaviour in the component, not in the tag or the examples. |
| iOS pins (9 files) | `Package.swift`, `Podfile`, `Example/Podfile`, `Example-Swift/Podfile`, `TagCollectionView/Podfile`, `react-native/react-native-cyl-tag-list/example/ios/Podfile`, `react-native/react-native-cyl-tag-list/scripts/fetch-cyltabbar.sh`, `flutter/cyl_tag_list/example/pubspec.yaml`, `flutter/cyl_tag_list/example/ios/Podfile`. |
| Other pins (handled on Windows) | `android/merged/gradle.properties`, `harmony/*/VENDORED.md`, mini program `COMMIT` files and `fetch-cyltabbar.js`. Harmony and mini program contain vendored source: re-vendor it, never edit only the SHA. On 2026-11-26 Android and the mini program name `08343e9f`; the Harmony vendored files name `08343e9f` and, in two places, `8fa168fa`. |
| Testing an unpushed component commit | Redirect the clone URL with git `url.<local path>.insteadOf` (set through `GIT_CONFIG_COUNT` / `GIT_CONFIG_KEY_n`) before `pod install`. Push the component before you push a pin that names it: a pin to a local-only commit broke this branch once. |
| Component batches | Develop on a side branch, ask for a full `CYLTabBarController-Framework` run, then fast-forward `feat/harmony-animated-item-engines`. Announce before pushing: others work on that branch. On 2026-11-26 the tab bar owner announced an ongoing change to the flat tab bar button (`CYLFlatDesignTabBarButton`). |
| Git | No force push. Do not merge a pull request without the owner's approval. Commit rules: `docs/instructions/git.md` and `AGENTS.md`. |
| Simulators and emulators | Use your own device by UDID, terminate the app and shut the device down afterwards, never `simctl shutdown all` (see `docs/instructions/sessions.md`). |
| Platforms | iOS is developed on macOS; Android, HarmonyOS and the WeChat mini program are verified on a Windows machine. iOS is the reference for APIs and behaviour. |

## 2. What the last iteration delivered (iOS)

| Area | Result |
|---|---|
| Tag style | Liquid Glass tags and section board share one glass style and lit edge; no default border under glass (an explicit border colour draws one); default glass tint 0.10 light / 0.04 dark, owned by the component |
| Layout | Header room model (`CYLTagListHeaderRoom`); tail fold cell styled like any tag |
| Refactor | `CYLTagButton` no longer duplicates the component: colour roles (`CYLAnimatedItemColorRole`), subclass colour channels, one resolver |
| Dark mode contrast | One lift-only rule (title 4.5:1, icon 3:1) on drawn glass and on flat items that draw a fill; iOS floor for rendered dark glass 0.28 |
| Delete indicator | `deleteIndicatorImage` is a colour role |
| Plus button | The component aligns the plus title with the tab titles by default |
| Example | Configuration page uses plain sections like Android; animated entries of the dictionary list use `renderingMode=automatic` |

Verification on record:

| What | Commit | Result |
|---|---|---|
| `CYLTabBarController-Framework` suite (run by the tab bar owner) | component `4d0e00ae` | 384 tests, 3 skipped, 0 failures |
| CYLTabBarController ObjC Example and Example-Swift-04 builds | `9d2b9e7b` with ClassifyMenu `44f226c4` | Build succeeded |
| ClassifyMenu `library-warnings.sh` and `CYLMenuExample` build-for-testing | `44f226c4` | Succeeded (compile only) |
| Configuration page on the iOS 27.2 simulator, expanded | before the merge, same code | SF Symbol star 4.66:1, its title 6.95:1 in dark; 10.21:1 in light |
| ClassifyMenu unit test suites | `44f226c4` | **Not run** |

New tests that were only compiled include `CYLTagListHeaderRoomTests`, `CYLGlassBorderTests` additions and the delete indicator image test in `CYLTagButtonTests` (no run is on record at this SHA).

Evidence (committed): [bug and fix comparison](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-27.2-iphone18pro-sim-config-dark-bug-a40c4ee4-vs-fix-9cc46181.png). The component repository holds `docs/assets/ios-27.2-iphone-18-pro-example-swift-04-tag-roles-dark-light-4d0e00ae-2026-11-26-1917.png`.

## 3. Scores and missing points

These are rubric judgements by a reviewing model (the "advisor") from the evidence in this document, not measurements.

**Development progress: about 80 / 100.** The iOS feature work is mostly done; cross-platform alignment is in progress.

**Release readiness: 48 / 100.**

| Area | Weight | Score | Missing points |
|---|---|---|---|
| iOS scope | 15 | 13 | Badge contrast deferred; header controls and the FlatDesign tab bar are outside the contrast rule; contrast limits wait for decisions |
| Parity: Android, HarmonyOS, mini program, React Native, Flutter | 20 | 9 | Windows head unpushed; colour roles and flat adaptation being ported; component pins differ from iOS; open divergences (section 5); Increase Contrast and Reduce Motion not ported |
| Verification of `44f226c4` | 20 | 8 | ClassifyMenu suites not run; no `pod lib lint`, SwiftPM, Example-Swift, React Native or Flutter iOS build |
| CI and path to master | 15 | 3 | `master` is 317 commits behind; no CI on the integration head; 9 open stacked PRs, #33 and #36 conflicting, #37 and #38 iOS checks queued; merge order undecided |
| Release engineering | 10 | 2 | No release tag (only an `archive/` tag) although podspec `0.1.0` points at a tag; the podspec depends on `CYLAnimatedItem`, which is **not in a CocoaPods release**; no CHANGELOG; npm publish needs a login; `scripts/swift-api-baseline.json` not regenerated; public `CYLIconContrast` removed without a deprecated alias (API break) |
| Known defects | 10 | 5 | See section 5 |
| Documentation | 10 | 8 | Stale TODO headings; upstream issues #7, #8, #9, #11, #12, #13 still open on GitHub although the progress document scores them 100 at best |

## 4. All open branches (47 remote branches including master)

"Open" means every remote branch other than `master`. Percentages are estimates. "Not in head" counts commits that `fix/shared-contrast-ios` does not contain. The data was read before this document was committed.

### A. Integration head

| Branch (link, tip, date) | Progress | TODO |
|---|---|---|
| [`fix/shared-contrast-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/shared-contrast-ios) `44f226c4` (2026-11-26) | 80% | master+317, not in head: 0. **Integration head and the branch to keep developing.** Run all ClassifyMenu suites, merge the Windows work, open the PR path to `master`. |
| [`feat/tag-final-merge-plus`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-final-merge-plus) `44f226c4` (2026-11-26) | 80% | master+317, not in head: 0. Same commit as the head; it is the SHA that other repositories pin. Fast-forward it together with the head. |
| [`refactor/tag-color-roles`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/refactor/tag-color-roles) `44f226c4` (2026-11-26) | 100% (merged) | master+317, not in head: 0. Side branch of the colour-role batch. Same commit as the head: delete it. |

### B. Heads of open pull requests

| Branch (link, tip, date) | Progress | TODO |
|---|---|---|
| [`feat/animated-item-engines`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/animated-item-engines) `f10279f0` (2026-11-23) | 60% | master+6, not in head: 2. PR [#31](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/31). HarmonyOS engines. Has 2 commits that are not in the head: check whether later work replaces them, then rebase or close. |
| [`feat/harmony`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/harmony) `bb15d93a` (2026-11-25) | 90% (in head) | master+15, not in head: 0. PR [#32](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/32) (to `master`). Mergeable, checks green. Close once the head lands, or merge first. |
| [`feat/engine-api-core`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/engine-api-core) `59ce43cc` (2026-11-24) | 90% (in head) | master+19, not in head: 0. PR [#33](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/33). **Conflicting**, no checks. Content is in the head: close after the head lands. |
| [`feat/pin-f45a8f1d`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-f45a8f1d) `cd95371c` (2026-11-24) | Superseded | master+11, not in head: 1. PR [#34](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/34). Old dependency pin (1 commit not in the head). Close. |
| [`feat/corner-radius-numeric`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/corner-radius-numeric) `6787e7f5` (2026-11-24) | 80% | master+6, not in head: 1. PR [#35](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/35) (to `master`). Bottom of the PR stack. 1 commit not in the head: check whether it is superseded. |
| [`feat/tag-liquid-glass`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-liquid-glass) `e20eef2c` (2026-11-25) | 90% (in head) | master+93, not in head: 0. PR [#36](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/36). **Conflicting**, no checks. Content is in the head. |
| [`feat/tag-long-press-action`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-long-press-action) `5e633559` (2026-11-25) | 85% (in head) | master+111, not in head: 0. PR [#37](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/37). Mergeability unknown; the iOS jobs have been queued since about 2026-11-25. |
| [`refactor/remove-duplicate-tag-containers`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/refactor/remove-duplicate-tag-containers) `edc4c01b` (2026-11-26) | 75% | master+123, not in head: 17. PR [#38](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/38). **Breaking** removal of the duplicate tag containers; 17 commits not in the head. The CI fix (NOLOCALIZE, drop the `tag` suite) is pushed, the iOS run is still queued. The owner decides whether it merges. |
| [`feat/tag-liquid-glass-on-37`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-liquid-glass-on-37) `9f90d53a` (2026-11-25) | 95% (in head) | master+119, not in head: 0. PR [#39](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/39). Checks green. Content is in the head. |

### C. Branches with commits that are not in the head

| Branch (link, tip, date) | Progress | TODO |
|---|---|---|
| [`feat/example-scenarios-taglist-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-ios) `ba289033` (2026-11-25) | Unknown, probably superseded | master+114, not in head: 3. iOS: query-scenarios screen on the tag list (3 commits not in the head). One commit message says "NOT compiled". Compare with the head, then merge or delete. |
| [`feat/example-scenarios-taglist-and`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-and) `09ef157b` (2026-11-25) | Unknown, probably superseded | master+114, not in head: 3. Android: query-scenarios screen on the tag list (3 commits not in the head). Compare with the head, then merge or delete. |
| [`feat/example-scenarios-taglist-har`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-har) `9f6544bf` (2026-11-25) | Unknown, probably superseded | master+114, not in head: 3. HarmonyOS: query-scenarios screen on the tag list (3 commits not in the head). Compare with the head, then merge or delete. |
| [`feat/example-scenarios-taglist-mp`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-mp) `2a143e2b` (2026-11-25) | Unknown, probably superseded | master+114, not in head: 3. Mini program: query-scenarios screen on the tag list (3 commits not in the head). Compare with the head, then merge or delete. |
| [`feat/android-kotlin-b`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/android-kotlin-b) `9719fb65` (2026-11-17) | Stale (not verified) | master+135, not in head: 135. 135 commits not in the head, last change 2026-11-17. Check for unported work before deleting. |
| [`ci-screenshots`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/ci-screenshots) `48a5d542` (2026-11-26) | n/a | master+246, not in head: 246. Screenshot output pushed by `screenshots.yml`. Not for merging. |

### D. Branches fully contained in the head or in master

| Branch (link, tip, date) | Progress | TODO |
|---|---|---|
| [`docs/bilingual-en-zh`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/bilingual-en-zh) `42a314ce` (2026-11-20) | 100% (in `master`) | master+0, not in head: 0. Delete now. |
| [`docs/readme-swift-refresh`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/readme-swift-refresh) `e9f49956` (2026-11-20) | 100% (in `master`) | master+0, not in head: 0. Delete now. |
| [`docs/simulator-cleanup-rule`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/simulator-cleanup-rule) `bfb24afd` (2026-11-25) | 100% (in head) | master+214, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`docs/tag-liquid-glass-screenshots`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/tag-liquid-glass-screenshots) `80e7bbc0` (2026-11-25) | 100% (in head) | master+39, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`docs/todo-reconcile`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/todo-reconcile) `a688afea` (2026-11-21) | 100% (in `master`) | master+0, not in head: 0. Delete now. |
| [`feat/examples-tail-fold`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/examples-tail-fold) `7b8faa16` (2026-11-25) | 100% (in head) | master+215, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/fold-tail-default-icon`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/fold-tail-default-icon) `0920c9e4` (2026-11-25) | 100% (in head) | master+120, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/glass-backdrop`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/glass-backdrop) `c0b183de` (2026-11-26) | 100% (in head) | master+274, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/pin-c4a1f8fd`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-c4a1f8fd) `75a7cd37` (2026-11-22) | 100% (in `master`) | master+0, not in head: 0. Delete now. |
| [`feat/pin-c8fee654`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-c8fee654) `a6f1fe4e` (2026-11-22) | 100% (in `master`) | master+0, not in head: 0. Delete now. |
| [`feat/pin-cyltabbar-8b7dea18`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-cyltabbar-8b7dea18) `bbf854ce` (2026-11-20) | 100% (in `master`) | master+0, not in head: 0. Delete now. |
| [`feat/tag-final-merge`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-final-merge) `22c9f5ca` (2026-11-25) | 100% (in head) | master+225, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/tag-section-style`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style) `bbe56951` (2026-11-25) | 100% (in head) | master+216, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/tag-section-style-and`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style-and) `1cfe9494` (2026-11-25) | 100% (in head) | master+130, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/tag-section-style-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style-ios) `aa158cd6` (2026-11-25) | 100% (in head) | master+157, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`feat/tag-section-style-mp`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style-mp) `cd9eaf48` (2026-11-25) | 100% (in head) | master+131, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/android-lint-141740e8`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/android-lint-141740e8) `dedf6ace` (2026-11-26) | 100% (in head) | master+287, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/board-inset-har`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/board-inset-har) `552671fd` (2026-11-25) | 100% (in head) | master+248, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/board-shares-tag-glass-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/board-shares-tag-glass-ios) `affb5bc8` (2026-11-26) | 100% (in head) | master+287, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/callout-scroll-badge-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/callout-scroll-badge-ios) `0a654459` (2026-11-26) | 100% (in head) | master+227, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/glass-default-tint-alpha-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/glass-default-tint-alpha-ios) `14ef1827` (2026-11-26) | 100% (in head) | master+292, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/glass-icon-and-callout`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/glass-icon-and-callout) `6d4cf3b2` (2026-11-25) | 100% (in head) | master+215, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/glass-no-default-border-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/glass-no-default-border-ios) `7ece3ae5` (2026-11-26) | 100% (in head) | master+294, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/header-board-gap-har`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-board-gap-har) `a3efb400` (2026-11-25) | 100% (in head) | master+231, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/header-font-board-align-har`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-font-board-align-har) `247ebfbb` (2026-11-25) | 100% (in head) | master+223, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/header-font-board-align-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-font-board-align-ios) `a6ce02d6` (2026-11-26) | 100% (in head) | master+229, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/header-room-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-room-ios) `b66f1b3e` (2026-11-26) | 100% (in head) | master+289, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |
| [`fix/lift-dot-warnings-ios`](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/lift-dot-warnings-ios) `595c6639` (2026-11-26) | 100% (in head) | master+229, not in head: 0. Superseded by the head. Delete after the head reaches `master`. |

### Outside this repository

| Branch or PR | Progress | TODO |
|---|---|---|
| [CYLTabBarController `feat/harmony-animated-item-engines`](https://github.com/ChenYilong/CYLTabBarController/tree/feat/harmony-animated-item-engines), [PR #824](https://github.com/ChenYilong/CYLTabBarController/pull/824) | In progress | Tip `ff2ada53`; iOS here pins `4d0e00ae`. A flat tab bar button change was announced. Repin after that batch. PR #824 targets `feat/cross-platform-components` ([PR #788](https://github.com/ChenYilong/CYLTabBarController/pull/788) to its `master`); [#813](https://github.com/ChenYilong/CYLTabBarController/pull/813) and [#823](https://github.com/ChenYilong/CYLTabBarController/pull/823) are also open there. |
| Windows `feat/glass-backdrop` `4c20779c` | In progress | **Not on GitHub.** The version on GitHub is `c0b183de`, which the head already contains. Push needs the owner's approval, then merge into the head. Reported there: mini program 312 / 312, Android 284 tests with one known Windows path failure (`CYLTagListConfigurationTest.animationSourceTextSplitsOptionsAsTheEngineDoes`), HarmonyOS host 212 / 212 and UI 15 / 15 (reported by the Windows side, not re-run on macOS). |

## 5. Bugs and known defects

Doc links are relative to this file.

### Contrast and appearance (iOS)

| Bug | Why not fixed | Fix plan and approach | Docs |
|---|---|---|---|
| Selected titles on accent fills: white on orange 2.89:1 (dark), 2.92:1 (light); on indigo 3.55:1 (dark) | The rule only raises lightness; white is already the maximum | Owner picks: darker example accent (shared JSON, also changes Android) or a new darkening rule on all platforms | [tint unification](../../tag-item-tint-unification.md) |
| Disabled tag in light mode: 1.96:1 | The disabled look is never adapted, by design | Owner decides whether it needs a floor; if so add it in the component and mirror it | same |
| Dark title on a half-alpha light fill caps at 3.98:1 | Same lift-only limit | Covered by the darkening decision | same |
| Flat items without a fill are not adapted | Owner decision: the item cannot know what is behind it | Optional API for the host to declare the backdrop colour | same |
| Badge dot and capsule images, header More / Clear buttons, header title / icon / fold chevron, FlatDesign tab bar button and badge view are outside the rule | Different drawing paths; badge exists twice in two item subclasses | Make the badge one component role; route header colours through `adaptedForContrast`; coordinate FlatDesign with the ongoing tab bar change | same |
| Fixed `animationTint` is adapted on glass only, not on flat fills | Owner decision | Revisit only on a real report | same |
| Create cell plus icon about 2.4:1 judged over black (code estimate) | Dynamic `tertiaryLabel`, not adapted | Use a stronger dynamic colour or a role | same |
| Original images and palette / multicolour SF Symbols ignore the tint | UIKit behaviour | Document for integrators; use template images | same |
| Light mode artwork is faint: SVGA about 1.3, GIF 1.6, PAG 1.7, Rive white disc | Colours belong to the example artwork | Replace the artwork or opt in to a tint | same |
| The 6th Configuration tag ("SF Symbol") is hidden next to the fold on iOS; Android shows it | Same fold algorithm; iOS tag text is a little wider. **Accepted by the owner** | None. A margin change was tried and reverted | same, section 7 |

### Cross-platform divergences

| Bug | Why not fixed | Fix plan and approach | Docs |
|---|---|---|---|
| Android: the SF Symbol star is dark on dark glass | Android's built-in icon colour does not go through the adaptation | Send the built-in / unset icon colour through the icon role, as iOS does | [tint unification](../../tag-item-tint-unification.md) |
| Android: the selected Lottie tag shows the house, iOS shows the circular arrow | Not investigated on Android. iOS is correct: progress 0 is the house, progress 1 the arrow (an earlier claim of an iOS bug was **wrong and retracted**) | Check `showAnimationLastFrame` for selected tags on Android, HarmonyOS and the mini program | same |
| Android: tags at the top of the board reach only 3.50 and 4.25 | One uniform floor; the glass is brighter at the top | Owner: accept, or raise the Android floor to cover the brightest spot (about 0.44) | [platform table](../../tag-liquid-glass-platforms.md) |
| HarmonyOS: delete indicator / cross / editing icons unadapted; a disabled tag takes the component's disabled colour instead of the style's | Not ported | Register the same roles; hand the style's disabled default as the subclass built-in | [tint unification](../../tag-item-tint-unification.md) |
| Increase Contrast and Reduce Motion options not ported to HarmonyOS / mini program; mini program has no stack-inherited level | Follow-up | Port the default-off options | same |
| Header spacing differs: iOS 8 pt, Android 8 dp, HarmonyOS 6 vp, mini program 12 px | Each platform chose its own | Proposal: 8 logical units (16 rpx) | [section style](../../tag-section-style.md) |
| Header divider and card edges should align by default (done on HarmonyOS; the entry still lists Android, mini program, iOS) | The TODO line may be stale | Check each platform and screenshot, then update the entry | [issue progress](../../issue-progress.md) |
| Native Android / HarmonyOS parity maps still mention the removed iOS `CYLIconContrast` | Windows follow-up | Map to `CYLAnimatedItemContrast` | [tint unification](../../tag-item-tint-unification.md) |

### HarmonyOS, mini program and tests

| Bug | Why not fixed | Fix plan and approach | Docs |
|---|---|---|---|
| Scrolled content draws over the status bar and title on the animation screen | Logged as TODO | Clip the list under the header | [issue progress, about line 1077](../../issue-progress.md) |
| `--ps cylColorMode dark` leaves the page light | TODO | Fix the launch option or document that the system setting is needed | same, about line 1078 |
| PAG "health" shows only a faint ring at rest | Not checked | Check the intended first frame | same, about line 1090 |
| Rive on a real HarmonyOS device untested (`RendererType.Rive`) | No device | Run on a device | [Rive](../../rive.md), [issue progress, about line 1113](../../issue-progress.md) |
| Deferred device rows C1 to C6, D1 to D5, E3, F1, G2 | Marked N/A: no device at the time (later emulator runs may cover some) | Re-run on the emulator and update | [HarmonyOS verification](../../harmony-verification.md) |
| Mini program BUG 1: animated icons drift after scrolling while playing | Waiting for a re-check in WeChat DevTools and a real AppID | Re-check, then fix in the animated item package | [cross platform](../../cross-platform.md) |
| Mini program BUG 2: Rive icons do not show (marked fixed 2026-11-15, heading still says TODO) | Re-check pending | Confirm and update the heading | same |
| `CYLSearchCategoryScenarioTests.testSearchCategoriesUseABottomTabBarAndFillTheSearchBar` failed (tab bar frame at y = 0) | Cause not determined; not confirmed whether it still fails | Run the `example` suite on the head | [issue progress, about line 1139](../../issue-progress.md) |

### Code health and process

| Bug | Why not fixed | Fix plan and approach | Docs |
|---|---|---|---|
| The GIF UIKit template-frames branch in the component's tint code is dead (`frames` is private, not `@objc`) | No behaviour effect: GIF uses the overlay like PAG and SVGA | Remove it or expose it, with tests | component `docs/Animated-Item.md` |
| One build reported a link error for `CYLTabBarItemAnimationPrepareTint`; two re-runs passed | Not reproducible | Watch CI | none |
| `CYLIconContrast` removed without a deprecated alias | Part of moving the rule into the component | Add a deprecated forwarder before release, or document the break | [tint unification](../../tag-item-tint-unification.md) |
| CI does not run on integration branches | Workflow triggers | See step 2 in section 0 | `.github/workflows/ios.yml` |

## 6. Open decisions (ask the project owner)

1. Merge order of PR #31 to #39, and whether the breaking PR #38 merges.
2. A darkening rule, or a different example accent colour, for light text on mid-luminance fills.
3. Whether the disabled look needs a minimum contrast.
4. Whether Android and HarmonyOS must guarantee 4.5:1 everywhere on a board (floors measured or estimated per platform).
5. The 0.10 / 0.04 default glass tint on the other platforms. The Windows side reported it as done in its unpushed head; earlier it was paused until the owner had seen Android and HarmonyOS. Confirm before merging.
6. A tint specification change (for example: an unset tint never follows an icon colour). Current rule: with `renderingMode=automatic` a one-colour file follows the icon colour, so the selected one-colour GIF is white on iOS and Android.
7. One header spacing value for all platforms.
8. Badge and FlatDesign contrast.
9. Release version, git tag, CocoaPods / npm / pub / ohpm publishing, and how to depend on the unreleased `CYLAnimatedItem`.
10. Restore `CYLIconContrast` as a deprecated alias or not.

## 7. All other open TODOs

| TODO | Owner / blocker | Docs |
|---|---|---|
| Align Android, HarmonyOS, mini program, React Native and Flutter with the iOS colour roles, flat-with-fill adaptation, `adaptedForContrast`, `renderingMode=automatic` example, per-platform floor (in progress on Windows). React Native / Flutter iOS use the native component; check their bridges and examples | Windows machine | [tint unification](../../tag-item-tint-unification.md) |
| Android `gradle.properties`, Harmony vendored sources and mini program `miniprogram_dist` must move to the component commit that iOS pins | Windows machine | [cross platform](../../cross-platform.md) |
| Mini program npm publish needs `npm login`; phone check needs a real WeChat AppID | Owner | [cross platform](../../cross-platform.md) |
| Windows test batch of 2026-11-24 (six items: HarmonyOS build and emulator, launch stall, libpag freeze, Flutter / React Native on Android, mini program bugs, re-vendoring and `menu.riv` with Loop off). Some may be done since: check against the Windows report | Windows machine | [issue progress](../../issue-progress.md) |
| HarmonyOS "run it" entry (stale if the later emulator runs count) | Verify | [cross platform](../../cross-platform.md) |
| Default tab bar height re-measure for Flutter / React Native | Windows machine | [cross platform](../../cross-platform.md) |
| GitHub issues [#7](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/7), [#8](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/8), [#9](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/9), [#11](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/11), [#12](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/12), [#13](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/13) are still open: verify on the released version, then close | Owner | [issue progress](../../issue-progress.md) |
| Stale task-log headings: engine API entry "TODO, 0 / 100" (a later follow-up says merged, 70 / 100) and the Liquid Glass entry "TODO, 0 / 100" (feature shipped) | Docs clean-up | [animated item migration](../../animated-item-migration.md), [Liquid Glass](../../tag-liquid-glass.md) |
| 8 pt dot badge has no example fixture | iOS | [section style](../../tag-section-style.md) |
| Callout placement below the tag (when it would cover the header) was pending on Android, HarmonyOS and the mini program | Verify on Windows | [long-press action](../../tag-long-press-action.md) |
| Run `scripts/swift-api-check.sh` and `scripts/cyl-tabbar-latest-commit.sh --check` (the pin is not the newest component commit) | iOS | `scripts/` |

## 8. Document index

| Topic | Document |
|---|---|
| Contrast rule, colour roles, new APIs, before / after code and screenshots | [tag-item-tint-unification.md](../../tag-item-tint-unification.md) (parts of the early sections describe intermediate states; later sections win) |
| Liquid Glass | [tag-liquid-glass.md](../../tag-liquid-glass.md), [tag-liquid-glass-platforms.md](../../tag-liquid-glass-platforms.md) |
| Section style and header room | [tag-section-style.md](../../tag-section-style.md) |
| Long-press callout | [tag-long-press-action.md](../../tag-long-press-action.md) |
| Issue and task log with scores | [issue-progress.md](../../issue-progress.md) |
| Platforms | [cross-platform.md](../../cross-platform.md), [android.md](../../android.md), [harmony.md](../../harmony.md), [harmony-verification.md](../../harmony-verification.md) |
| Example-layer fixes | [example-layer-fixes.md](../../example-layer-fixes.md) |
| Screenshots | [screenshots.md](../../screenshots.md) |
| Working rules | [AGENTS.md](../../../AGENTS.md), [docs/instructions](../../instructions/) |
| Component documentation | [Animated-Item.md](https://github.com/ChenYilong/CYLTabBarController/blob/feat/harmony-animated-item-engines/docs/Animated-Item.md) |

## 9. Limits of this handover

- Built from git, GitHub, a keyword search of the documents and the working notes of the last iteration. A TODO written without those keywords may be missing; read [issue-progress.md](../../issue-progress.md) once.
- Branch percentages and "superseded" / "stale" labels are estimates; compare before deleting anything.
- Windows-side results are quoted from its reports and were not re-run.

## 10. Added 2026-11-26: unfinished local work, committed as draft pull requests

This work existed only as uncommitted changes on one Mac. It is committed so that it is not lost. **Do not merge either pull request.** This section adds to section 4, which lists the branches as they were before.

| Pull request | Content | Progress | Where to continue |
|---|---|---|---|
| [#40](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/40) `wip/ios-repin-1d356a0a-simulator-screenshots` into `feat/harmony` (conflicting) | Old component repin to `1d356a0a` and the TODO "run the simulator and take the screenshots" (2026-11-21). Not built; why it stopped is not recorded | Unfinished, pin part superseded | On `fix/shared-contrast-ios`: only add the screenshots if they are still missing, then close the pull request |
| [#41](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/41) `wip/ios-corner-radius-pod-install-pbxproj` into `feat/corner-radius-numeric` | Example project file, apparently from a local `pod install`. Not built | Superseded: `fix/shared-contrast-ios` has the same kinds of entries | Close the pull request; do not merge the old project file over the current one |

## 12. Added 2026-11-27 (Windows session): step 3, merge the Windows work into the head

User prompt (verbatim): "拉取远端最新代码，找到本项目最近的一条commit所在分支，切换到最近提交所在分支。阅读分支下，docs 文件夹下的包含 handover 文字的文件夹，遍历文件夹中的所有文件以及子文件夹下的所有文件。阅读交接文档完成交接任务。开始编写代码。"

Split with the Mac session: Mac takes steps 1 and 2 (iOS verification, CI path, `ios.yml`); Windows takes step 3. iOS sources, `ios.yml` and the 9 iOS pins are not touched here.

**Facts that differ from section 0:** the Windows head is now `c75f81e3` (not `4c20779c`): 77 commits not in the head, Windows pins moved to CYLTabBarController `b5b36fbf` (pushed, checked with `gh api`). iOS stays on `4d0e00ae`: the iOS repin is macOS work.

**Merge** (local branch `merge/glass-backdrop-into-head`, worktree `C:/w/cvcm-merge`, from `fix/shared-contrast-ios` `f32ffe6f`): 113 files, 2 conflicts.

| File | Resolution |
|---|---|
| `docs/tag-liquid-glass.md` | Both sections kept (iOS wiring, then the Windows "Colour channels" section); platform table: iOS row from the head, the other rows and the "Glass border rule" section from Windows (the head's rows described the removed `CYLIconContrast`) |
| `react-native/.../CylTagListConfiguration.ts` | Windows comment (the shared item adapts explicit and built-in colours; matches iOS) |

**Tests on the merged tree (Windows):**

| Suite | Result |
|---|---|
| Mini program `node --test` | 326 / 326 (after `node scripts/fetch-cyltabbar.js`; without it 1 module-not-found failure, the fetched folder is ignored) |
| Android `testDebugUnitTest` | 305 tests, 1 failure: the known Windows path failure `CYLTagListConfigurationTest.animationSourceTextSplitsOptionsAsTheEngineDoes` |
| HarmonyOS host `harmony/scripts/unit-test.sh` | 231 / 231 |
| HarmonyOS UI tests `harmony/scripts/ui-test.sh` (emulator `127.0.0.1:5555`, at `00fc149e`) | 15 / 15 |

**Acceptance (pass 60):** conflicts resolved keeping both sides 25 / 25; iOS files and pins untouched 15 / 15; Windows suites run on the merged tree 30 / 30; pins consistent per platform group 10 / 10; pushed with the owner's approval, on PR #42, 20 / 20. **Score 100 / 100** (was 75 before the push and the UI tests).

Notes (no missing points): 60 of the 77 Windows commits fail `scripts/check-commit-message.sh` (no author line or not git cz style), already committed before this session, not rewritten.

## 13. Added 2026-11-27 (macOS session): steps 1 and 2, iOS verification of the head and the CI path

User prompts (verbatim): "拉取远端最新代码，找到本项目最近的一条commit所在分支，切换到最近提交所在分支。阅读分支下，docs 文件夹下的包含 handover 文字的文件夹，遍历文件夹中的所有文件以及子文件夹下的所有文件。阅读交接文档完成交接任务。开始编写代码。" and "阅读docs 文件夹下的包含 todo 文字的文件夹，遍历文件夹中的所有文件以及子文件夹下的所有文件。阅读交接文档完成交接任务。继续编写代码。"

English: pull the newest code, switch to the branch with the newest commit, read the handover folder under `docs/` (every file and subfolder), complete the handover tasks and write code.

Environment: macOS 27, Xcode 27.2, iOS 27.2 simulator `CB9BDA60` (iPhone, this session's own), worktree `/tmp/xpr/cvcm-contrast`.

**Note on an older owner rule:** on 2026-11-26 the owner said the iOS side keeps only a compile check and does not run the suites (integrators test). Section 0 step 1 asks for the suites; this session followed the handover, the newer document.

### Step 1: verify the head

| Check | Commit | Result |
|---|---|---|
| `scripts/unit-tests.sh menu` | `f32ffe6f` | 37 / 37 |
| `scripts/unit-tests.sh swift` | `f32ffe6f` | 23 / 23 |
| `scripts/unit-tests.sh example` | `f32ffe6f` | **240 / 242**: two failures, fixed below |
| `example` and `menu` after the fixes | `09bc2413` (iOS sources equal to `598fdb15` plus the fix) | 243 / 243 and 37 / 37 |
| `scripts/cyl-tabbar-latest-commit.sh --check` | | Newest component commit `973c255a` (`feat/harmony-animated-item-engines`, 2026-11-26 23:27 +13); iOS pins `4d0e00ae`, Windows `b5b36fbf`: **TODO repin** after the tab bar owner announces the flat button batch |
| `scripts/library-warnings.sh` | `b0f153fe` | No warnings |
| `scripts/unit-tests.sh swift` after the fixes (Example-Swift build and tests) | `b0f153fe` | 23 / 23 |
| `scripts/pod-lint.sh lib` | `b0f153fe` | Passed validation |
| SwiftPM build (clean `git archive`, Xcode project removed, `generic/platform=iOS Simulator`) | `b0f153fe` | Build succeeded; 2 warnings from the component: `CYLAnimatedItem/include/module.modulemap` "no rule to process file" (TODO for the tab bar session) |
| React Native example, iOS (`fetch-cyltabbar.sh`, `yarn`, `USE_FRAMEWORKS=static pod install`, Release, simulator) | `00fc149e` | Build succeeded |
| Flutter example, iOS (`flutter build ios --simulator --debug`) | `00fc149e` | Built `Runner.app` |

Fixed in `fix: 🐛 one-character badges stay round, create-item plus icon reaches 3:1`:

| Failure / defect | Cause | Fix |
|---|---|---|
| `CYLAndroidSampleTests.testListContainerFeatures`: badge "热" 18 × 16, expected 16 × 16 | `CYLTag.badgeImageWidth` widened any text whose width plus 2 × 4 pt passed the diameter; one CJK character did, against the method's own documentation | One character always keeps the circle (library) |
| `CYLTagListHeaderRoomTests.testNoFoldTheTitleTakesTheInnerWidth`: fold frame `(0, 0, 0, 0)`, expected none | Test: the header always holds its fold button and hides it when the section does not fold | The test reads a hidden fold button as no fold, as the header room model does |
| Section 5: create cell plus icon about 2.4:1 over black | `tertiaryLabel` | `secondaryLabel` (the title's colour); new test `testTheCreateItemsPlusIconReachesThreeToOneOnTheListBackground` (3:1 in light and dark) |

The component's API comment on `adaptedForContrast` (CYLTabBarController `CYLAnimatedItemView.swift`) still says the plus icon is a `tertiaryLabel`: TODO for the tab bar session.

Also done: PR #40 closed (its screenshots exist since 2026-11-24: `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-27-2-iphone18pro-example-main-tabs.png`);
stale task-log headings in `tag-liquid-glass.md` (now 80 / 100) and `animated-item-migration.md` (engine API, 70 / 100) updated.

**Step 1 status: DONE** for the head before the repin. Repin plan agreed with the Windows session: it sends the component SHA once
the role registry is pushed; macOS repins the 9 iOS pins, verifies, and hands the commit over as a patch; Windows adds its pins with
`--amend` (one commit) and pushes.

### Step 2: CI

- Draft pull request [#42](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/42) `fix/shared-contrast-ios` → `master` (owner's choice, 2026-11-27: a draft PR rather than a trigger change in `ios.yml`). Do not merge.
- Why the iOS jobs stay queued: since about 2026-11-25 07:30 UTC no macOS job has started in this repository **or** in CYLTabBarController, while the Ubuntu jobs finish. The workflow is not the cause; the account's macOS runner allowance (minutes or spending limit) is the likely one. **TODO (owner):** check https://github.com/settings/billing.

**Follow-up (Windows, 2026-11-27):** the Localization check failed on PR #42 after the merge (four Chinese sample titles in the HarmonyOS `CYLTagGlassPage.ets`); fixed with NOLOCALIZE in `598fdb15`, CI Localization and "Unit tests and data check" now pass. The iOS one-character badge rule of `09bc2413` is ported to Android (`CYLTag.badgeImageWidth`) and HarmonyOS (`CYLTag.badgeTextKeepsCircle`, used by `badgeImage`), with tests (Android `CYLTagIosParityTest` 14 / 14, HarmonyOS host 231 / 231). The mini program draws no badge image, nothing to port. Component repin: waiting for the CYLTabBarController role registry, then all pins in one commit with the Mac session.

**Follow-up 2 (Windows, 2026-11-27):**

- iOS at `b0f153fe` (Mac session): menu 37 / 37, example 243 / 243, swift 23 / 23, no library warnings, `pod lib lint` passed, SwiftPM build succeeded (2 warnings from the component's `CYLAnimatedItem/include/module.modulemap`, tab bar repository).
- PR #41 closed as section 10 says (branch kept). PR #40 is left to the Mac session (it needs the iOS screenshot check).
- Section 5 "the selected Lottie tag shows the house": covered on the Windows platforms. Android `CYLTagButton` and HarmonyOS `CYLTagAnimatedIcon` set `showsLastFrameWhenSelected`; the mini program tag lets the item drive playback, and the item's default already rests a selected item on its last frame. Not checked on screen.
- Section 5 "Increase Contrast and Reduce Motion not ported to HarmonyOS / mini program": the HarmonyOS and mini program items have no such options, so this is component work. It is queued with the CYLTabBarController Windows session (default-off options in the item, then the tag turns them on after the repin).
- Repin plan: one commit for all pins. The CYLTabBarController session sends the role-registry SHA; the Mac session repins and verifies iOS and sends the commit as a patch; Windows applies it, adds the Windows pins with `--amend`, runs the Windows suites and pushes.

## 14. Added 2026-11-27 (macOS session): all-platform interface score, plan, repin to `dd691795`

User prompt (verbatim): "continue TODO (missing points): advisor opus advisor点评目前全平台接口实现得分 以及下一步计划与建议。并立即让默认模型sonnet按照建议去实现。将得分优化到100转发合适任务给其他session 直接使用本机环境进行测试，iOS在macos机器，其余在windows机器。转发任务给相应session无需等待ci结果。集成方自己测试，只保留编译检查，不跑上面这完整套件"

English: continue the TODO (missing points). The advisor (Opus) scores the all-platform interface implementation and gives the next plan; the default model (Sonnet) implements it at once, toward 100; forward suitable tasks to the other sessions, which test on their own machines (iOS on macOS, the rest on Windows), without waiting for CI. Integrators test; **iOS keeps a compile check only and does not run the full suites** (this answers the note in section 13: from now on `scripts/library-warnings.sh` + `xcodebuild build-for-testing`, plus `pod lib lint` and SwiftPM when pins or the podspec change).

### Score: all-platform interface implementation (advisor rubric, a judgement from a read-only audit of `d22f3a93`, not a measurement)

| Area | Weight | Score | Missing points (TODO) |
|---|---|---|---|
| Colour roles and the contrast rule on Android, HarmonyOS, mini program, RN, Flutter | 25 | 15 | Android built-in icon colour (SF Symbol star dark on dark glass); HarmonyOS delete / cross / editing roles and the disabled built-in; the flat-fill rule of `dd691795` on every platform |
| Behaviour parity | 20 | 12 | Selected animation rests on the last frame: Android and HarmonyOS done, mini program not found; callout below the header on Android, HarmonyOS, mini program not verified. One-character badge: done on iOS, Android, HarmonyOS (the mini program draws no badge image) |
| Accessibility options | 10 | 4 | Increase Contrast and Reduce Motion: Android has them; HarmonyOS and mini program do not; mini program stack-inherited level |
| One component SHA everywhere | 15 | 5 | iOS `4d0e00ae`, Windows `b5b36fbf`; target `dd691795` (in progress) |
| iOS reference complete | 10 | 6 | `scripts/swift-api-check.sh` reports the migration's API changes against a stale baseline (regenerate, list in `Swift-Migration.md`); owner decisions 8 and 10 |
| Parity documents current | 10 | 6 | Header divider TODO entry stale; Liquid Glass notifications with hash and API names not recorded (sent in this step) |
| Compiles on every platform | 10 | 9 | Windows compile at the new pin |
| **Total** | 100 | **57** | About 15 to 20 points depend on owner decisions (section 6: #4 Android floor, #7 header spacing, #8 badge and FlatDesign, #10 `CYLIconContrast` alias); code alone does not reach 100 |

Audit facts: RN (`CylTagListBridge.swift`) and Flutter (`CylTagListPlugin.swift`) iOS pass the whole configuration dictionary to the core parser, so new keys are not dropped. Header title, More, Clear and fold chevron all resolve through `resolvedTintColor` (Clear inherits the title's colour): the section 5 row "header controls outside the rule" is covered by design (opaque band, `CYLTagListTintTests`). `CYLIconContrast` remains only in historical comments.

### Plan

| Who | Task | Status |
|---|---|---|
| macOS | Repin the 9 iOS files to `dd691795`, compile check, hand the commit to Windows as a patch | TODO |
| macOS | Regenerate `scripts/swift-api-baseline.json`, list the API changes in `Swift-Migration.md` | TODO |
| Windows | Rows 1 to 3, the header divider check, re-vendoring at `dd691795`, one pin commit with iOS | Forwarded |
| Tab bar session | `adaptedForContrast` comment still says `tertiaryLabel`; `module.modulemap` SwiftPM warning; dead GIF branch | Forwarded |
| CYLTableViewPlaceHolder session | 8 pt dot badge fixture in its example | Forwarded |
| Owner | Decisions #4, #7, #8, #10 | Asked |

### Owner's decisions (2026-11-27, answers to section 6)

| # | Decision | Owner's answer | Who does it |
|---|---|---|---|
| 7 | One header spacing value | **8 logical units (16 rpx)**. Already met: the header-room spacing is iOS `CYLTagListHeaderRoom.spacing` 8 pt, Android 8 dp, HarmonyOS `HEADER_ITEM_SPACING` 8 vp, mini program `HEADER_ITEM_SPACING` 8 px (= 16 rpx at the 375 design width; kept in px because the room model measures text in px). The "6 vp / 12 px" in section 5 was stale (6 is `FOLD_CONTENT_MARGIN`, iOS `foldMargin` 6) | None (verified by Windows) |
| 10 | `CYLIconContrast` deprecated alias | **Document the break** (no forwarder): `Swift-Migration.md` step 13 | macOS (done) |
| 4 | Android floor | **Raise to 0.44** (the brightest spot of the board glass), so top-row tags reach 4.5:1 | Windows |
| 8 | Badge and FlatDesign contrast | **Leave outside** the rule (explicit colours stay; documented) | Docs only |

Decisions 1 (merge order of #31 to #39, #38), 2 (darkening rule or accent colour), 3 (disabled minimum contrast), 5 (glass tint on the other platforms), 6 (tint specification change) and 9 (release) remain open.

### Progress

- Forwarded (2026-11-27): Windows (rows 1 to 3, header divider check, decisions #7 and #4, the iOS API names: Liquid Glass notification); tab bar session (three component items: done in CYLTabBarController `97d98842`: `adaptedForContrast` comment, `module.modulemap` excluded from SwiftPM sources, dead GIF branch removed; Framework 404 tests, 0 failures); CYLTableViewPlaceHolder session (8 pt dot fixture, after the repin SHA).
- Repin: compile check passed at CYLTabBarController `5167f13c` (`library-warnings` none; `build-for-testing` of the menu, Example and Example-Swift schemes; `pod lib lint`; SwiftPM). Held until the tab bar pin is frozen (one more Android fix after `97d98842`), then relabelled and handed to Windows as one pin commit.

### Re-score after the Windows check (2026-11-27)

| Area | Before | Now | Why |
|---|---|---|---|
| Behaviour parity | 12 | 16 / 20 | Mini program already rests a selected animation on its last frame; callout below the header unit-tested on Android, HarmonyOS, mini program (not seen on screen: 4 points) |
| Parity documents current | 6 | 8 / 10 | Header divider on the column edges on all four platforms (`issue-progress.md` updated); header spacing entry corrected; Liquid Glass API names sent to Windows (record of the other sessions still missing) |
| **Total** | 57 | **63 / 100** | Open: colour roles on Windows platforms, accessibility options, the one-SHA repin (frozen SHA pending), Swift API baseline at the repin |

## 15. Added 2026-11-30 (Windows session): flat-fill rule on HarmonyOS, Android tint check

Prompts (verbatim): "continue"; "修复ci错误"; "检查本地uncommitted code ，结合上下文继续完成，并整合进正在完成的任务中 提交到本分支。"
English: continue; fix the CI errors; check the local uncommitted code, finish it from the context, fold it into the current task and commit it to this branch.

- Repin: other sessions had already moved the pins to CYLTabBarController `e7bb672e`; this session's unpushed repin was dropped (kept in a local stash).
- HarmonyOS: `fd5b804a` (delete indicator, editing icons, inline fold cell) and its follow-up (tag title and icon) pass the drawn flat fill to the component's contrast rule. Host tests 245/245.
- Android: no code change. `CYLTagOriginalImageTintTest` (2/2) shows an original image and a badge image stay unfiltered at night although the component now tints one-colour static images.
- CI: no failing check on PR #42 at `fd5b804a`. The failures of 2026-11-28 are on commits the head contains. The workflows seen on the PR (iOS, Localization, Mini Program) include no Android or HarmonyOS test.
- Task score: 80 / 100. The section 14 interface score (63 / 100) was not re-scored.
- Reported by the macOS session (2026-11-30, not verified): it merges the open pull requests into `feat/harmony` (#32) on the owner's order.

TODO:

- HarmonyOS emulator check in dark mode, including the pressed inline fold cell (no test covers its pressed fill).
- Repin to a commit with the contrast rounding fix (`6feb1e87`, reported by the CYLTabBarController session), then drop the 0.01 slack in `aDarkFlatFillLiftsTheIndicatorColorsAndALightOneKeepsThem` and run it. All pins move in one commit; the iOS part needs macOS.
- Owner decisions: Android glass floor (0.37 or 0.44); pins moved in more than one commit.

## 16. Added 2026-11-30 (macOS session): one pull request, start from `feat/harmony`

- **Start here now:** branch `feat/harmony`, pull request [#32](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/32),
  the only open one. By the owner's order every open pull request was merged into it (`28e2df97`). `fix/shared-contrast-ios`
  and #42 are no longer the integration head; sections above that say so are history. No branch was deleted.
- **Settled:** decision 1 of section 6 (the merge order of #31 to #39, and whether the breaking #38 merges). #38 is in:
  the duplicate tag containers are removed. #34 and #35 are recorded as history only, superseded by newer work.
- **Not merged:** `feat/glass-backdrop` (it has no pull request). Nothing is merged into `master`.
- **Checked and not checked:** see the DONE entry of 2026-11-30 in `docs/issue-progress.md`. The unit test suites run in
  CI on #32; their result was not known when this section was written.

## 17. Added 2026-11-30 (macOS session): is `feat/harmony` ready to merge into `master`?

| Item | Value |
|:---|:---|
| Assessed head | `cad5fc41` (PR [#32](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/32)), 2026-11-30 12:20 NZDT |
| **Verdict** | **Not ready to merge** |
| **Score** | **37 / 100** with full CYLBadge adoption in scope; **39 / 100** if the repin means moving pins only (17.4) |
| Pass bar (proposed, needs the owner's approval) | every gate in 17.1 passes **and** the score is at least 85 |
| Release (tag, registries) | Not ready, scored separately in 17.7 |

The iOS result of the merged tree is **unknown**, not failing: no iOS CI run on `feat/harmony` since the merge `28e2df97`
has run to completion.

### 17.1 Gates (one failed gate means not ready, whatever the score)

| Gate | Passes when | Today |
|:---|:---|:---|
| G1 iOS CI | The iOS workflow is green on the final head, and `pod lib lint`, library build and analyze, and the four unit test suites ran their steps and passed | **Not met (unknown).** Runs for `28e2df97`, `af5260b8`, `45e97148`, `4221853e` and `2ab9df3d` were cancelled; the run for `cad5fc41` was pending |
| G2 No conflict markers | The tree has none **and** a CI check fails on them | **Not met.** None at `cad5fc41`; `45e97148`, `4221853e` and `2ab9df3d` had them in `docs/issue-progress.md` on the remote. No workflow or shell script checking for them was found |
| G3 Every platform on one head | iOS, Android, HarmonyOS, Mini Program, Flutter and React Native each build and pass their tests on the same commit, with who ran them | **Not met** (17.5) |
| G4 Owner decisions recorded | D1 to D3 below are answered | **Not met** |
| G5 Mergeable | No merge conflict with `master` | Met: 0 commits behind `master`, 0 conflicts |

Owner decisions:

- **D1. Breaking change.** #38 removed the duplicate tag containers. Confirm it, and decide the version number and migration note.
- **D2. Header lines on iOS.** Since `45e97148` section headers wrap by default on Android, HarmonyOS and the Mini Program.
  iOS still defaults to one line.
- **D3. What "repin cylbadge" covers.** The Windows log entry reads it as moving the pins only. The Mac log entry requires every
  badge to be drawn by CYLBadge, with the old code deleted. The owner has not settled this in this repository's records.

Section 6: decision 1 is settled (section 16) and decision 9 is covered in 17.7. The others were not re-checked here.

### 17.2 Acceptance criteria

| ID | Criterion | How to check | Today |
|:---|:---|:---|:---|
| A1 | iOS CI green on the final head with the test steps executed | `gh run view <id>`; each unit test job shows its test step as run, not skipped | Unknown |
| A2 | Every pin of CYLTabBarController in the repository names one commit | `git grep` for the old and new commit IDs, scripts and `VENDORED.md` files included | Not met: one pin left |
| A3 | The pinned commit stays reachable after upstream branches are deleted | It is on the upstream default branch or under a tag | Not met |
| A4 | Every badge is drawn by the platform's CYLBadge component, or the exception is recorded as a CYLBadge gap the owner accepted (only if D3 is "adopt") | Search for self-drawn dot and number views, layers and badge images | Not met |
| A5 | Badge screenshots per platform, light and dark, left-to-right and right-to-left: dot, number, long text, tag with and without an icon | Images in `docs/assets/` with environment labels | Not met |
| A6 | All platforms build and test on the final head | Table 17.5 has no "not run" or "older commit" | Not met |
| A7 | CI fails on conflict markers | A test commit with a marker turns the check red | Not met |
| A8 | The README and migration notes match the public API after #38 | No removed type is described as available | Not met: `README.md` still describes `CYLTagView` |
| A9 | `master` requires the CI checks before a merge | Branch protection or a ruleset on `master` | Not met: `master` has none, and #32 shows `CLEAN` |
| A10 | D1 to D3 recorded in `docs/` | The decisions are written with their date | Not met |

### 17.3 Scoring standard

| Category | Points | Items (points) | Score |
|:---|:---:|:---|:---:|
| C1 CI on the head | 25 | iOS workflow green with tests run (18); Localization (3); Mini Program (4) | 7: Localization 3, Mini Program 4, iOS 0 |
| C2 Dependency pins | 15 | one commit everywhere (9); durable upstream reference (4); contains the upstream fixes this repository needs (2) | 8: one stale pin; unmerged branch; contrast fix missing |
| C3 CYLBadge drawing | 20 | iOS (8); Android (4); HarmonyOS (4); Mini Program (3); Flutter and React Native badge keys (1) | 6: iOS 6, others 0 |
| C4 Platform evidence outside CI | 15 | Android (4); HarmonyOS (4); Flutter (3); React Native (3); same header default on every platform (1) | 5: Android 3, HarmonyOS 2 |
| C5 Documents and evidence | 10 | badge screenshots (4); breaking-change notes and accurate README (3); handover and task log current (3) | 3 |
| C6 Repository hygiene | 15 | merges cleanly (5); no markers at the head (3); CI guard against markers (3); required checks on `master` (4) | 8 |
| **Total** | **100** | | **37** |

If D3 is "pins only", C3 is left out and the score is 31 of 80 points, **39 / 100**. The verdict is the same either way.
A result that was only reported by another session gets part of its points until CI or this session repeats it.

### 17.4 CYLBadge repin

#### Pins

| Finding | Evidence |
|:---|:---|
| iOS pods, Swift package, Flutter and React Native iOS, Android and the Mini Program name `e7bb672e`; the Podfiles pin `CYLDeallocBlockExecutor` at `4276a6da` | `Podfile`, `Example/Podfile`, `Example-Swift/Podfile`, `Package.swift`, `android/merged/gradle.properties`, `fetch-cyltabbar` scripts |
| The vendored HarmonyOS modules (`cylbadge`, `cylutils`, the animated item modules) record `e7bb672e` | `harmony/*/VENDORED.md` |
| **Left behind:** the React Native OpenHarmony example still pins `19cbf801`. It also builds the shared `harmony/cylanimateditem`, which now needs `cylbadge` and `cylutils`, so it may not build (not tried) | `react-native/react-native-cyl-tag-list/harmony-example/scripts/setup.sh`; `docs/android.md` also names `19cbf801` |
| `Example/Podfile` also names `167d6f4b`: that is CYLSearchViewController, not CYLTabBarController | `CYL_SEARCH` in `Example/Podfile` |
| The pin is 15 commits behind the head of its own branch, `feat/harmony-animated-item-engines`. Those commits include `6feb1e87` (lifted contrast colour still meets the floor after rounding) | GitHub compare. The HarmonyOS dark-fill test allows 0.01 below 3:1 because of this; remove that allowance with the next repin |
| The newest component commit over all branches was `8753fb3b`, 32 commits ahead of the pin (a moving value) | `scripts/cyl-tabbar-latest-commit.sh` on 2026-11-30. The CI step for it is `continue-on-error`, so it only warns |
| The pin is not on upstream `master` (2190 commits ahead of it); it is on the branch of the open, unmerged upstream PR [#824](https://github.com/ChenYilong/CYLTabBarController/pull/824). Whether an upstream tag contains it was not checked | GitHub compare and PR view |
| In the commits after the pin up to that branch head, the changed files with "badge" in their path are one example controller and two documents | GitHub compare file list (path match only; it does not prove that no badge behaviour changed) |

#### Drawing, per platform (from reading and searching the code; no badge was rendered in this assessment)

| Platform | State | What is left |
|:---|:---|:---|
| iOS | **Partly adopted.** The item keys `badgeValue` and `badgeAttributes` are drawn by `CYLAnimatedItemView` (CYLBadge); `CYLTagButton.badgeRoom` measures a real badge to keep the title clear | A second path remains: `CYLTag.badgeText` is rendered into the tag's icon by `badgeDotImage` / `badgeImage` (`CYLTag.swift`, `menuImageForItem`). They are public API, used by `Example/CYLMenuExample/CYLTagCloudSample.swift` and tests. Deleting them is not enough: this path shows a badge **as** the icon when a tag has none, while CYLBadge is anchored on an icon |
| Android | **Not adopted.** `CYLTagButton` draws its own `badgeLabel` (`TextView` with a `GradientDrawable`), and `CYLTag` draws `CYLBadgeDrawable` bitmaps. The base class's `badgeValue` from `:cylbadge` is not used; the tag's property is named `tagBadgeValue` to avoid it | Draw both through `:cylbadge` |
| HarmonyOS | **Not adopted.** `cylbadge` is vendored and `cylanimateditem` imports it, but no source in `harmony/classifymenu` imports it. The tag has its own `badgeLabel` part and `CYLTag.badgeImage` pixel maps | Draw both through `cylbadge` |
| Mini Program | **Not adopted.** The `cyl-badge` component is vendored, but `cyl-tag-button` draws `<text class="cyl-badge">` and does not list the component in `usingComponents` | Use the component |
| Flutter, React Native | **Missing.** No badge option in either package's sources | Add the item keys `badgeValue` and `badgeAttributes` and pass them to the native views |

CYLBadge gaps: the dependency's `docs/Animated-Item-Badge-CrossPlatform.md` records four gaps reported by other
repositories (fixed or minimum size, per-edge insets, attributed text style, VoiceOver wording) and a fix design. They
were not checked against this repository's badges. "Badge as the whole icon" is a further candidate gap from the iOS row.
No record of this repository's badge effects that CYLBadge cannot draw was found in `docs/`, although the repin task asks
for one.

No badge screenshot is in `docs/assets/` for any platform.

### 17.5 Evidence per platform

| Platform | Result | Commit | Who | Counts for G3 |
|:---|:---|:---|:---|:---:|
| Localization | CI passed; local check 0 problems | `cad5fc41` | CI; this session | Yes |
| Public API comments | local check OK | `cad5fc41` | this session | Yes |
| Mini Program | CI passed; `npm test` 337 / 337 | `cad5fc41` | CI; this session | Yes (not run in WeChat DevTools) |
| iOS | library build and analyze 0 warnings; `build-for-testing` of three workspaces; **no test run** | `317247e1` (older) | this session | No |
| Android | library tests 295 / 295 | run just before committing `cad5fc41` | Windows session, not rerun | Partly |
| HarmonyOS | host tests 245 / 245 | `28e2df97` plus the header change | Windows session, not rerun | No (older); no device run |
| Flutter | not built or tested | none | none | No |
| React Native | not built or tested | none | none | No |

The last green iOS CI run seen is `fd5b804a` on the former branch `fix/shared-contrast-ios`; it does not cover the merge.

### 17.6 Why iOS CI does not finish, and the fix

- `feat/harmony` is not among the push branches of `.github/workflows/ios.yml`, so its runs are `pull_request` runs. The
  concurrency group is one per pull request, with `cancel-in-progress: false`.
- The old run [`46316663070`](https://github.com/ChenYilong/CollectionViewClassifyMenu/actions/runs/46316663070)
  (`432d4fce`) still holds that group, with macOS jobs waiting. Each new push replaces the one pending run, so the pending
  run is cancelled. Five runs ended that way. The push of this section also replaces the pending run for `cad5fc41`.
- [`46319076945`](https://github.com/ChenYilong/CollectionViewClassifyMenu/actions/runs/46319076945) belongs to the closed
  #42. It is in another group and only takes macOS runner capacity.
- **Fix, with the owner's approval:** cancel both runs, then do not push to `feat/harmony` until one run finishes.
- The `Changes` job compares the whole pull request with its base, so a docs-only last commit on #32 still runs the tests.
  A job can report success with its steps skipped (docs-only pull requests), so check the steps, not only the colour.

### 17.7 Release readiness (not required for the merge, blocks a release)

- `CYLBadge`, `CYLAnimatedItem`, `CYLUtils` and `CollectionViewClassifyMenu` were not found on the CocoaPods trunk
  (queried 2026-11-30). The podspec depends on `CYLAnimatedItem`, so it cannot be published to the trunk as it is.
- The podspec says version `0.1.0` with a git tag source; the remote has no such tag (only an archive tag).
- `Package.swift` depends on a revision. By Swift Package Manager's rules a client that requires this package by version
  cannot resolve it (not tested here).
- npm, pub, Maven and ohpm publishing were not checked.

### 17.8 Gaps and fixes

| # | Gap | Priority | Suggested fix |
|:---|:---|:---:|:---|
| M1 | No iOS test result for the merged tree | P0 | 17.6, then fix any failure |
| M2 | No guard against conflict markers | P0 | A step in the Ubuntu `Changes` job: fail when `git grep -nE '^(<{7}\|>{7}\|\|{7}) '` finds a line |
| M3 | D1 to D3 open | P0 | Owner answers; record them in `docs/` |
| M4 | Platforms without evidence on one head | P0 | Run all suites on a frozen commit |
| M5 | `README.md` describes the removed `CYLTagView`; no migration note for #38 was found | P1 | Rewrite that paragraph for `CYLTagListView`; add a migration table (old type, new type) |
| M6 | iOS keeps the badge image path | P1 if D3 is "adopt" | Decide the badge-without-icon case (CYLBadge gap or a placeholder anchor), deprecate or delete the image API, migrate the sample and tests |
| M7 | Android, HarmonyOS, Mini Program draw badges themselves | P1 if D3 is "adopt" | Failing test first, then the CYLBadge component, then delete the old code |
| M8 | Flutter and React Native have no badge keys | P2 | Add the two keys with tests |
| M9 | Stale React Native OpenHarmony pin | P1 | Repin `setup.sh`, copy the files it needs, build it, update `docs/android.md` |
| M10 | Pin behind its branch and on an unmerged upstream PR | P1 | Repin every platform in one commit to an owner-chosen commit that has `6feb1e87`; ask upstream to merge #824 or tag the commit; remove the 0.01 test allowance |
| M11 | No badge screenshots | P1 | A5 |
| M12 | `master` has no required checks | P1 | Require Localization, Mini Program and the iOS jobs |

### 17.9 Steps, in order

Time estimates are rough and assume macOS runners are available.

| Step | Action | Owner | Done when | Estimate |
|:---:|:---|:---|:---|:---|
| 1 | Approve cancelling runs `46316663070` and `46319076945`; announce a push pause on `feat/harmony` | Owner, then Mac | Both runs cancelled; the newest head's iOS run has jobs starting | 5 min of work |
| 2 | Let that run finish; fix failures in the core, one batch per push | Mac | A1 | Unknown: depends on the runner queue and the failures |
| 3 | Add the conflict marker check to CI and prove it fails on a marker | Mac or Win | A7 | 30 min |
| 4 | Answer D1, D2 and D3 | Owner | A10 | 15 min |
| 5 | Apply D2 (iOS header default, tests, docs) and D1 (migration table, fix `README.md`, version note) | Mac | A8; the same header default everywhere, or the difference documented | 1 to 2 h |
| 6 | Choose the new CYLTabBarController commit; repin every platform in one commit, `setup.sh` included; remove the 0.01 allowance | Owner (choice), Mac and Win | A2; builds pass | Half a day |
| 7 | Put the pinned commit on a durable upstream reference (merge of #824 or a tag) | CYLTabBarController owner | A3 | Not in this repository's control |
| 8 | If D3 is "adopt": record the badge effects CYLBadge cannot draw, starting with the badge without an icon, and get them decided | Mac and Win, owner | Gap list accepted | 1 to 2 h |
| 9 | iOS: remove the badge image path; migrate the sample and tests | Mac | A4 for iOS | Half a day |
| 10 | Android, HarmonyOS and Mini Program: draw tag badges with their CYLBadge component; delete the old code | Win | A4 for these platforms | 1 to 2 days |
| 11 | Flutter and React Native: add `badgeValue` and `badgeAttributes`; build both examples | Win (Android), Mac (iOS) | Keys work on both systems | 1 day |
| 12 | Take the badge screenshots on every platform, with environment labels | Mac and Win | A5 | Half a day |
| 13 | Freeze a commit and run every platform's build and tests on it; fill table 17.5 | Mac and Win | A6, G3 | Half a day |
| 14 | Require the CI checks on `master` | Owner | A9 | 10 min |
| 15 | Score again with 17.3; with every gate passed and at least 85, ask the owner to merge #32 | Mac | Owner's explicit approval; no session merges on its own | 30 min |
| 16 | Release, separately: publish or replace the unpublished dependencies, replace the revision dependency, tag `0.1.0` or the chosen version | Owner and Mac | 17.7 cleared | Depends on upstream publishing |

If D3 is "pins only", skip steps 8 to 10 (and decide whether step 11 stays as a parity task).

### 17.10 Interim score at `896a2f78` (2026-11-30, macOS session). Not a frozen commit

Same standard as 17.3. This is **not** the final score: the Windows session still has work to push, and the iOS run of
this head had not finished when this was written.

#### Owner decisions (answered by the owner on 2026-11-30)

| Decision | Answer |
|:---|:---|
| D1 | Keep the breaking removal of the old tag controls (#38), with [migration notes](../../migration-single-tag-list.md). |
| D2 | iOS section headers wrap by default, as the other platforms do. |
| D3 | Every badge is drawn by the platform's CYLBadge component. |
| Pin | Repin to `a5cba35c` and tag it upstream: tag `cvcm-pin-20261130` pushed to CYLTabBarController. |
| `master` | Require 8 checks: ruleset `28363762` (required status checks only; repository admins can bypass). |
| First version | Stays `0.1.0`. No tag or release was made. |
| Pin (2026-11-30) | The owner said "现在换": every pin moved from `8ef055f0` to `e4647950` (`d4816d75`). No upstream tag for it yet: creating one waits for the owner. |
| Pin (2026-12-01) | The pin stays at `e4647950`; the React Native Android crash on the Liquid Glass switch is a **known defect**. Not fixed at that commit. The local upstream fix `90e0da22` is not pushed or pinned; no new tag. |

#### Score

| Category | Before | Now | Evidence | Still missing (owner) |
|:---|:---:|:---:|:---|:---|
| C1 CI on the head (25) | 7 | 7 | Localization and Mini Program passed on `896a2f78`. The whole iOS workflow passed on the older `d2250cde`, which does not count for the head. | iOS green on the final head (Mac) |
| C2 Pins (15) | 8 | 14 | `a5cba35c` in the Podfiles, `Package.swift`, scripts, Gradle and vendored copies; upstream tag; contains the contrast fix `6feb1e87`. | `react-native/.../harmony-example/scripts/setup.sh` still at `19cbf801` (Windows) |
| C3 CYLBadge drawing (20) | 6 | 13 | iOS 8: tag list and classify menu, no badge image API left. Android 2, HarmonyOS 2, Mini Program 1: reported by the Windows session, not repeated here. | Android classify menu badge, HarmonyOS and Mini Program list badges and `badgeText`; Flutter and React Native builds with badge keys |
| C4 Evidence outside CI (15) | 5 | 6 | Earlier Android 3 and HarmonyOS 2 (older commits); iOS header default now matches the other platforms (1). | Android and HarmonyOS on the frozen head, Flutter, React Native (Windows, Mac for iOS) |
| C5 Documents (10) | 3 | 7 | [Migration notes](../../migration-single-tag-list.md) and README (3), task log and this section (3), iOS before and after badge image (1 of 4). | Badge matrix: light and dark, both directions, dot, number, long text, with and without an icon, per platform |
| C6 Hygiene (15) | 8 | 15 | PR #32 mergeable, no conflict markers, CI marker guard, required checks on `master`. | |
| **Total (100)** | **37** | **62** | | |

Gates: G2 and G4 pass. G1 (iOS CI on the head) and G3 (all platforms on one head) are open. G5 (no merge conflict) passes.
**Verdict: not ready to merge** (the bar is every gate and at least 85).

#### Found and fixed since the first assessment

- Since the badge image removal, `CYLClassifyMenuViewController` showed no badge. Fixed with failing tests first.
- The launch artwork was first put into the core's asset catalog and so shipped in the library bundle. Moved out.
- A launch asset catalog in the root project broke the menu unit tests (CI run of `630058d7` failed there). The demo now
  ships one PNG; menu tests 37 / 37.
- Local iOS results on the new pin (Xcode 27.2, iOS 27.2 simulator): library 0 warnings, swift 23 / 23, example
  256 / 256, `pod lib lint` passed, menu 37 / 37 after the last fix.

### 17.11 Example builds on the repinned head (2026-11-30, macOS session, `c3cc304c`)

| Check | Result |
|:---|:---|
| HarmonyOS, `harmony/scripts/build.sh` on the Mac (DevEco Studio) | Built `classifymenu.har` and the unsigned HAP; no tracked file changed. Compile only: no install, no UI test. |
| Flutter example, iOS, as committed | **`pod install` failed**: `CYLAnimatedItem/Core` needs `CYLBadge`, which is not on the trunk. The old pin `e7bb672e` needed it too, so the gap is older than the repin. |
| Flutter example, iOS, with `CYLUtils` and `CYLBadge` declared | Built `Runner.app`. Launch screen: the 2016 artwork centred on its background colour. The first screen opened on the iOS 27.2 simulator. Its first screen shows no tag with a badge, so the badge is not verified here. |
| React Native example, iOS (Release), pin `a5cba35c`, with the two pods | **Build failed**: `CYLAnimatedItem-Swift.h: cannot find protocol declaration for 'CYLBadgeHosting'`. |
| The same, trial with CYLTabBarController `ea33be8d` (not committed) | Build succeeded and the app opened. The fix is upstream `a2bb8681`, newer than the pin. Launch screen: shown correctly (screen recording) after re-signing the app ad hoc and installing it again. The build made with `CODE_SIGNING_ALLOWED=NO` showed only black before the app appeared, in screenshots and in a recording. |

`ea33be8d` also changes the Android, HarmonyOS and mini program sources of the component, so moving the pin means
syncing the vendored copies and verifying those platforms again. Moving the pin needs the owner's approval: the earlier
approval covered `a5cba35c` and the tag `cvcm-pin-20261130` only.

Observed on the React Native first screen, not examined further: the bottom controls below `Loop` are partly behind the
floating tab bar.

Also in this commit series: the README install snippet now lists `CYLUtils` and `CYLBadge`.

Open question for the owner (does not change the score by itself): on a tag with an icon, a `99+` or long text badge
covers most of the icon ([iOS badge matrix](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-badge-matrix.png)). Keep the badge on the icon, or move it
to the tag's trailing edge?

### 17.12 Second repin: `8ef055f0` (2026-11-30, macOS session, `44763412`)

The owner approved the repin to `8ef055f0` with the new upstream tag `cvcm-pin-20261130-2`, and decided to keep the
badge on the icon. The four component podspecs are the same as at `a5cba35c`.

| Check on `44763412` (local, Mac) | Result |
|:---|:---|
| Library warnings, `pod lib lint` | 0 warnings, passed |
| iOS unit tests | menu 37 / 37, swift 23 / 23, example 257 / 257 |
| Mini program `npm test`, vendored copies, core images, API tables | 340 / 340, all checks pass |
| HarmonyOS `harmony/scripts/build.sh` | Built (compile only) |
| React Native example, iOS Release | Built and opened |
| Flutter example, iOS debug | Built and opened |

![React Native and Flutter on 8ef055f0](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-rn-flutter-pin-8ef055f0.png)

Open: on the React Native first screen the `Play all` button is behind the floating tab bar (not examined further).

CI of the older head `c3cc304c` (run 46342954234): the whole iOS workflow passed. It is not the final head.
The Windows session's results on `c3cc304c` (older pin; its tree also had an unpushed HarmonyOS icon), reported by it:
mini program 340 / 340; Android library 301 / 301, publish and `check_build_repo.py` 0 problems, merged example built;
HarmonyOS host tests 246 / 246, UI tests 15 / 15 on an emulator; Flutter Android built after `flutter clean`. Not run:
React Native Android and OpenHarmony, Flutter integration test.

### 17.13 Interim score after the second repin (2026-11-30, macOS session). Not a frozen commit

Same standard as 17.3. The library sources of Android, HarmonyOS and the mini program are the same as at `34b6cd45`.
After it came badges in the Flutter and React Native examples (`main.dart` and `TagListPage.tsx`, which their Android
builds compile too, so those builds need a new check), README fixes, one upstream test file and documents.

| Category | 17.10 | Now | Why it changed |
|:---|:---:|:---:|:---|
| C1 CI on the head (25) | 7 | 7 | Localization 3 and Mini Program 4. iOS 0 until the run of the final head passes (the whole iOS workflow passed on the older `c3cc304c`). |
| C2 Pins (15) | 14 | 14 | `8ef055f0` under the tag `cvcm-pin-20261130-2`. The React Native OpenHarmony `setup.sh` still pins `19cbf801`. |
| C3 CYLBadge drawing (20) | 13 | 14 | Badge keys from Flutter and React Native reach CYLBadge on iOS: [dot, 8, NEW in #007AFF](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/ios-rn-flutter-badges.png). |
| C4 Evidence outside CI (15) | 6 | 10 | Android 3 and HarmonyOS 3: Windows session on `34b6cd45`, reported, HarmonyOS also compiled on the Mac. Flutter 2: iOS built and opened here, Android build reported, integration test not run. React Native 1: iOS only. Header default 1. |
| C5 Documents (10) | 7 | 7 | Badge screenshots 1 of 4: scored per platform, and both images (the matrix, React Native and Flutter) are iOS. Migration notes and README 3, task log and handover 3. |
| C6 Hygiene (15) | 15 | 15 | |
| **Total (100)** | **62** | **67** | |

Gates: G1 (iOS CI on the final head) and G3 (every platform on one head) are open. **Verdict: not ready to merge.**

| Missing point | Gap | Owner |
|:---|:---|:---|
| C1, 18 | iOS workflow green on the final head | Mac: wait for the run |
| C3, 6 | Android classify menu badge; HarmonyOS and mini program per-item badges and `badgeText` | Windows |
| C4, 5 | React Native Android and OpenHarmony; Flutter integration test; results repeated by CI or a second session | Windows |
| C5, 3 | Android, HarmonyOS and mini program badge screenshots (light and dark, both directions) | Windows |
| C2, 1 | React Native OpenHarmony `setup.sh` pin | Windows (waits for its user's decision) |

Found and fixed after the second repin:

- The README install snippet still failed after `CYLUtils` and `CYLBadge` were added: `CYLUtils` also needs
  `CYLDeallocBlockExecutor`. Copied as it is now, the snippet passes `pod install` (5 pods) in an empty project
  (`integrate_targets => false`: dependency resolution and download, not an app build).
- SwiftPM: `xcodebuild -scheme CollectionViewClassifyMenu` for the iOS Simulator succeeded on a copy without the Xcode
  project (`34b6cd45`).
- The vendored `cylanimateditem` lacked the upstream badge anchor test; added, 3 / 3. The whole folder: 145 of 146
  tests pass; the one failure, `CYLAnimatedItemSVGADecoder.test.mjs`, reads a file by the upstream repository's folder
  layout, which is not next to this checkout. The test file was last changed on 2026-11-24, before both repins; it was
  not run before them here.

The `Play all` button seen behind the floating tab bar on the React Native iOS first screen: the page is a
`ScrollView` with 120 points of bottom padding, so by the code it scrolls clear of the bar. Not scrolled in a test.

The iOS workflow's code filter compares the whole pull request, so a documents-only commit runs every test job again.
The final score therefore goes into the description of PR #32, without a new commit.

`CYLDeallocBlockExecutor` `4276a6da`, which the install snippet names, is on that repository's `master`.

### 17.14 Owner decisions of 2026-11-30 (evening): a new gate and a larger scope

| Question | Owner's answer | Effect |
|:---|:---|:---|
| The HarmonyOS build of the Flutter example still shows a Material bottom bar (`flutter_cyltabbar` has no HarmonyOS platform) | "不允许例外" (no exception) | New gate **G6**: every example uses CYLTabBarController's tab bar, HarmonyOS Flutter included. Owner of the plugin support: CYLTabBarController; of the example here: the Windows session. |
| Liquid Glass for the Flutter Android example (tag list and CYLTabBar, real blur), raised in the Windows session | "放进 PR #32" (put it in PR #32) | PR #32 grows. The head moves again, so CI, the Flutter Android check and the score are repeated on the new head. |

Also since 17.13: the Flutter iOS example uses `CYLTabBar` (`a836b558`; real tap both ways, `integration_test` 2 / 2 on
iOS). Reported by the Windows session on `411a343b`: Flutter Android builds, the native `CYLTabBar` switches pages by
real taps, the dot, 8 and NEW badges draw, `integration_test` 2 / 2.

The score of 17.13 (67) is not changed here. With G6 open the pull request cannot merge at any score.

### 17.15 Owner decisions of 2026-11-30 (night): matching examples, Liquid Glass everywhere

The owner chose these options in the Mac session (option labels verbatim):

| Question | Selected (verbatim) | English |
|:---|:---|:---|
| What to change in the React Native / Flutter screenshot sheet | "Flutter 加凸起按钮, 两边底部标签统一, 左图露出 Play all, 右图改掉 Material 样式" | Give Flutter the raised button; same bottom tabs; show Play all in React Native; remove the Material look from Flutter. |
| A two-colour gradient behind `CYLTabBar` | "是，放进 PR #32" | Yes, in PR #32. |
| Which two colours, in light and dark | "深蓝→青绿，深浅一致" | Dark blue to teal, `#00033F` to `#00FFBC` (sRGB), the same in both appearances. |
| Liquid Glass first for the tag list and `CYLTabBar` in every example, with one localized switch to flat | "是，所有示例，放进 PR #32" | Yes, all examples, in PR #32. |

| Item | Mac session | Windows session | State |
|:---|:---|:---|:---|
| Matching tabs, plus button, controls, Play all | Flutter, React Native | Flutter Android recheck | iOS done (`75240218`) |
| Liquid Glass, switch, gradient | native iOS examples, React Native JavaScript | Flutter, Android, HarmonyOS, mini program, React Native on Android | open |
| HarmonyOS Flutter tab bar (gate G6) | upstream request sent | HarmonyOS example | open, needs the plugin |

The React Native iOS UI test failed on `75240218` after its tag page steps: it looked for the Chinese tag "川菜" in a
folded row, while the example shows English strings. Fixed in the next commit (the test sets English, unfolds "Eat"
and uses the English labels); it passes on the iOS 27.2 simulator.

### 17.16 Gate G6 changes path, and the backdrop moves (2026-11-30, night)

- G6 no longer waits for a HarmonyOS platform of `flutter_cyltabbar`: the HarmonyOS build of the Flutter example calls
  CYLTabBarController's HarmonyOS `cyltabbar` core directly (owner's instruction). Owner: open (the Windows session
  reports no flutter-ohos toolchain; the Mac built this example on 2026-11-16, see docs/cross-platform.md). This
  replaces the plugin condition of 17.14 and 17.15.
- New in PR #32: the backdrop behind CYLTabBar is an animated wave gradient on every platform
  (rule: `docs/instructions/examples.md`).

### 17.17 State after the glass switch and the two backdrops (2026-11-30, night, macOS session)

New owner decision, verbatim: "更新example tag： 需要暗黑模式与白天模式的背景保持区别，否则无法测试白天模式与暗黑模式的背景色与我们组件叠加后的效果。 白天要浅色低，暗黑要深色底。这个是原则，最终想实现的效果参考本图". Light and dark have their own
backdrops (rule: `docs/instructions/examples.md`); this replaces the single pair of 17.15.

| Checked on the macOS session | Result |
|:---|:---|
| Native iOS (`7b801b0e`): unit tests menu / example / swift | 37 / 257 / 23, 0 failures |
| Library warnings and analyzer; `pod lib lint` | none; passed |
| React Native iOS UI test (`9d79b828` code) | passed |
| Flutter iOS `integration_test` (`40a0a0df`) | 2 / 2 |
| Screenshots, light and dark, glass and flat | `docs/tag-liquid-glass-platforms.md` |

Still open in PR #32: the wave in Flutter; React Native on Android (Windows); the rule on native Android, HarmonyOS and
the Mini Program; G6 (HarmonyOS Flutter tab bar, no owner yet); the flat tab bar of CYLTagEditorExample (it links no
animation engine on purpose; owner's decision). CI on the final head is not in yet. The score of 17.13 (67) is not
changed. The pull request is not mergeable.

### 17.18 Current gates and score (2026-11-30, macOS session). Not a frozen commit; replaces the tables of 17.1 and 17.13

Same point weights as 17.3.

| Gate | Passes when | State | Open work (owner) |
|:---|:---|:---:|:---|
| G1 iOS CI | every `ios.yml` step green on the final head, with the test steps run, in the Mac's local run; GitHub Actions only if it cannot run ([rule](../../instructions/testing.md#local-first-github-ci-last), owner, 2026-12-01) | Open | Run it on the frozen head (Mac). GitHub's only required check on PR #32 is `Localization checks` (`gh pr checks --required`, 2026-12-01). Early check, not G1: every macOS step of `ios.yml` passed locally on the code of `43406dc0` (2026-12-01, [log](../../issue-progress.md)). The iOS library and example code is unchanged from `d4816d75` to `3ab48237`, so the heavy results still match it |
| G2 No conflict markers | none, and CI fails on them | Passed | |
| G3 Every platform on one head | all build and test on one commit | Open | Freeze a head once both sessions finish code |
| G4 Owner decisions | D1 to D3 recorded (17.10) | Passed | |
| G5 Mergeable | no conflict with `master` | Passed | |
| G6 HarmonyOS Flutter tab bar | CYLTabBarController's `cyltabbar`, no Material bar | Open | Windows: the HarmonyOS build of the Flutter example calls the `cyltabbar` core directly (owner, 2026-11-30, 17.16; in the pinned `e4647950`). HarmonyOS builds and runs are `win...` tasks since 2026-12-01 (forwarded: fork tag `3.41.9+ohos-1.0.2`, `62357a93`); a copy is also on the Mac in its own folder, no global change. Example not changed yet |
| G7 Example rule on every platform | every row of the status table in `docs/instructions/examples.md` is done | Open | Open cells, from the table at `1616c0cd`: Flutter HarmonyOS, all four and the tab bar (with G6); React Native Android switch (turning it off exits the app on `e4647950`, a CYLTabBarController crash; **known defect**, owner 2026-12-01: the cell stays unfinished and the gate open); native Android, all four (Windows); native HarmonyOS, run by Windows on `e4647950`: tab bar flat, no switch, gradient or wave, plus dark gaps (Windows); React Native OpenHarmony first run: flat bar, no switch, gradient or wave; Mini Program: switch, light and dark and wave are code only, not run (needs the owner's AppID), reduced motion unverified (Windows) |

| Category | 17.13 | Now | Evidence | Still missing (owner) |
|:---|:---:|:---:|:---|:---|
| C1 CI on the head (25) | 7 | 7 | Localization and Mini Program as before | Every `ios.yml` step green on the final head in the Mac's local run, GitHub only as the fallback (18, Mac; [rule](../../instructions/testing.md#local-first-github-ci-last)) |
| C2 Pins (15) | 14 | 11 | The owner moved every pin to `e4647950` (`d4816d75`, "现在换", 2026-11-30, from `8ef055f0`): one commit in every pin and every vendored copy since `450b767d`, which removed the unused `harmony/cylliquidglass` (9; checked on the Mac); it has `a2bb8681`, the contrast fix `6feb1e87` and the HarmonyOS tint fix `56178042` (2) | Durable upstream reference (4): `e4647950` is only on the branch of CYLTabBarController PR 824, with no tag. Either an upstream tag (owner), or PR 824 merged with a merge commit: `e4647950` is an ancestor of its head `b1836328` (checked 2026-12-01), so a merge commit keeps it reachable and a squash does not |
| C3 CYLBadge drawing (20) | 14 | 20 | Android classify menu (`ab17fab5`) and HarmonyOS item badges and `badgeText` (`612249f1`), tests repeated on the Mac. Mini Program: the packaged `cyl-animated-item` draws `<cyl-badge>`, `tag-list-flat-model.test.js` covers `badgeText`, and Mini Program CI passed on `30147fc2` (code and tests; not seen in DevTools) | |
| C4 Evidence outside CI (15) | 13 | 15 | As before on `d4816d75` (Android 305 / 305, HarmonyOS host 251 / 251, Flutter iOS 2 / 2, React Native iOS 1 / 1; the Flutter and React Native iOS tests passed again on `40c27c79`). Added from Windows, not repeated on the Mac: HarmonyOS `ui-test.sh` 15 / 15 on the x86_64 emulator (`756b5e31`, pin `e4647950`), and the React Native Android run on pin `e4647950` (`5d40c0c7` plus the capsule commits; its switch crash counts against G7). Header default 1 | |
| C5 Documents (10) | 7 | 9 | Badge matrices for [Android](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/android-badge-matrix.png) and [HarmonyOS](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/harmony-badge-matrix.png) (Windows), looked at on the Mac: every badge is whole in light and dark, both directions; large badges cover the icon (the owner keeps that) | Mini Program badge screenshot (1, Windows): DevTools fails with the repository's `touristappid` (`APPID_ERROR`); the owner's rule of 2026-12-01 ([AppID](../../instructions/examples-miniprogram.md#mini-program-appid-and-who-develops-it), `03a387c5`) says where Windows takes the AppID. Windows' last log: the DevTools login keeps expiring (reported, not checked on the Mac) |
| C6 Hygiene (15) | 15 | 15 | | |
| **Total (100)** | **75** | **77** | | |

**Verdict: not ready to merge** (every gate and at least 85 are needed).

**Next** (2026-12-01): G6 is work of this PR, for the Windows session: the HarmonyOS build of the Flutter example calls
CYLTabBarController's HarmonyOS `cyltabbar` core directly (owner, 2026-11-30, 17.16). It waits for no upstream release;
the core is in the pinned `e4647950` (`CrossPlatform/harmonyos-cyltabbar/cyltabbar`). A repin is needed only if that
core lacks something the example rule needs; moving to the crash fix `90e0da22` is a separate owner decision. G1 and G3
run on the frozen head, when the code is done.

`bb80041a` (2026-12-01) changes the iOS and Android libraries (`bottomOverlayInset`, full screen under the tab bar), so
the earlier statement that the iOS library is unchanged since `d4816d75` ends there. Checked on the Mac: iOS example
tests 258 / 258, library warnings none, Android unit tests 306 / 306, Flutter iOS 2 / 2. G1 and G3 still run on the
frozen head.

Mac results on `d4816d75` besides the rows above: library warnings none, menu 37 / 37, Swift example 22 / 22, example
257 / 257, `pod lib lint` passed, Mini Program 346 / 346. These do not replace the CI run of the frozen head (G1).
Known defect on React Native Android (reproduced by Windows on `e4647950`; owner, 2026-12-01): the app exits when the
Liquid Glass switch is turned off; see `docs/issue-progress.md`.

**Update (2026-12-01, macOS session, at `e437d7e9`; code unchanged since the repin `f862e740`).** The owner approved
moving every pin to `a707c1ff` once its checks passed ("等检查全过后更换"). The score stays **77 / 100**; gates G1, G3,
G6 and G7 stay open. Changes to the rows above:

- **C2, 11 / 15, now on `a707c1ff`.** One commit in every pin (no `e4647950` left outside `docs/` and Markdown) and in
  every vendored copy: the 8 `harmony/` modules from CYLTabBarController equal upstream at `a707c1ff` (compared on the
  Mac, leaving out `VENDORED.md` and lock files) (9). It has the earlier fixes and the React Native Android crash fix
  `90e0da22` (2). Still missing (4): a durable reference. `a707c1ff` is the head of PR 824, open, with no tag: an
  upstream tag (owner) or PR 824 merged with a merge commit.
- **G7, still open.** The React Native Android switch is done: Windows reports switch off and on, light and dark, with
  no exit (`e437d7e9`; not repeated on the Mac), so the known defect is closed. Open cells: Flutter HarmonyOS (with G6),
  native Android (all four), React Native OpenHarmony, the Mini Program (code only, not run), and reduced motion on
  native HarmonyOS (Windows).
- **G6, still open.** The `cyltabbar` core is now at `a707c1ff` and vendored in `harmony/cyltabbar`.
- **C4, 15 / 15, on `f862e740`.** Mac: menu 37 / 37, Swift 22 / 22, example 258 / 258, library warnings none,
  `pod lib lint`, Android 306 / 306 and example build, Mini Program 367 / 367, Flutter iOS 2 / 2, React Native iOS 1 / 1,
  SwiftPM build. Windows, not repeated: HarmonyOS unit 257 / 257 and UI 17 / 17, React Native and Flutter Android.
- **G1 is not claimed:** the runs above are not every step of `ios.yml` on a frozen head.
