# Swift Package Manager: status, rubric and plan

This document is in English only, like CYLTabBarController's
[Swift package slimming](https://github.com/ChenYilong/CYLTabBarController/blob/feat/harmony-animated-item-engines/docs/Swift-Package-Slimming.md),
which it follows. Owner's request (2026-12-02, verbatim): "advisor评估spm目前支持情况。新增或更新spm相关文档重点阅读cyltabbarcontroller
spm瘦身文档评估当前完成情况，需要本仓库支持的情况，制定评分标准以及验收标准给出进一步计划，给出建议由sonnet执行代码实现。"

English: assess the current SwiftPM support; add or update the SwiftPM document, reading CYLTabBarController's slimming document
first; assess what is done and what this repository must support; set a scoring rubric and acceptance criteria; give the next
plan, with the code to be written by a Sonnet session.

No advisor tool was available in this session; the assessment below was made by this session from the measurements listed.


## 1. What CYLTabBarController did (read 2026-12-02, its branch `feat/harmony-animated-item-engines` at `1b5d0641`)

| Item | Upstream state |
|:---|:---|
| Cause of the size | SwiftPM fetches a package with `git clone --mirror` (no depth, no filter): every branch, tag and pull request reference. Screenshots on branches made it 703 MB. |
| History rewrite | Done on 2026-12-02: 62 references rewritten, mirror clone 703 MB → 291 MB. `master` and the 192 release tags kept their IDs. Pinned commits listed there changed ID (for example `a707c1ff` → `919d9d27`). |
| Source mirror for SwiftPM | [`CYLTabBarController-Swift`](https://github.com/ChenYilong/CYLTabBarController-Swift): only `Package.swift`, `CYLTabBarController/`, `LICENSE`, `README.md`. Its own share of a cold download is about 2.6 MB. Branches `master` and `feat/harmony-animated-item-engines`, synced by `scripts/sync-spm-mirror.sh` (new commit IDs, not the main repository's). |
| On-demand engines | `swift-tools-version: 6.1` with package traits; trait `Lottie` on by default; `traits: []` drops lottie-spm from the download and the build. Rive, PAG, SVGA not done. |
| Products | `CYLTabBarController`, `CYLAnimatedItem` (the component without the tab bar), `CYLUtilsKit`, `CYLBadge`. |
| Remaining weight | CYLDeallocBlockExecutor, 78 MB of repository (screenshots, the same cause); its fix is that repository's decision. |
| Upstream score | 36 / 100 on its own rubric (engines, no engine, size, integration paths, CI). |

Checked here: this repository's pin `09e923ae40b684ad41b21622d07c9f3ace01a705` is still on the rewritten upstream branch (an ancestor of
`1b5d0641`), so it was not invalidated by the upstream rewrite.


## 2. This repository today (measured 2026-12-02, `feat/harmony`)

| Item | State | Evidence |
|:---|:---|:---|
| Core as a Swift package | Yes: root `Package.swift` (tools 5.9, iOS 15), product `CollectionViewClassifyMenu`, resources through `Bundle.module`. | `Package.swift`; `CYLMenuResources.swift` (`#if SWIFT_PACKAGE`). |
| Dependency | `CYLTabBarController` **main repository** URL, `revision: 09e923ae`, product `CYLAnimatedItem` only. | `Package.swift` line 28. |
| Own history | Rewritten 2026-12-02 without document images: branches 1.31 GiB → 35.9 MiB of pack. | `docs/issue-progress.md`. |
| Own clone today | **Still about 1.3 GB**: the tag `archive/feat-harmony-before-message-rewrite` keeps the old history (the session proxy refuses tag pushes). | `git ls-remote --tags origin`. |
| What SwiftPM checks out of this repository | The whole tree, 52.2 MB, of which the package needs 5.9 MB (`Package.swift` + `CollectionViewClassifyMenu/`); the rest is `harmony/` 20.7 MB, `react-native/` 6.9 MB, `docs/`, `android/`, mini program, Flutter, examples. | `git archive HEAD \| wc -c`. |
| What SwiftPM fetches for CYLTabBarController | The main repository mirror (about 291 MB after its rewrite), not the 2.6 MB source mirror. | Upstream document, section "Measured". |
| Lottie | With tools 5.9 this package cannot write `traits: []`; at `09e923ae` the upstream manifest is still 5.9 (no traits), so lottie-spm is resolved with the CYLTabBarController package. | Upstream `Package.swift` history. |
| Build check | `scripts/spm-build.sh` + CI job `SwiftPM build` (root package from a clean copy, then `Example-SPM` build and tests). **Not passed yet**: the one completed run failed in the script (fixed in `51856d5f`); every later run was cancelled by a newer push before it started. | `.github/workflows/ios.yml`; runs on PR #32. |
| SwiftPM example | `Example-SPM/CYLSPMExample.xcodeproj`: an app on SwiftPM only (CYLTabBarController + this library), 2 integration tests. Never built yet. | `Example-SPM/`. |
| README | Section "Swift Package Manager" (bilingual). | `README.md`. |
| Cross-repository resolve | CYLSearchViewController reported `cyltabbarcontroller is required using two different revision-based requirements`: each repository pins its own CYLTabBarController revision. | Owner's relay, 2026-12-02. |


## 3. Scoring rubric (set 2026-12-02, before any result; 100 points)

Measurement rules, fixed now: cold cache (a new `-clonedSourcePackagesDirPath` and `-packageCachePath`, no `Package.resolved`, the shared
cache untouched); `du -sk` of `repositories/`, `checkouts/`, `artifacts/` reported separately; final numbers from a consumer of the remote
URL; a row scores only when its command and output are recorded here.

| # | Criterion | Points | Pass condition |
|:--|:--|--:|:--|
| 1 | **Builds** | 25 | |
| 1a | The root package builds for the iOS Simulator | 8 | CI `SwiftPM build`, step "library", green |
| 1b | `Example-SPM` builds and its tests pass on a simulator | 8 | same job, step "example", tests executed |
| 1c | A remote-URL consumer (a fresh package depending on this repository by URL and revision) builds | 6 | recorded command and output |
| 1d | No new warning in the library's own sources under SwiftPM | 3 | warning count of the job log |
| 2 | **Download size** (consumer of this library only, cold) | 30 | |
| 2a | This repository's share in `repositories/` | 10 | ≤ 40 MB: 10; ≤ 100 MB: 5 |
| 2b | CYLTabBarController's share | 10 | ≤ 10 MB (source mirror): 10; ≤ 300 MB: 3 |
| 2c | No Lottie / PAG / Rive / SVGA package downloaded when the app chooses no engine | 5 | `repositories/` lists none of them |
| 2d | Checkout of this repository | 5 | ≤ 10 MB: 5; ≤ 60 MB: 2 |
| 3 | **Dependency hygiene** | 20 | |
| 3a | One CYLTabBarController URL and revision shared with CYLTableViewPlaceHolder, CYLSearchViewController and the apps | 8 | a consumer of all three resolves |
| 3b | One CYLDeallocBlockExecutor revision across them | 4 | same resolve |
| 3c | The pin is the newest upstream commit (or the owner's named branch), moved with every other pin in one commit | 4 | `scripts/cyl-tabbar-latest-commit.sh --check` |
| 3d | A 5.9-manifest consumer still resolves (or the minimum is documented) | 4 | recorded resolve |
| 4 | **Runtime parity with CocoaPods** | 15 | |
| 4a | Localized strings, images, XIBs and the privacy manifest load from `Bundle.module` | 6 | a test in `Example-SPM` per resource kind |
| 4b | Tags show static images with no engine, animate with the Lottie engine when the app enables it | 6 | simulator test |
| 4c | The same public API as the pod (no CocoaPods-only symbol used by an app) | 3 | compile check of the README snippets |
| 5 | **Documents and CI** | 10 | |
| 5a | README and this document state each number with its conditions; measured and untested apart | 4 | review |
| 5b | CI runs the SwiftPM job on every pull request and asserts the size limits of row 2 | 4 | job definition |
| 5c | The rules (AGENTS.md / instructions) say how to keep SwiftPM small (no images, source mirror) | 2 | files |

**Acceptance:** at least 80 / 100, with rows 1a, 1b, 2a and 3a all passing (owner's default pass mark is 60; this task sets 80 because
SwiftPM size is the point of the work).


## 4. Score on 2026-12-02: 36 / 100

| Row | Points | Evidence and what is missing |
|:--|--:|:--|
| 1 | 11 | First completed run (2026-12-02, `1d342d5c`, same code as now): 1a 8 (root package builds, 0 warning lines); 1b 0 (Example-SPM builds, 1 of 2 tests failed: `tabBar.items` is empty before the view loads; test fixed to read each page's `tabBarItem`); 1d 3 (0 warning lines). 1c: not done. |
| 2 | 5 | 2a: 0 while the archive tag keeps 1.3 GB (35.9 MiB, 10 points, once it is deleted). 2b: 3 (main repository, about 291 MB). 2c: 0 (lottie-spm comes with the package at `09e923ae`). 2d: 2 (52.2 MB). |
| 3 | 8 | 3a: 0 (conflict reported). 3b: 4 (only through CYLTabBarController, `4276a6da`). 3c: 4 (owner's branch, one commit `b80be308`). 3d: 0. |
| 4 | 3 | 4c: 3 (the README snippet uses public API only). 4a, 4b: not tested. |
| 5 | 9 | 5a: 4 (this document, README section). 5b: 3 (job exists, no size assertion). 5c: 2 (`docs/instructions/docs.md`, `assets.md`). |


## 5. Plan (in order; each step names its rubric rows)

| # | Step | Who | Rows | Expected gain |
|:--|:---|:---|:--|--:|
| 1 | Delete the tag `archive/feat-harmony-before-message-rewrite` (`git push origin :refs/tags/archive/feat-harmony-before-message-rewrite`) | Owner (tag pushes are refused here) | 2a | +10 |
| 2 | Let one iOS run finish: no pushes to `feat/harmony` while it runs; fix what `SwiftPM build` reports | Sonnet session, then wait | 1a, 1b, 1d | +19 |
| 3 | Depend on the source mirror: `.package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", revision: <mirror commit of the pinned source commit>)` in `Package.swift` and in `Example-SPM`; record the mapping source commit → mirror commit | Sonnet session; mirror commit from CYLTabBarController's session if not synced | 2b | +7 |
| 4 | Move to `swift-tools-version: 6.1` and `traits: []` for CYLTabBarController (this library uses `CYLAnimatedItem`, no engine); keep the old minimum documented, or keep a `Package@swift-5.9.swift` | Sonnet session, after upstream's 6.1 manifest is at the pinned commit | 2c, 3d | +9 |
| 5 | Agree one URL (the mirror) and one revision with CYLTableViewPlaceHolder and CYLSearchViewController; add a three-package consumer to CI | Sonnet session + the other two sessions | 3a | +8 |
| 6 | Shrink the checkout: either a source mirror of this repository (`CollectionViewClassifyMenu-Swift`, only `Package.swift`, `CollectionViewClassifyMenu/`, `LICENSE`), or move the non-iOS folders out | Owner's decision first (a new repository) | 2d | +3 |
| 7 | Tests for resources and engines in `Example-SPM` (strings, images, XIB, privacy manifest; a Lottie-enabled variant) | Sonnet session | 4a, 4b | +12 |
| 8 | Size assertions in `scripts/spm-build.sh` (cold cache, fail above the row 2 limits) and a remote-URL consumer step | Sonnet session | 1c, 5b | +7 |

After steps 1–5 and 7–8 the expected score is 97; step 6 (the owner's choice) adds the last 3.


## 6. Instructions for the Sonnet session that writes the code

- Branch `feat/harmony` (PR #32). Read AGENTS.md, `docs/instructions/git.md`, this document and
  CYLTabBarController's `docs/Swift-Package-Slimming.md` and `docs/Swift-Package-On-Demand-Engines.md` first.
- Do one step per commit, in the order above; after each, update section 4 of this document (row, points, evidence: command and output).
- Never commit images (`docs/instructions/docs.md`); never rewrite history; never push tags.
- Keep `objectVersion = 46` in `Example-SPM` (the format of CYLTabBarController's own SwiftPM demo).
- Do not push while waiting for the iOS run of step 2: a newer push cancels it.
- Report each number with its conditions (Xcode version, cold cache, URL or path consumer).
