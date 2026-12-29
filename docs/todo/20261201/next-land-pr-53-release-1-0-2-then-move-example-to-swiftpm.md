# Next: land PR #53, release 1.0.2, then move the Example to SwiftPM when tab bar mirror 1.100.3 ships

Handover of CollectionViewClassifyMenu (2026-12-04, week 1 of December 2026). Written for the colleague who takes over
development. English only. Everything below was checked against the repository at branch `build/examples-spm`
(PR #53, head `350825503` plus this document) and GitHub on 2026-12-04, unless a row says otherwise.

Owner's request (verbatim): "我现在要离职，我要把这个项目的开发工作交给下一个同事，请你写一份全英文交接文档。放进docs的todo文件夹，如果没有就新建。在todo 文件夹下新建一个文件夹，文件名规则为 ： 年月第几周 ，举例说明：20261104 表示2026年11月的第四周。首先你要查到我们现在在本月的哪一周，然后再新建文件夹。如果该文件夹已经存在则无须新建文件夹。文件夹新建好后创建文档，注意这个文件夹下只能有一个文件，你如果发现已经有文件，你要进入文件追加内容，而非再新建文件。文档名为本次交接任务的重点todo项的提炼内容总结，需要标题告诉下一个同事，你接下来重点做什么。文档内容要写入目前项目所有todo。并要求advisor对目前项目进度打分，以及距离发布标准，百分制打分，能得多少分以及miss point在哪里。事无巨细，todo 重大缺陷，还没做决定的一些问题都要记录下。给出表格，第一列 本项目所有处于open 状态的分支地址，第二列以及每个分支的进度百分比评估，第三列todo项。再给出表格，本项目中所有bug 列表，以及为什么没有修，以及修复计划，修复思路，以及相关文档地址。立即推送到本分支。"

Folder rule used: `docs/todo/<year><month><week of the month>`; 2026-12-04 is in week 1 (December 1 is a Tuesday), so
this file lives in `docs/todo/20261201/` and is the only file there. The previous handover is
[`docs/todo/20261104/`](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) (November, week 4).

## 0. Read first (30 minutes)

1. [AGENTS.md](../../../AGENTS.md) and [CLAUDE.md](../../../CLAUDE.md): rules by tag (`## [<tag>]`); the details are in
   [docs/instructions/](../../instructions/). Read [behavioral.md](../../instructions/behavioral.md) and
   [git.md](../../instructions/git.md) in full before any task or git operation.
2. [docs/swift-package-manager.md](../../swift-package-manager.md), section 8: the SwiftPM parity score and plan.
3. [docs/release.md](../../release.md): how a release works (SwiftPM first; the git tag is the release; CocoaPods trunk is
   read-only since 2026-12-02).
4. [docs/instructions/ci-cd.md](../../instructions/ci-cd.md): CI jobs, the documents-only skip, stale-run cancelling
   (`bash scripts/ci-stale-runs.sh --cancel` after every push), SonarCloud.
5. [docs/issue-progress.md](../../issue-progress.md): the task log (every task, prompt verbatim, result). Add your tasks
   there.

Working conventions that matter on day one:

- Commits: `git cz` style, English only, author line `By @ChenYilong <luohanchenyilong@163.com>`; check with
  `bash scripts/check-commit-message.sh HEAD~1..HEAD`. Git over HTTP/1.1 (`git -c http.version=HTTP/1.1 …`).
- Never push to `master`; merges, tags, releases, repository settings and secrets are the owner's.
- Images never go into this repository: they go to <https://github.com/ChenYilong/ChenYilong> under
  `CollectionViewClassifyMenu/docs/assets/` (rule `[docs]`).
- Sessions: `Mac…` sessions do iOS; `Win…` sessions do Android, HarmonyOS, the mini program and the Android runs of
  Flutter and React Native. A Linux cloud session cannot build iOS; CI is its iOS check.
- In cloud sessions GitHub GraphQL is refused: use `gh api` REST (`gh pr …` fails).

## 1. Your next steps, in order

| # | Step | Who | Blocked by |
|:--|:---|:---|:---|
| 1 | Watch CI on PR #53's head until one full macOS run is green: `SwiftPM build`, `SwiftPM lint`, `Unit tests (menu)` (proves the target-rename fix `41f5e6228`), `Unit tests (swift)`, `Unit tests (example)`, `Example screenshots`, `Library build and analyze`. Fix what fails (log → reproduce → fix → push). Do not push documents while macOS jobs run: a push cancels them. | You | macOS runner queue |
| 2 | Owner: in ruleset 28363762 ("master required checks") replace the required check `pod lib lint` with `SwiftPM lint` (the old job no longer exists, so PR #53 can never satisfy it). | Owner | — |
| 3 | Mark PR #53 ready, squash-merge (owner), then delete the branches marked "delete" in §4. | Owner | steps 1–2 |
| 4 | Release 1.0.2: `scripts/release.sh 1.0.2` on master (tags, syncs the mirror `CollectionViewClassifyMenu-Swift`, packs the Flutter plugin). Then check the GitHub Release, the mirror tag, a cold resolve with `from: "1.0.2"`, and `scripts/flutter-release.sh 1.0.2` with the remote check. | Owner (tag push) + you | step 3 |
| 5 | When CYLTabBarController-Swift 1.100.3 is published (PAG and SVGA traits): move `Example/CYLMenuExample` to SwiftPM in one go (bump `Example/CYLMenuExampleDependencies` to 1.100.3 with traits `["Lottie", "Rive", "PAG", "SVGA"]`, point the Xcode project at it, delete `Example/Podfile`, remove `pod install` from `scripts/unit-tests.sh`, `scripts/example-screenshots.sh`, `scripts/swift-api-check.sh` and the CI caches). Move `cyl_filter_normal` / `cyl_filter_modified` into `CYLClassifyMenuImages.bundle`, then drop `Images.xcassets` from the podspec. | You | tab bar session |
| 6 | Close GitHub issues #7, #8, #11, #12, #13 with links to their tests (all fixed in code); measure #9 on a device first (§5.1). | Owner | release 1.0.2 |
| 7 | Work down the bug table (§5) by severity: the Android tab bar inset bug first. | You + Win session | — |

## 2. Advisor assessment: progress and distance to the release standard

No advisor tool was available in this session; the assessment below was made by this session from the measurements and
documents cited. Release standard used (set here, before scoring): **85 / 100 and no open high-severity bug** in the
published packages (iOS library through SwiftPM, Android library, HarmonyOS HAR, mini program npm package, Flutter
plugin).

| # | Criterion | Points | Score | Missing points |
|:--|:---|--:|--:|:---|
| 1 | iOS core library: builds, tests, no warnings, public API docs | 25 | 21 | PR #53's head has no complete green macOS run yet (−2); `CYLIconContrast` removed without a deprecated alias, an API break before release (−2). Swift migration is 100 ([Swift-Migration.md](../../Swift-Migration.md)). |
| 2 | Packaging and distribution | 20 | 11 | 1.0.2 not tagged or mirrored (−3); required check still `pod lib lint` (−2); Flutter plugin not on pub.dev (−2); `cyl-tag-list-miniprogram` not on npm (−1); Maven `io.github.chenyilong:classifymenu:0.1.0` unconfirmed (−1). |
| 3 | SwiftPM feature parity (CocoaPods → SwiftPM) | 15 | 13 | Score 89 / 100 in [swift-package-manager.md §8.5](../../swift-package-manager.md): PAG/SVGA traits wait for mirror 1.100.3, the native Example and the Flutter example are still CocoaPods. |
| 4 | Cross-platform parity (Android, HarmonyOS, mini program, Flutter, React Native) | 15 | 11 | Android 96.8 and HarmonyOS 96.8 API parity (generated tables); mini program never seen in WeChat DevTools (no AppID chosen); Flutter HarmonyOS uses Material's bar; React Native OpenHarmony has a flat bar only. |
| 5 | Known bugs | 15 | 8 | One high bug open (Android pages do not get the tab bar's bottom inset), about ten medium (dark-mode contrast, a libpag freeze, the Z2 clip workaround, a washed-out plus button). |
| 6 | Accessibility and localization | 5 | 4 | Reduce Motion missing on HarmonyOS and the mini program; Increase Contrast not ported there. |
| 7 | Documentation and handover | 5 | 4 | Several stale TODO headings (§3.9); some non-core docs not yet bilingual. |
| | **Total** | **100** | **72** | **Not releasable yet: 13 points short of 85, and a high-severity bug is open.** |

Path to 85+: steps 1–4 of §1 (+7: criteria 1 and 2), the Android inset fix (+3), WeChat DevTools verification with a real
AppID (+2), pub.dev and npm publishing (+3). Mirror 1.100.3 and the Example move add +2 more.

## 3. All open TODOs

Sources are relative links to the document and the nearest heading. "(status unclear)" means a later entry may have
closed it; check before working on it.

### 3.1 iOS examples, SwiftPM and PR #53

| Item | Status / blocker | Source |
|:---|:---|:---|
| One full green macOS CI run on PR #53's head (the last iOS runs were cancelled by newer pushes). `Unit tests (menu)` proves the app-target rename (`CYLClassifyMenuDemo`, fix for "Multiple commands produce"). | **Done 2026-12-04**: iOS run [47283120451](https://github.com/ChenYilong/CollectionViewClassifyMenu/actions/runs/47283120451) on `0c9f2b37` is green (all 13 checks, `Unit tests (menu)` and `Example screenshots` included). The next step is the owner's (§1 steps 2–3). | [issue-progress.md](../../issue-progress.md) (2026-12-04 entries) |
| `Example/CYLMenuExample` still uses CocoaPods (PAG, SVGA, GIF engines). Moves in one go when mirror 1.100.3 is out; the owner decided: no still images meanwhile. | Mirror 1.100.3 (tab bar session) | [instructions/examples.md](../../instructions/examples.md) "iOS examples and CI use Swift Package Manager" |
| Prepared for that move, not yet run on macOS: `.example-packages/CollectionViewClassifyMenu-Swift` link, `Example/CYLMenuExampleDependencies`, the `override` step of `scripts/spm-build.sh`. | First macOS run | [issue-progress.md](../../issue-progress.md) "release 1.0.2" |
| `Unit tests (example)` and `Example screenshots` still run `pod install` for `Example` only. | Mirror 1.100.3 | same |
| SwiftPM parity 89 / 100, not accepted (needs 90). Highest reachable 98 without a PAGEnterprise trait. | Mirror 1.100.3, release 1.0.2, Flutter fix | [swift-package-manager.md](../../swift-package-manager.md) §8.5–8.6 |
| Lottie-enabled variant of Example-SPM untested (row 4b). | Mirror 1.100.3 | [swift-package-manager.md](../../swift-package-manager.md) §4 |
| The podspec still ships `Images.xcassets` (the demo's AppIcon and LaunchImage go to every pod user) because the native Example loads `cyl_filter_normal` / `cyl_filter_modified` from it. | Move the two images into the folder bundle first | [swift-package-manager.md](../../swift-package-manager.md) §8.6 step 1 |
| Flutter example on SwiftPM (`enable-swift-package-manager` stays false). | `flutter_cyltabbar` must depend on the tab bar mirror (tab bar session: not started) | [instructions/examples.md](../../instructions/examples.md) "Flutter status" |
| CYLSearchViewController-Swift depends on the CollectionViewClassifyMenu-Swift mirror (package identity clash); the local package named like the mirror is prepared but unverified on macOS. | macOS run | [instructions/examples.md](../../instructions/examples.md) |
| React Native iOS stays on CocoaPods (no SwiftPM path). | Documented exception | [instructions/examples.md](../../instructions/examples.md) |
| SonarCloud: quality gate passes since `350825503`; 47 non-blocking new issues (code smells) not reviewed. | You | [instructions/ci-cd-tools.md](../../instructions/ci-cd-tools.md) "SonarCloud static analysis" |
| Engine traits: LottieObjectiveC and GIF need none; PAGEnterprise not in 1.100.3; the CYLAnimatedItem product alone has no engine (apps link the CYLTabBarController product). | Tab bar session | [swift-package-manager.md](../../swift-package-manager.md) §8.2 |

### 3.2 iOS core library

| Item | Status / blocker | Source |
|:---|:---|:---|
| Issue rows #9 (device frame rate) and #2 (old Xcode) stay below 100. | Real device (#9); old Xcode (#2) | [issue-progress.md](../../issue-progress.md) "Issue 修复进度" |
| iOS default of section header wrapping (`headerMaxLines`); Android, HarmonyOS and the mini program already wrap by default. | Owner decision | [issue-progress.md](../../issue-progress.md) "tag list section headers wrap by default" |
| Badge tags: text badge covers the first characters, sample icon shrunk, RTL not mirrored; fix `f85cf7d9`, 80 / 100. | Green iOS CI on it (status unclear) | [issue-progress.md](../../issue-progress.md) "badge tags keep the icon size" |
| A picture as a badge is not supported by CYLBadge; `CYLClassifyMenu` shows no tag badge; a reused cell's style reset ignores later `CYLBadgeAppearance.globalAppearance` changes. | Upstream CYLBadge | [issue-progress.md](../../issue-progress.md) "Progress (2026-11-30, Mac session), still TODO" |
| Old badge image code (`CYLTag.badgeImage`, `badgeDotImage`) may still be present. | Status unclear | [issue-progress.md](../../issue-progress.md) "make every badge a CYLBadge" |
| `CYLIconContrast` removed without a deprecated alias. | Owner decision (§6) | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §5–6 |
| 8 pt dot badge has no example fixture; `scripts/swift-api-check.sh` and `scripts/cyl-tabbar-latest-commit.sh --check` not run on the current pin. | You (Mac) | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §7 |
| Learn-codebase findings 3, 9, 10 never reproduced or fixed. | Owner decision on stale pins | [issue-progress.md](../../issue-progress.md) "claude-mem ingestion" |

### 3.3 Android

| Item | Status / blocker | Source |
|:---|:---|:---|
| Pages do not receive the tab bar's bottom inset (`FullScreenTest.kt` fails); last rows cannot scroll above the bar. **High.** | Not isolated; core (CYLTabBarController) first | [instructions/examples.md](../../instructions/examples.md) "Open on native Android" |
| Classify menu stays white in dark mode (`CYLClassifyMenu.kt`). | Owner decision (iOS also fixed white) | same |
| Some black animated icons barely show in dark mode. | Example artwork | same |
| Opt-in badge inside the tag: regular text and corner radius need new CYLBadge keys upstream (92 / 100). | Upstream | [issue-progress.md](../../issue-progress.md) "an opt-in badge inside the tag" |
| Classify menu badges: device screenshot and RTL missing (85 / 100). | Emulator run | [issue-progress.md](../../issue-progress.md) "badges in the Android classify menu" |
| Default tab bar height still 49 dp. | CYLTabBarController | [cross-platform.md](../../cross-platform.md) "the default tab bar height is the system one" |
| `CYLRightImageButton`, `CYLMultipleFilterHeaderView` not yet `CYLTagButton`; drag demo open. | Win session | [cross-platform.md](../../cross-platform.md) |
| 32 iOS API rows without an Android counterpart (96.8); 12 Android rows without iOS (98.7). | Generated tables (may be stale) | [android-api.md](../../android-api.md), [android-ios-api.md](../../android-ios-api.md) "Score" |
| No GitHub workflow runs the Android tests. | CI gap | [issue-progress.md](../../issue-progress.md) |

### 3.4 HarmonyOS

| Item | Status / blocker | Source |
|:---|:---|:---|
| Parity 1023 / 1057 (96.8): 34 rows without a counterpart. | Generated table | [harmony.md](../../harmony.md) "Score" |
| Reduce Motion for the example wave: no SDK query (API 21). | Not implemented | [instructions/examples.md](../../instructions/examples.md) |
| Switching the glass look rebuilds the pages and loses the selection. | Example | same |
| Vendored `cyltabbar`: plus button has no own accessibility label; flat bar below the pages. | CYLTabBarController | same |
| Dark: Search/Me animated icons barely show; blank titles on some hot-search and tag-container tags; light gray Discover titles. | Component colours | same |
| A badge on a HarmonyOS tag never seen on screen; tag list badge and screen-reader editing wait for the owner's option 1/2. | Owner decision | [issue-progress.md](../../issue-progress.md) (2026-11-29) |
| Flutter HarmonyOS plugin ignores `applyConfiguration` (finding 13); the Flutter HarmonyOS example shows Material's bar (`flutter_cyltabbar` has no HarmonyOS platform). | Win session + tab bar session | [issue-progress.md](../../issue-progress.md) "finding 13" |
| Flat-fill contrast rule: emulator check and a fold-cell pressed-fill test missing (80 / 100). | Status unclear | [issue-progress.md](../../issue-progress.md) |
| The tail fold control is not a glass tag. | Open | [tag-liquid-glass-platforms.md](../../tag-liquid-glass-platforms.md) |
| Rive on a real device (GPU renderer) untested; `menu.riv` with Loop off does not play its single pass; libpag `eglMakeCurrent` freeze after about 80 s. | Device; tab bar session | [rive.md](../../rive.md) "Open"; [issue-progress.md](../../issue-progress.md) |
| Verification rows C1–C6, D1–D5, E3, F1, G2 deferred; R1–R3 and F1–F3 "fixed in code, needs emulator screenshot". | Status unclear | [harmony-verification.md](../../harmony-verification.md); [harmony-screenshot-issues.md](../../harmony-screenshot-issues.md) |
| React Native OpenHarmony: flat bar, no switch, gradient or wave, light mode only. | JS → ArkTS bridge | [instructions/examples.md](../../instructions/examples.md) |
| Launch screens of Flutter and HarmonyOS not in docs; React Native Android cold start not recorded. | Win session | [issue-progress.md](../../issue-progress.md) "launch screens on every platform" |
| Z2: scrolled tags draw over the page title; the example clips the page (core cause unknown). | Core fix | [example-layer-fixes.md](../../example-layer-fixes.md) |
| `animationRestingProgress` missing in `CYLAnimatedItemView` (HarmonyOS). | Upstream request | [animated-item-migration.md](../../animated-item-migration.md) |

### 3.5 WeChat Mini Program

| Item | Status / blocker | Source |
|:---|:---|:---|
| DevTools screens never captured: `touristappid` gives `APPID_ERROR`; the owner has not chosen one of the account's two AppIDs. | Owner + Win session | [instructions/examples.md](../../instructions/examples.md) "Mini Program: AppID" |
| Switch, light/dark and wave on the five tab pages: code only, not run. Reduce Motion query unverified. | DevTools | same; [issue-progress.md](../../issue-progress.md) |
| BUG 1 (animated icons drift after scrolling): fixed in DevTools, phone check open. BUG 2 (Rive icons) fixed but heading still says TODO. | Phone; doc cleanup | [cross-platform.md](../../cross-platform.md) "Mini Program bugs" |
| `npm publish` of `cyl-tag-list-miniprogram`. | Owner `npm login` | [cross-platform.md](../../cross-platform.md) |
| Tag badge through CYLBadge not seen in DevTools; tag-cloud per-item badge on HarmonyOS and the mini program not started; pixel comparison with iOS. | DevTools | [cross-platform.md](../../cross-platform.md); [issue-progress.md](../../issue-progress.md) |

### 3.6 Flutter

| Item | Status / blocker | Source |
|:---|:---|:---|
| Android: glass bar does not blur Flutter content; dark unselected icons nearly invisible; black Lottie "Menu" icon nearly invisible. | Open | [issue-progress.md](../../issue-progress.md) "Liquid Glass in the Flutter Android example" |
| Flutter (HarmonyOS) row of the example-rule table all TODO. | Win session | [instructions/examples.md](../../instructions/examples.md) |
| pub.dev: create `cyl_tag_list`, enable automated publishing, set `PUB_DEV_ENABLED=true`; run `flutter pub publish --dry-run`. | Owner | [release.md](../../release.md) "Flutter plugin" |

### 3.7 React Native

| Item | Status / blocker | Source |
|:---|:---|:---|
| Android status bar text stays white on the light backdrop. | Example | [instructions/examples.md](../../instructions/examples.md) |
| `yarn tsc` exited 2 (4 errors) on `5d40c0c7`; rerun `tsc` and jest after the shared example change. | Status unclear; Win session | [issue-progress.md](../../issue-progress.md) |
| Pages use a fixed bottom padding of 120 instead of `bottomOverlayInset`; the e2e script stops at its 川菜 step. | Open | [instructions/examples.md](../../instructions/examples.md) |

### 3.8 CI/CD and release

| Item | Status / blocker | Source |
|:---|:---|:---|
| Required check `pod lib lint` → `SwiftPM lint` (ruleset 28363762). | Owner | [issue-progress.md](../../issue-progress.md) (2026-12-04) |
| Release 1.0.2 and its mirror tag; `SWIFT_MIRROR_TOKEN` / `SPM_MIRROR_TOKEN` confirmed only by a real release. | Owner | [release.md](../../release.md); [issue-progress.md](../../issue-progress.md) |
| Documents-only CI skip (`scripts/ci-changes.sh`) not yet seen on real runs after the PR #52 logic merged into #53. | Real runs | [instructions/ci-cd.md](../../instructions/ci-cd.md) |
| Flaky `testLoadPoliciesOrderTheCacheAndTheServer` fixed with a 30 s wait; confirm stable. | Watch CI | [issue-progress.md](../../issue-progress.md) "fix the CI errors" |
| Windows `release-ram.ps1` not compared with the "both hosts" list. | Win session | [Release-RAM.md](../../Release-RAM.md) |
| Other sessions must re-clone after the image history rewrite (no confirmation recorded). | Owner relay | [issue-progress.md](../../issue-progress.md) "move every image of docs/" |
| `check-example-tag-radius.py` not in CI. | You | [issue-progress.md](../../issue-progress.md) |

### 3.9 Documentation

| Item | Status / blocker | Source |
|:---|:---|:---|
| Stale TODO headings: engine API "TODO, 0/100" ([animated-item-migration.md](../../animated-item-migration.md)), Liquid Glass "TODO, 0/100" ([tag-liquid-glass.md](../../tag-liquid-glass.md)), mini program BUG 2. | Cleanup | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §7 |
| Liquid Glass: labelled flat-vs-glass screenshots on every platform; notifications to other sessions unconfirmed. | Missing points | [tag-liquid-glass.md](../../tag-liquid-glass.md) "Score" |
| README Kotlin, ArkTS, Dart, TSX snippets checked by reading, not compiled. | Win session | [issue-progress.md](../../issue-progress.md) "README refresh" |
| Remaining docs to convert to bilingual. | Open | [Bilingual-Documentation.md](../../Bilingual-Documentation.md) |
| Android and HarmonyOS parity maps still mention the removed iOS `CYLIconContrast`. | Win session | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §5 |

## 4. Open branches on GitHub

Every branch that exists on `origin` on 2026-12-04 (62). Only one pull request is open: **#53**
(`build/examples-spm`). "Progress" is this session's estimate; a branch with 0 commits ahead of `master` is fully in
master. Deleting branches is the owner's step.

| Branch (open on GitHub) | Progress | TODO |
|:---|:---|:---|
| [build/examples-spm](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/build/examples-spm) | 85% | **The only open PR (#53, draft).** SwiftPM migration of examples and CI, release scripts, SwiftPM lint, SonarCloud, the 7 core images fix. TODO: (1) get one full green macOS run (SwiftPM build, Unit tests menu/swift/example, Example screenshots) on the head; (2) owner swaps the required check `pod lib lint` → `SwiftPM lint` in ruleset 28363762; (3) mark ready, squash-merge (owner); (4) release 1.0.2; (5) after tab bar mirror 1.100.3: move `Example/CYLMenuExample` to SwiftPM (see §3). |
| [master](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/master) | — | Default branch. Last merge: PR #48. Receives PR #53. |
| [build/spm-mirror-1.100.2](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/build/spm-mirror-1.100.2) | 100% (in #53) | Merged into PR #53 (PR #49 closed). Delete after #53 merges. |
| [ci-screenshots](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/ci-screenshots) | n/a | Artifact branch written by CI (Example screenshots per commit, 305 commits). Not for merging. Keep or prune old commits (owner). |
| [ci/docs-only-pr-diff](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/ci/docs-only-pr-diff) | 100% (in #53) | Merged into PR #53 (PR #52 closed). Delete after #53 merges. |
| [claude/badge-tag-keys](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/claude/badge-tag-keys) | superseded | 1 unmerged commit (tag badge keys). The same API (`CYLTag.badgeValue`, `badgeAttributes`) is already in the code. Delete (check once). |
| [claude/badge-tag-keys-on-pin](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/claude/badge-tag-keys-on-pin) | superseded | Same commit as `claude/badge-tag-keys`, on an older pin. Delete. |
| [docs/spm-score-2026-12-03](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/spm-score-2026-12-03) | 100% (in #53) | Merged into PR #53 (PR #50 closed). Delete after #53 merges. |
| [feat/android-kotlin-b](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/android-kotlin-b) | 100% (merged) | PR #21 merged (squash, so git still shows 135 commits ahead). Delete. |
| [feat/example-scenarios-taglist-and](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-and) | superseded | 2 unmerged commits: the query scenarios list with the tail fold control. The screen was rewritten since (it no longer uses this tag list call). Delete after a quick check. |
| [feat/example-scenarios-taglist-har](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-har) | superseded | 2 unmerged commits: the query scenarios list with the tail fold control. The screen was rewritten since (it no longer uses this tag list call). Delete after a quick check. |
| [feat/example-scenarios-taglist-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-ios) | superseded | 2 unmerged commits: the query scenarios list with the tail fold control. The screen was rewritten since (it no longer uses this tag list call). Delete after a quick check. |
| [feat/example-scenarios-taglist-mp](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/example-scenarios-taglist-mp) | superseded | 2 unmerged commits: the query scenarios list with the tail fold control. The screen was rewritten since (it no longer uses this tag list call). Delete after a quick check. |
| [release/1.0.2](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/release/1.0.2) | 100% (in #53) | Merged into PR #53 (PR #51 closed). Delete after #53 merges. |
| [wip/ios-corner-radius-pod-install-pbxproj](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/wip/ios-corner-radius-pod-install-pbxproj) | abandoned | 1 WIP commit: a project file left by a local `pod install` (PR #41 closed). CocoaPods is gone from the examples. Delete. |
| [wip/ios-repin-1d356a0a-simulator-screenshots](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/wip/ios-repin-1d356a0a-simulator-screenshots) | abandoned | 1 WIP commit: an old CYLTabBarController repin for screenshots (PR #40 closed). Superseded by later pins. Delete. |
| [chore/unpinned-deps](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/chore/unpinned-deps) | 100% (in master) | 0 commits ahead of master (#45 closed/merged, last commit 2026-12-03): everything is already in master. Delete the branch (owner). |
| [ci/release-mirror](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/ci/release-mirror) | 100% (in master) | 0 commits ahead of master (#46 closed/merged, last commit 2026-12-03): everything is already in master. Delete the branch (owner). |
| [claude/android-tag-badge-rename](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/claude/android-tag-badge-rename) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-28): everything is already in master. Delete the branch (owner). |
| [claude/bold-planck-flioee](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/claude/bold-planck-flioee) | 100% (in master) | 0 commits ahead of master (#48 closed/merged, last commit 2026-12-03): everything is already in master. Delete the branch (owner). |
| [docs/bilingual-en-zh](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/bilingual-en-zh) | 100% (in master) | 0 commits ahead of master (#22 closed/merged, last commit 2026-11-20): everything is already in master. Delete the branch (owner). |
| [docs/mirror-url](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/mirror-url) | 100% (in master) | 0 commits ahead of master (#44 closed/merged, last commit 2026-12-03): everything is already in master. Delete the branch (owner). |
| [docs/readme-swift-refresh](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/readme-swift-refresh) | 100% (in master) | 0 commits ahead of master (#24 closed/merged, last commit 2026-11-20): everything is already in master. Delete the branch (owner). |
| [docs/simulator-cleanup-rule](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/simulator-cleanup-rule) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [docs/tag-liquid-glass-screenshots](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/tag-liquid-glass-screenshots) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [docs/todo-reconcile](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/docs/todo-reconcile) | 100% (in master) | 0 commits ahead of master (#27 closed/merged, last commit 2026-11-21): everything is already in master. Delete the branch (owner). |
| [feat/animated-item-engines](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/animated-item-engines) | 100% (in master) | 0 commits ahead of master (#31 closed, last commit 2026-11-23): everything is already in master. Delete the branch (owner). |
| [feat/corner-radius-numeric](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/corner-radius-numeric) | 100% (in master) | 0 commits ahead of master (#35 closed, last commit 2026-11-24): everything is already in master. Delete the branch (owner). |
| [feat/engine-api-core](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/engine-api-core) | 100% (in master) | 0 commits ahead of master (#33 closed, last commit 2026-11-24): everything is already in master. Delete the branch (owner). |
| [feat/examples-tail-fold](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/examples-tail-fold) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/fold-tail-default-icon](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/fold-tail-default-icon) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/glass-backdrop](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/glass-backdrop) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [feat/harmony](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/harmony) | 100% (in master) | 0 commits ahead of master (#32 closed/merged, last commit 2026-12-03): everything is already in master. Delete the branch (owner). |
| [feat/pin-c4a1f8fd](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-c4a1f8fd) | 100% (in master) | 0 commits ahead of master (#29 closed/merged, last commit 2026-11-22): everything is already in master. Delete the branch (owner). |
| [feat/pin-c8fee654](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-c8fee654) | 100% (in master) | 0 commits ahead of master (#28 closed/merged, last commit 2026-11-22): everything is already in master. Delete the branch (owner). |
| [feat/pin-cyltabbar-8b7dea18](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-cyltabbar-8b7dea18) | 100% (in master) | 0 commits ahead of master (#25 closed/merged, last commit 2026-11-20): everything is already in master. Delete the branch (owner). |
| [feat/pin-f45a8f1d](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/pin-f45a8f1d) | 100% (in master) | 0 commits ahead of master (#34 closed, last commit 2026-11-24): everything is already in master. Delete the branch (owner). |
| [feat/tag-final-merge](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-final-merge) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-final-merge-plus](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-final-merge-plus) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [feat/tag-liquid-glass](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-liquid-glass) | 100% (in master) | 0 commits ahead of master (#36 closed, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-liquid-glass-on-37](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-liquid-glass-on-37) | 100% (in master) | 0 commits ahead of master (#39 closed, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-long-press-action](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-long-press-action) | 100% (in master) | 0 commits ahead of master (#37 closed, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-section-style](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-section-style-and](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style-and) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-section-style-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [feat/tag-section-style-mp](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/feat/tag-section-style-mp) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [fix/android-lint-141740e8](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/android-lint-141740e8) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/board-inset-har](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/board-inset-har) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [fix/board-shares-tag-glass-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/board-shares-tag-glass-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/callout-scroll-badge-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/callout-scroll-badge-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/flaky-load-policy-test](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/flaky-load-policy-test) | 100% (in master) | 0 commits ahead of master (#47 closed/merged, last commit 2026-12-02): everything is already in master. Delete the branch (owner). |
| [fix/glass-default-tint-alpha-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/glass-default-tint-alpha-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/glass-icon-and-callout](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/glass-icon-and-callout) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [fix/glass-no-default-border-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/glass-no-default-border-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/header-board-gap-har](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-board-gap-har) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [fix/header-font-board-align-har](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-font-board-align-har) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-25): everything is already in master. Delete the branch (owner). |
| [fix/header-font-board-align-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-font-board-align-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/header-room-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/header-room-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/lift-dot-warnings-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/lift-dot-warnings-ios) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [fix/master-images](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/master-images) | 100% (in master) | 0 commits ahead of master (#43 closed/merged, last commit 2026-12-02): everything is already in master. Delete the branch (owner). |
| [fix/shared-contrast-ios](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/fix/shared-contrast-ios) | 100% (in master) | 0 commits ahead of master (#42 closed, last commit 2026-11-30): everything is already in master. Delete the branch (owner). |
| [refactor/remove-duplicate-tag-containers](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/refactor/remove-duplicate-tag-containers) | 100% (in master) | 0 commits ahead of master (#38 closed, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |
| [refactor/tag-color-roles](https://github.com/ChenYilong/CollectionViewClassifyMenu/tree/refactor/tag-color-roles) | 100% (in master) | 0 commits ahead of master (no PR, last commit 2026-11-26): everything is already in master. Delete the branch (owner). |

## 5. Bugs and known defects

### 5.1 Open GitHub issues

All six are fixed or answered in the code; they stay open only because nobody closed them after verifying.

| Issue | Status in the code | Why still open | Plan | Docs |
|:---|:---|:---|:---|:---|
| [#7](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/7) 3.5-inch screen: header runs off screen | Fixed; `testDemoHomeFitsA35InchScreen` (320×480 pt) | iOS 15 cannot run a real 3.5-inch device | Close with the test link | [issue-progress.md](../../issue-progress.md) "Issue 修复进度" |
| [#8](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/8) layout algorithm too complex | Linear, no cache, copies attributes; self-sizing tested | iOS 10 report cannot be re-run | Close | [CYLCollectionViewLeftAlignedLayout.md](../../CYLCollectionViewLeftAlignedLayout.md) |
| [#9](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/9) stutter with many tags | Linear rows, cache invalidated on update; 1,200-item read-count test (85 / 100) | Frame rate never measured on a device | Instruments on a device with ~1,200 tags, record, close | [issue-progress.md](../../issue-progress.md) |
| [#11](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/11) CocoaPods support | Podspec 1.0.2 (`:git` + `:tag`); SwiftPM mirror is the main channel | Trunk read-only since 2026-12-02 | Close, point to README | [release.md](../../release.md) |
| [#12](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/12) attributes modified without copying | Fixed; `testReturnedAttributesAreCopies` | Not closed | Close | [CYLCollectionViewLeftAlignedLayout.md](../../CYLCollectionViewLeftAlignedLayout.md) |
| [#13](https://github.com/ChenYilong/CollectionViewClassifyMenu/issues/13) cells overlap after reuse | Fixed; 6 widths × 4 text sizes test | Not closed | Close | [issue-progress.md](../../issue-progress.md) |

### 5.2 Known bugs in the code

| Bug | Platform | Severity | Why not fixed | Fix plan | Fix idea | Docs |
|:---|:---|:---|:---|:---|:---|:---|
| Pages do not receive the tab bar's bottom inset; Classify / Filter cannot scroll their last rows above the bar; `FullScreenTest.kt` fails | Android | **High** | Not isolated: AppCompat's action bar passes insets on only when they change; removing the edge-to-edge opt-out alone broke the status bar and pushed pages | Fix in CYLTabBarController (core first), then remove the opt-out here | Dispatch the bar's height as a bottom inset to the selected page on every layout | [instructions/examples.md](../../instructions/examples.md) "Open on native Android" |
| Classify menu white in dark mode | Android (iOS same) | Medium | Owner's decision pending (iOS also paints fixed white) | Owner decides; then both platforms together | Theme colours instead of the 3 fixed whites in `CYLClassifyMenu.kt` | same |
| Discover titles light gray (#D9D9D9) on white | Android | Medium | Core vs example cause not found | Diagnose, then fix where it belongs | Explicit `textColor` in `discoverStyle` or fix the glass colour path | [instructions/examples.md](../../instructions/examples.md) |
| Dark pushed pages: blank titles on some hot-search / tag-container tags, light gray Discover titles | HarmonyOS | Medium | Not diagnosed | Win session reproduces on the emulator | Check the dark title colour path | same |
| Plus button "+" washed out under the selection lens | iOS (CYLTabBarController) | Medium | Lives upstream | Upstream macOS session | Disable `cyl_updateLiquidGlassMask` first and retest (project rule) | [issue-progress.md](../../issue-progress.md) "the plus button's + is washed out" |
| libpag freeze (`eglMakeCurrent`, THREAD_BLOCK_6S) after ~80 s of Loop on | HarmonyOS (PAG) | Medium | In the Windows batch, not diagnosed | Reproduce, report to libpag / CYLTabBarController | Stop or pause the PAG surface when off screen | [issue-progress.md](../../issue-progress.md) "HarmonyOS Rive tags ignore the Loop switch" |
| Z2: scrolled tags draw over the page title (example clips the page) | HarmonyOS | Medium | `.clip(true)` on the list's `Scroll` did not work | Find the core cause, fix in the core, remove the workaround | Clip at the component's root container | [example-layer-fixes.md](../../example-layer-fixes.md) |
| Vendored `cyltabbar`: plus button without its own accessibility label; flat bar laid out below the pages | HarmonyOS | Medium (a11y) | Vendored unmodified (belongs to CYLTabBarController) | Fix upstream, re-vendor | `accessibilityText` from the plus button title | [instructions/examples.md](../../instructions/examples.md) |
| Selected titles on accent fills below 4.5:1 (white on orange 2.89–2.92, on indigo 3.55) | iOS, Android | Medium | The rule only lifts lightness; white is already the maximum | Owner decides | Darker accent or a darkening rule on every platform | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §6 |
| `CYLIconContrast` removed without a deprecated alias | iOS API | Medium | Rule moved into the component | Owner decides | Add a deprecated forwarder to `CYLAnimatedItemContrast` | same |
| `testSearchCategoriesUseABottomTabBarAndFillTheSearchBar` failed once (tab bar y = 0) | iOS | Medium | Not reproduced since 2026-11-17 | Run the `example` suite on the head | — | [issue-progress.md](../../issue-progress.md) |
| Mini program BUG 1: animated icons drift after scrolling while playing | Mini program | Medium | Fixed in DevTools; phone check needs a real AppID | Owner picks an AppID; check on a phone | — | [cross-platform.md](../../cross-platform.md) "Mini Program bugs" |
| Flutter Android: glass bar does not blur Flutter content; black Lottie "Menu" icon nearly invisible | Flutter Android | Low–medium | Framework limit (blur); `template` rendering had no effect | Investigate the Lottie colour path; document the blur limit | — | [issue-progress.md](../../issue-progress.md) |
| Dark: Search / Me icons of the Lottie group barely visible on dark glass | iOS, RN, Flutter, HarmonyOS | Low–medium | Example artwork colours | Replace artwork or opt in to template tint | — | [instructions/examples.md](../../instructions/examples.md) |
| Waves ignore Reduce Motion on HarmonyOS (Android only with animation scale 0) | HarmonyOS | Low–medium (a11y) | No supported SDK query on API 21 | Try deprecated `ANIMATOR_DURATION_SCALE` on a device, else document | — | same |
| Increase Contrast and Reduce Motion options not ported | HarmonyOS, mini program | Low–medium (a11y) | Follow-up | Port the default-off options | — | [issue-progress.md](../../issue-progress.md) |
| HarmonyOS delete indicator, cross and editing icons not adapted; disabled tag uses the component's colour | HarmonyOS | Low–medium | Not ported | Register the same colour roles as iOS | — | same |
| Disabled tag 1.96:1 in light mode; create-cell plus about 2.4:1 | iOS | Low | Disabled look not adapted by design; `tertiaryLabel` | Owner decides a floor | Stronger role colour | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §6 |
| `menu.riv` with Loop off does not complete its single pass | All | Low | Cause not established | CYLTabBarController input restart, then repin | — | [issue-progress.md](../../issue-progress.md) |
| Switching the glass look loses the selection | HarmonyOS | Low | Example-level | Keep selection across rebuilds (as Flutter) | — | [instructions/examples.md](../../instructions/examples.md) |
| React Native Android status bar text white on a light backdrop | React Native | Low | Not done | Set the status bar style per colour mode | — | same |
| Selected Lottie tag shows the house on Android, the arrow on iOS | Android | Low | Not investigated (iOS is correct) | Check `showAnimationLastFrame` on Android, HarmonyOS, mini program | — | [issue-progress.md](../../issue-progress.md) |
| Light-mode artwork faint (SVGA ~1.3, GIF 1.6, PAG 1.7, Rive white disc); Android top-of-board tags 3.50 / 4.25 | All / Android | Low | Artwork colours; one uniform floor | Replace artwork; owner may raise the floor | — | same |
| GIF template-frames branch dead in the component's tint code | iOS component | Low | No behaviour effect | Remove or expose | — | same |
| Link error `CYLTabBarItemAnimationPrepareTint` once, two re-runs passed | iOS CI | Low | Not reproducible | Watch CI | — | same |
| "Multiple commands produce" target clash in `Unit tests (menu)` | iOS CI | High if it recurs | Fixed in `41f5e6228`; proof is the next green run | Watch CI | Rule: no example target named like a package target | [instructions/examples.md](../../instructions/examples.md) "Target names" |

## 6. Decisions still waiting (owner or another session)

| Decision | Waiting on | Source |
|:---|:---|:---|
| Required check `pod lib lint` → `SwiftPM lint` (ruleset 28363762) | Owner | §3.8 |
| Push tag 1.0.2; confirm the mirror job and mirror tag | Owner | [release.md](../../release.md) |
| pub.dev package and `PUB_DEV_ENABLED`; Maven `io.github.chenyilong:classifymenu:0.1.0`; `npm login` / publish of the mini program package | Owner | [release.md](../../release.md); [cross-platform.md](../../cross-platform.md) |
| Which of the two WeChat AppIDs the Windows session uses (local file, never committed); a phone for the real-device check | Owner | [instructions/examples.md](../../instructions/examples.md) |
| Publish CYLTabBarController-Swift 1.100.3 (PAG, SVGA); PAGEnterprise trait later or never; slim PAG `binaryTarget` mirror (zip 62.8 MB vs ~373 MB clone) | CYLTabBarController session | [swift-package-manager.md](../../swift-package-manager.md) §8.2 |
| `flutter_cyltabbar` SwiftPM support (relative paths and headers fail under SwiftPM) and a HarmonyOS platform | CYLTabBarController session | [instructions/examples.md](../../instructions/examples.md) "Flutter status" |
| Restore `CYLIconContrast` as a deprecated alias or not | Owner | [todo/20261104](../20261104/next-merge-windows-work-get-ci-green-land-on-master.md) §6 |
| Contrast policy: disabled-look floor, accent colours vs a darkening rule, 4.5:1 guarantee on Android / HarmonyOS boards, badge and FlatDesign contrast | Owner | same |
| Tint specification (an unset tint never follows an icon colour); one header spacing value (proposal 8 logical units) | Owner | same |
| iOS default for header wrapping (`headerMaxLines`) | Owner | §3.2 |
| Android Classify menu following dark mode; whether the example may work around the Android inset bug or only the core | Owner | [instructions/examples.md](../../instructions/examples.md) |
| HarmonyOS tag list badge: pin option 1 or 2; screen-reader editing design | Owner | [issue-progress.md](../../issue-progress.md) (2026-11-29) |
| `home_select_cover` replaced by the app icon ("do not change it for now") | Owner | [issue-progress.md](../../issue-progress.md) |
| A new `CYLSVGAPlayer` repository (only if SVGAPlayer-Lite risks bite) | Owner | [instructions/examples.md](../../instructions/examples.md) |
| Master runs full CI after a documents-only merge when its previous run is not green: keep or change | Owner | [instructions/ci-cd.md](../../instructions/ci-cd.md) |
| Rename the root demo target to `CollectionViewClassifyMenu-App` (the new rule's suggested name) or keep `CYLClassifyMenuDemo` (no clash either way) | Owner | [instructions/examples.md](../../instructions/examples.md) "Target names" |
| Real iPhone (VoiceOver, #9 frame rate) and real HarmonyOS device (Rive GPU) checks | Owner (devices) | [rive.md](../../rive.md) |
| Close issues #7, #8, #11, #12, #13 (and #9 after the device measurement) | Owner | §5.1 |
| Delete the merged / superseded branches of §4 | Owner | §4 |
| CI runner and toolchain: keep `macos-26` (Xcode 26.x, image `macos-26-arm64` 20261130.0538.1, Swift 6.2.x) with the direct `lottie-spm` / `rive-ios` dependencies, or set the repository variable `MACOS_RUNNER` to an Xcode 27 runner (the tab bar session verified Xcode 27.2 only; whether a hosted image by that name exists, and what CYLTabBarController's `ios.yml` uses, is **not checked**: this session cannot read that repository). Why it matters: the tab bar session's reply (2026-12-04) says that with Swift before 6.3 `traits: []` still fetches the engine packages (resolve-only runs on Linux: 6.1.2 fetched lottie-spm and rive-ios, 6.2.3 lottie-spm, 6.3.1 neither), and an Xcode 26.6 error "binary target 'Lottie' could not be mapped" is not diagnosed (we never saw it). Not decided by the advisor; basis: [workflow.md](../../instructions/workflow.md) rule 5 (settings) | Owner | [testing.md](../../instructions/testing.md) "CI/CD and Example screenshots" |

## 7. Environment notes

- Local Mac (owner's): macOS 27, Xcode 27.2. CI: `macos-26` (Xcode 26.x) unless the repository variable `MACOS_RUNNER`
  says otherwise. A green local build does not clear Xcode 26 problems (see "Target names").
- Linux cloud sessions: no Xcode; Swift 6.2.1 for Linux can be downloaded into the scratchpad to run
  `swift package resolve` (rive-ios does not resolve there).
- Related repositories: CYLTabBarController (and its source mirror CYLTabBarController-Swift), CYLSearchViewController(-Swift),
  CYLTableViewPlaceHolder(-Swift), CYLDeallocBlockExecutor(-Swift), the image repository ChenYilong/ChenYilong, and this
  repository's mirror CollectionViewClassifyMenu-Swift.
- The full list of TODOs was compiled from the documents named in each row on 2026-12-04; `docs/issue-progress.md` is
  ~4,900 lines and its middle part was read through each entry's final lines, so a few items may already be closed there.

## 8. Pull request and local work at handover (2026-12-04)

Checked on 2026-12-04 after the owner asked to commit every local change, open the pull request and record it here.

| Item | State | TODO |
|:---|:---|:---|
| Uncommitted changes in this repository | None: `git status` is clean, no stash; every commit of `build/examples-spm` is pushed | — |
| Pull request for `build/examples-spm` | [PR #53](https://github.com/ChenYilong/CollectionViewClassifyMenu/pull/53) "build(examples): 🔧 iOS examples and CI use SwiftPM, not CocoaPods", open, **draft**, base `master`, merge state `blocked` (required check `pod lib lint` no longer exists; CI on the new head pending). It is the only open pull request, so no new one was opened. | **TODO**: get one full green macOS CI run (§1 step 1); owner swaps the required check to `SwiftPM lint` (§1 step 2); mark ready for review; owner squash-merges |
| Other local clones used by sessions (`ChenYilong` image repository, `chenyilong-images`, `cyltabbarcontroller`) | Clean, nothing unpushed; the `cyltabbarcontroller` clone is a read-only reference behind its remote | — (work there belongs to the CYLTabBarController project) |
| Tab bar mirror 1.100.2: the `Rive` trait leaves rive-ios unresolved unless the consumer also depends on rive-ios directly (reproduced with Swift 6.2.1; `Example/CYLMenuExampleDependencies` works around it) | CYLTabBarController session (**TODO**) | [instructions/examples.md](../../instructions/examples.md) |
| CI on PR #53's head `d70906e9` (checked 2026-12-04) | Green: `SwiftPM build` (its `override` step now resolves: `d70906e9` adds `lottie-spm` and `rive-ios` as direct dependencies of `Example/CYLMenuExampleDependencies`), `SwiftPM lint`, `Unit tests (menu)` (proves the target rename and `117047dd`'s privacy manifest test fix), `Unit tests (swift)`, `Unit tests (example)`, `Library build and analyze`, SonarCloud, localization, shellcheck. `Example screenshots` was still running after more than 40 minutes. Linux check (Swift 6.2.1 in a scratchpad): all five `Package.swift` manifests parse; the example dependencies package resolves (lottie-spm 4.6.1, rive-ios 6.31.0) and its committed `Package.resolved` matches a fresh resolve; `scripts/spm-lint.sh` passes steps 1–2 (its iOS build needs macOS). | **TODO**: `Example screenshots` result; then the owner's steps in §1 (required check, ready for review, squash-merge). The earlier row's cherry-pick of `60f7eb3` is not needed: `117047dd` fixed the same test |

## 9. Request to the CYLTabBarController session (2026-12-04, corrected; forward this text)

CVCM (CollectionViewClassifyMenu, PR #53, branch `build/examples-spm`) asks the CYLTabBarController session for help. Read first: this
document and `docs/swift-package-manager.md` section 8. State: iOS run 47283120451 on `0c9f2b37` and the run on `d0a6ec78` are green (all 13
checks); the open blockers are on the tab bar side or the owner's. CVCM uses the mirror `CYLTabBarController-Swift` 1.100.2. Answer each
item with commits, the verification command and its output, and "source commit → mirror commit" for mirror changes.

1. **Publish mirror 1.100.3.** Add the traits PAG and SVGA; keep tools 6.1 and make sure `traits: []` downloads no engine package; sync with
   `scripts/sync-spm-mirror.sh` and tag 1.100.3. If pag-ios (about 365 MB cloned) is too heavy, evaluate a `binaryTarget` mirror (zip about
   62.8 MB). Then CVCM moves `Example/CYLMenuExampleDependencies` to `from: "1.100.3"` with traits `["Lottie","Rive","PAG","SVGA"]` and leaves
   CocoaPods (`Example/Podfile` deleted).
2. **Trait dependencies in an Xcode workspace (mirror 1.100.2).** A package reached only through a trait-conditioned product is left
   unresolved: "exhausted attempts to resolve the dependencies graph ... 'rive-ios'" (also `lottie-spm`), CI `macos-26-arm64`, Xcode 26.x.
   CVCM works around it with direct `lottie-spm` / `rive-ios` dependencies in `Example/CYLMenuExampleDependencies` (`d70906e9`). Find the
   cause (the tab bar session's note on engine packages fetched before Swift 6.3 and the Xcode 26.6 "binary target 'Lottie' could not be
   mapped" error may be related) and fix it in the mirror; CVCM then removes the direct dependencies. (The earlier "Undefined symbols ...
   Lottie" link error of `CYLTagEditorExample` was not a mirror bug: it was CVCM's shared derived data, fixed in `4ddcbdf3`.)
3. **Android (core first).** Pages get no bottom inset from the tab bar (last rows of Classify / Filter cannot scroll above the bar;
   `FullScreenTest.kt` fails; severity High). Idea: dispatch the bar's height as a bottom inset to the selected page on every layout. The
   default bar height is still 49 dp; use the system height. Then tell the CVCM Windows session to remove the edge-to-edge opt-out.
4. **Flutter.** `flutter_cyltabbar` on SwiftPM depending on the mirror (relative paths and headers fail under SwiftPM); a HarmonyOS platform.
5. **Low priority.** The plus button's "+" washed out under the selection lens (disable `cyl_updateLiquidGlassMask` first, retest);
   `menu.riv` with Loop off does not finish its single pass; libpag `eglMakeCurrent` freeze after about 80 s of Loop.

Rules: `git cz` commits in English with the author line `By @ChenYilong <luohanchenyilong@163.com>`; every push cancels the waiting macOS jobs of
other sessions, so bundle pushes; do not change CVCM's iOS code. Acceptance: one full green CVCM macOS run, and `Example/CYLMenuExample` on
1.100.3 without CocoaPods.
