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


## 2. This repository today (measured 2026-12-02, `feat/harmony`; steps 3, 4, 7 and 8 of section 5 written the same day, not built yet)

| Item | State | Evidence |
|:---|:---|:---|
| Core as a Swift package | Yes: root `Package.swift` (tools **6.1**, `swiftLanguageModes: [.v5]` because tools 6 would default to the Swift 6 language mode, iOS 15), product `CollectionViewClassifyMenu`, resources through `Bundle.module`. | `Package.swift`; `CYLMenuResources.swift` (`#if SWIFT_PACKAGE`). |
| Dependency | The source mirror `CYLTabBarController-Swift`, `revision: e7819427f7fd5e978274bb33235eaae1bc8de10d` ("Sync from CYLTabBarController@e700ee14"), `traits: []`, product `CYLAnimatedItem` only. Every other pin is `e700ee14` (the mirror has its own commit IDs). | `Package.swift`; `git ls-remote` of the mirror. |
| Own history | Rewritten 2026-12-02 without document images: branches 1.31 GiB → 35.9 MiB of pack. | `docs/issue-progress.md`. |
| Own clone today | **Still about 1.3 GB**: the tag `archive/feat-harmony-before-message-rewrite` keeps the old history (the session proxy refuses tag pushes). | `git ls-remote --tags origin`. |
| What SwiftPM checks out of this repository | The whole tree, 52.2 MB, of which the package needs 5.9 MB (`Package.swift` + `CollectionViewClassifyMenu/`); the rest is `harmony/` 20.7 MB, `react-native/` 6.9 MB, `docs/`, `android/`, mini program, Flutter, examples. | `git archive HEAD \| wc -c`. |
| What SwiftPM fetches for CYLTabBarController | The source mirror: `git clone --mirror` of `CYLTabBarController-Swift` is 2684 KB (`du -sk`, measured here 2026-12-02); `CYLDeallocBlockExecutor` 40516 KB the same way; together about 43 MB against the 60 MB limit of `scripts/spm-build.sh`. Measured with git, not yet by SwiftPM in CI. | `git clone -q --mirror <url> x.git; du -sk x.git`. |
| Lottie | `traits: []` on the mirror dependency (the mirror's manifest, tools 6.1, has trait `Lottie` on by default), so this library alone downloads no lottie-spm. An app that depends on the `CYLTabBarController` product gets the default trait; SwiftPM unions the traits. Not verified in CI yet. | Mirror `Package.swift`; `Package.swift`. |
| Build check | `scripts/spm-build.sh` + CI job `SwiftPM build` (root package from a clean copy, then `Example-SPM` build and tests); now also prints `du -sk` of `repositories/` and `checkouts/` after each step and fails above 60000 KB for the library step. Passed on `2929a002` (run 46818313541), with the remote-URL consumer step. | `.github/workflows/ios.yml`; `scripts/spm-build.sh`; runs on PR #32. |
| SwiftPM example | `Example-SPM/CYLSPMExample.xcodeproj`: an app on SwiftPM only (the mirror, default traits + this library), 2 integration tests and 3 resource test classes (strings in three languages, images, privacy manifest; 9 tests). The first two built and ran once in CI; the resource tests never ran. | `Example-SPM/`. |
| README | Section "Swift Package Manager" (bilingual): minimum Swift tools 6.1 / Xcode 16.3, the mirror, one URL and revision for apps that also use CYLTabBarController. | `README.md`. |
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


## 4. Score on 2026-12-02: 69 / 100 verified (CI run 46818313541, commit `2929a002`); not accepted yet (2a and 3a fail)

Evidence: the `SwiftPM build` job of <https://github.com/ChenYilong/CollectionViewClassifyMenu/actions/runs/46818313541>
(job 143247425308, macOS runner, cold cache per step). Its log:

```
library: resolved CYLTabBarController-Swift e7819427f7fd5e978274bb33235eaae1bc8de10d
library: repositories/ 42876 KB, checkouts/ 16320 KB
library: succeeded, 0 warning lines
example: repositories/ 136232 KB, checkouts/ 16608 KB
example: succeeded, 0 warning lines
Executed 14 tests, with 0 failures (0 unexpected)
consumer: https://github.com/ChenYilong/CollectionViewClassifyMenu.git at 2929a002b1a0678b49bfa2df2bfaeb9b85f9c5de
consumer: repositories/ 304668 KB, checkouts/ 71484 KB
consumer: succeeded, 0 warning lines
```

| Row | Points | Evidence and what is missing |
|:--|--:|:--|
| 1 | 25 | 1a 8, 1b 8 (14 tests, 0 failures), 1c 6 (the remote-URL consumer builds), 1d 3 (0 warning lines in every step). |
| 2 | 17 | 2a 0: this repository's share is 304668 − 42876 = 261792 KB (about 256 MB), see "Why this repository is still 256 MB" below. 2b 10: the library step's whole `repositories/` is 42.9 MB (mirror 2.7 MB + CYLDeallocBlockExecutor 40 MB). 2c 5: no engine package (lottie-spm alone would add about 120 MB to that 42.9 MB). 2d 2: checkout share 71484 − 16320 = 55164 KB (about 54 MB). |
| 3 | 8 | 3a 0 (needs the other sessions). 3b 4 (only through CYLTabBarController-Swift). 3c 0: upstream's newest commit `0e9d4603` is newer than the pinned `e700ee14` and is not in the mirror yet (its session syncs the mirror first). 3d 4 (minimum Swift tools 6.1 documented in the README). |
| 4 | 9 | 4a 6: strings, images, both XIBs and the privacy manifest each have a test class in `Example-SPM`, all executed. 4b 0: no Lottie-enabled variant. 4c 3. |
| 5 | 10 | 5a 4, 5b 4 (`repositories/` limit asserted, consumer step in CI), 5c 2. |

### Why this repository is still 256 MB (measured 2026-12-02 with git)

SwiftPM fetches every ref (`git clone --mirror`). Measured on a bare repository:

| What is fetched | Size |
|:--|--:|
| Every branch only | 69 MB |
| Branches and tags | 227 MB |
| Everything SwiftPM fetches (adds `refs/pull/*`) | 256 MB |

- **The tag `archive/feat-harmony-before-message-rewrite`** reaches 722 images (`docs/assets`, `assets/`) from before the history
  rewrite; no branch reaches any image. Deleting it removes about 158 MB. Tag pushes are refused from these sessions, so the owner runs
  `git push origin :refs/tags/archive/feat-harmony-before-message-rewrite` (plan step 1).
- **`refs/pull/*/head`** of the old pull requests (#31 to #42) still hold about 750 images each (about 30 MB more). GitHub does not let
  a repository change these refs; only GitHub Support can remove them (owner's decision).
- After the tag is gone the share should be about 100 MB (2a: 5 points); 10 points (≤ 40 MB) also needs the `refs/pull` cleanup or a
  source mirror of this repository (plan step 6).


### Repin to mirror `65c6160c` (2026-12-02, source `543073de`)

`Package.swift` and `Example-SPM` move from mirror `e7819427` (source `e700ee14`) to `65c6160c24d3fe58b4c4ba5645d1471832d9eaca`
("Sync from CYLTabBarController@543073de", mirror branch `feat/harmony-animated-item-engines`; the mirror's `master` still has the
old 5.9 manifest, so a revision is used, not a branch). The only change between them is the mirror's own dependency
`CYLDeallocBlockExecutor` `revision: 1131f555` → `from: "1.4.0"` (tag `1.4.0` = `7c636dde`, the commit the Podfiles pin), so this
package and CYLSearchViewController's `from: "1.4.0"` can now resolve together. Cold resolve with Swift 6.2.1 on Linux:

| Graph | Result | Repositories |
|:--|:--|:--|
| This package alone | passes, 7.4 s; CYLTabBarController-Swift `65c6160c`, CYLDeallocBlockExecutor `1.4.0` | 2 756 KB + 41 608 KB |
| This package + a stand-in for CYLSearchViewController (mirror `65c6160c` with default traits, CYLDeallocBlockExecutor `from: "1.4.0"`) | passes | adds lottie-spm (the stand-in's default trait `Lottie`) |

The stand-in is not CYLSearchViewController's real manifest; row 3a scores only when the real three-package consumer resolves.

Owner's approval (2026-12-02): this pin, mirror `65c6160c` (source `543073de`), is approved. `ee8ed370`, named by
CYLSearchViewController, is an ancestor of `543073de` with identical package sources and has no mirror commit, so the shared revision is `65c6160c`.


### Example-SPM with `traits: []` (2026-12-02, request from CYLTabBarController's session)

Example-SPM referenced the mirror directly from its Xcode project. An Xcode package reference cannot name traits, so that
reference turned on the mirror's default trait `Lottie` and downloaded lottie-spm: the example step measured
`repositories/ 136232 KB` against 42876 KB for the library (run 46818313541). Example-SPM now gets the tab bar through a local
package, `Example-SPM/CYLSPMExampleDependencies` (product `CYLSPMExampleTabBar`, `@_exported import CYLTabBarController`), which
declares the same mirror URL and revision with `traits: []`; the Xcode project has no remote reference left, so the graph has
one mirror URL. Cold resolve of that graph (root package + the local package, Swift 6.2.1, new cache, no `Package.resolved`):
passes in 5 s; CYLTabBarController-Swift `65c6160c` 2 684 KB + CYLDeallocBlockExecutor `1.4.0` 40 296 KB = 42 984 KB, no
lottie-spm. `scripts/spm-build.sh` now asserts the 60 MB limit for the example step too.

### Source mirror of this repository (2026-12-02, owner approved; plan step 6)

`scripts/sync-spm-mirror.sh [<branch>]`, ported from CYLTabBarController's, copies `Package.swift`, `CollectionViewClassifyMenu/` and
`LICENSE` of a pushed branch into the same-named branch of `ChenYilong/CollectionViewClassifyMenu-Swift` ("Sync from
ChenYilong/CollectionViewClassifyMenu@<sha>"), never forcing; `CYL_SPM_MIRROR_TAG=<x.y.z>` also tags the mirror commit. Dry run against
a local bare repository: the mirror is 5.1 MB, a second run pushes nothing, and a cold consumer of it at a tag name resolves with
`repositories/` = 48 100 KB (mirror 5 116 KB + CYLTabBarController-Swift 2 684 KB + CYLDeallocBlockExecutor 40 296 KB), against
304 668 KB for a consumer of this repository's URL (run 46818313541).

Waiting on the owner: create the empty repository `ChenYilong/CollectionViewClassifyMenu-Swift` (sessions cannot create
repositories), then a session with push access to it runs the script for `master` (and with `CYL_SPM_MIRROR_TAG=1.0.0` after the
release). Then README and `docs/release.md` point SwiftPM users at the mirror.

Also fixed: `Package.swift` excluded only some files of the demo app's folder `Class/Other/Symtem`; its `Images.xcassets` (launch
images) and `LaunchArt@3x.png` were not excluded, and SwiftPM processes asset catalogs on Apple platforms. The whole folder is excluded
now, as in the podspec.

The tag `archive/feat-harmony-before-message-rewrite` (about 158 MB): deleting it through the API was refused by the session proxy
(HTTP 403); the owner runs `git push origin :refs/tags/archive/feat-harmony-before-message-rewrite`.

## 5. Plan (in order; each step names its rubric rows)

| # | Step | Who | Rows | Expected gain | Status (2026-12-02) |
|:--|:---|:---|:--|--:|:--|
| 1 | Delete the tag `archive/feat-harmony-before-message-rewrite` (`git push origin :refs/tags/archive/feat-harmony-before-message-rewrite`) | Owner (tag pushes are refused here) | 2a | +10 | Open (owner) |
| 2 | Let one iOS run finish: no pushes to `feat/harmony` while it runs; fix what `SwiftPM build` reports | Sonnet session, then wait | 1a, 1b, 1d | +19 | Done: run 46818313541 |
| 3 | Depend on the source mirror: `.package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", revision: <mirror commit of the pinned source commit>)` in `Package.swift` and in `Example-SPM`; record the mapping source commit → mirror commit | Sonnet session; mirror commit from CYLTabBarController's session if not synced | 2b | +7 | Verified in CI (run 46818313541). Mirror commit `e7819427f7fd5e978274bb33235eaae1bc8de10d` = source `e700ee14` |
| 4 | Move to `swift-tools-version: 6.1` and `traits: []` for CYLTabBarController (this library uses `CYLAnimatedItem`, no engine); keep the old minimum documented, or keep a `Package@swift-5.9.swift` | Sonnet session, after upstream's 6.1 manifest is at the pinned commit | 2c, 3d | +9 | Verified in CI (tools 6.1, `traits: []`, `swiftLanguageModes: [.v5]`); no `Package@swift-5.9.swift`, the minimum is documented in the README |
| 5 | Agree one URL (the mirror) and one revision with CYLTableViewPlaceHolder and CYLSearchViewController; add a three-package consumer to CI | Sonnet session + the other two sessions | 3a | +8 | Partly: this package moved to mirror `65c6160c` (2026-12-02) and resolves cold with a stand-in for CYLSearchViewController's requirements; the real three-package resolve waits for CYLSearchViewController and CYLTableViewPlaceHolder to use the same mirror URL and revision |
| 6 | Shrink the checkout: either a source mirror of this repository (`CollectionViewClassifyMenu-Swift`, only `Package.swift`, `CollectionViewClassifyMenu/`, `LICENSE`), or move the non-iOS folders out | Owner's decision first (a new repository) | 2d | +3 | Open (owner's decision) |
| 7 | Tests for resources and engines in `Example-SPM` (strings, images, XIB, privacy manifest; a Lottie-enabled variant) | Sonnet session | 4a, 4b | +12 | Partly: strings, images, XIB and privacy manifest tests pass in CI (run 46818313541); the Lottie-enabled variant (4b) open |
| 8 | Size assertions in `scripts/spm-build.sh` (cold cache, fail above the row 2 limits) and a remote-URL consumer step | Sonnet session | 1c, 5b | +7 | Done, verified in CI (run 46818313541): size assertion; remote-URL consumer step (1c, 2026-12-02: a fresh package depends on this repository by URL at the pushed commit, `CYL_SPM_CONSUMER_REVISION`, and builds `CYLFilterBaseController` and a core string). Also added: `CYLSPMExampleCoreNibsTests` (both XIBs are compiled into `Bundle.module`, the filter panel loads with its outlets, the header nib instantiates) |

After steps 1–5 and 7–8 the expected score is 97; step 6 (the owner's choice) adds the last 3.


## 6. Instructions for the Sonnet session that writes the code

- Branch `feat/harmony` (PR #32). Read AGENTS.md, `docs/instructions/git.md`, this document and
  CYLTabBarController's `docs/Swift-Package-Slimming.md` and `docs/Swift-Package-On-Demand-Engines.md` first.
- Do one step per commit, in the order above; after each, update section 4 of this document (row, points, evidence: command and output).
- Never commit images (`docs/instructions/docs.md`); never rewrite history; never push tags.
- Keep `objectVersion = 46` in `Example-SPM` (the format of CYLTabBarController's own SwiftPM demo).
- Do not push while waiting for the iOS run of step 2: a newer push cancels it.
- Report each number with its conditions (Xcode version, cold cache, URL or path consumer).


## 7. Local verification while CI ran (2026-12-02, `5ec44fbf`; rule `ci-cd`)

Run on Linux (Ubuntu 24.04) from a copy holding only `Package.swift` and `CollectionViewClassifyMenu/`, as `scripts/spm-build.sh`
does; cold `.build`, no `Package.resolved`. Linux cannot build UIKit code, so this checks the manifest and the dependency graph
only; the iOS build stays with CI.

| Toolchain | `swift package dump-package` | `swift package resolve` | Repositories downloaded (`du -sk .build/repositories/*`) | Binary artifacts |
|:---|:---|:---|:---|:---|
| Swift 6.1.2 | passes | passes, 26.5 s | CYLDeallocBlockExecutor 40 224 KB, CYLTabBarController-Swift 2 684 KB, **lottie-spm 93 380 KB, rive-ios 26 212 KB** | Lottie and RiveRuntime XCFrameworks downloaded |
| Swift 6.2.1 | passes | passes | CYLDeallocBlockExecutor 40 236 KB, CYLTabBarController-Swift 2 688 KB | none (4 KB) |

- `traits: []` and the identity `CYLTabBarController-Swift` in `.product(package:)` are accepted by both.
- Resolved: CYLTabBarController-Swift `e7819427f7fd5e978274bb33235eaae1bc8de10d`, CYLDeallocBlockExecutor `1131f555`.
- **Swift 6.1 does not prune dependencies of disabled traits; Swift 6.2 does.** So the minimum to resolve is Swift 6.1
  (Xcode 16.3), and the small download (about 43 MB) needs Swift 6.2 (Xcode 26). CI's `macos-26` runner has Xcode 26, so the
  60 MB limit of `scripts/spm-build.sh` should pass there; with Swift 6.1 the library step would be about 162 MB.
- Rubric, verified locally (resolve only): 2b CYLTabBarController's share 2.7 MB (10), 2c no engine package with Swift 6.2 (5).

## Dependency references (2026-12-03)

Output of `git grep -nE "https://github.com/ChenYilong/[A-Za-z-]+\.git|:commit|:tag =>|revision:|from: \""` over the iOS manifests (podspec, Package.swift, Podfiles), at the commit of the pull request that added this section:

```text
CollectionViewClassifyMenu.podspec:10:  s.source       = { :git => 'https://github.com/ChenYilong/CollectionViewClassifyMenu.git', :tag => s.version.t
Example-SPM/CYLSPMExampleDependencies/Package.swift:20:        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git",
Example-SPM/CYLSPMExampleDependencies/Package.swift:21:                 from: "1.100.1",
Example-Swift/Podfile:6:CYL_TAB_BAR = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
Example-Swift/Podfile:7:                :tag => '1.100.0' }
Example-Swift/Podfile:10:CYL_ANIMATED_ITEM = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
Example-Swift/Podfile:11:                      :tag => '1.100.0' }
Example/Podfile:10:CYL_TAB_BAR = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
Example/Podfile:11:                :tag => '1.100.0' }
Example/Podfile:14:CYL_ANIMATED_ITEM = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
Example/Podfile:15:                      :tag => '1.100.0' }
Example/Podfile:19:CYL_SEARCH = { :git => 'https://github.com/ChenYilong/CYLSearchViewController.git',
Example/Podfile:20:               :commit => '167d6f4bf500a1e166932195faf00ab0698889b0' }
Package.swift:44:        .package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git",
Package.swift:45:                 from: "1.100.1",
Podfile:6:CYL_TAB_BAR = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
Podfile:7:                :tag => '1.100.0' }
Podfile:10:CYL_ANIMATED_ITEM = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
Podfile:11:                      :tag => '1.100.0' }
flutter/cyl_tag_list/example/ios/Podfile:37:  cyl_tab_bar = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
flutter/cyl_tag_list/example/ios/Podfile:38:                  :tag => '1.100.0' }
react-native/react-native-cyl-tag-list/example/ios/Podfile:22:  cyl_tab_bar = { :git => 'https://github.com/ChenYilong/CYLTabBarController.git',
react-native/react-native-cyl-tag-list/example/ios/Podfile:23:                  :tag => '1.100.0' }
```

Reading:

- SwiftPM (`Package.swift`, `Example-SPM`): only the tab bar mirror `CYLTabBarController-Swift`, `from: "1.100.1"`; no `revision:` anywhere. CYLDeallocBlockExecutor-Swift comes through the tab bar mirror (`from: "1.4.0"`).
- Podspec: `s.dependency 'CYLAnimatedItem'` has no version or commit.
- Podfiles: the tab bar pods use the release tag `1.100.0` of the main repository (was a commit). The tag is the lowest pin possible until CYLAnimatedItem, CYLBadge and CYLUtils are on the CocoaPods trunk (checked 2026-12-03: not yet; the tab bar Release run is queued); then they become `pod 'CYLAnimatedItem'` without options.
- The one remaining `:commit` is `CYL_SEARCH` (CYLSearchViewController, `167d6f4b`) in `Example/Podfile`: the demo's search bar, waiting for that project's release.
