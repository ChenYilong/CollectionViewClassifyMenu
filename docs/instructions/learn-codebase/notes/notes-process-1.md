# Notes: how the repository is built, released and maintained (area "process", part 1)

- Commit read: 2e537dae (master)
- Date: 2026-12-16
- State: unverified. Nothing was built, run or tested by reading, except the read-only checks named in each section
  (`release-version.sh`, `sync-core-images.py --check`, `check-licenses.sh`, `check-doc-comments.py`,
  `cyl-tabbar-latest-commit.sh --check`, `git ls-remote --tags`). A defect claim is a lead until checked in the current code.
- Read: `AGENTS.md`, `docs/instructions/{behavioral,ci-cd,git,dependencies,memory,...}.md`, `docs/learn-codebase/README.md` (sections
  1, 2, 8 and the rest for the mirror), all six workflows, every script header (full text of the release, mirror, CI-decision and
  lint scripts), `Package.swift`, the podspec, `Package.resolved`, the root files, `.claude-plugin/`, all twelve process skills,
  `docs/release.md`, `docs/Publishing-Platforms.md` (first part), `docs/skills/integrate-collectionviewclassifymenu/SKILL.md`.
- Not read in full: the long per-feature documents (headings only), `docs/issue-progress.md` (8231 lines), `docs/harmony*.md`,
  `release-ram.*` beyond the header, the Windows `.ps1` scripts, `README.md` beyond the SwiftPM and release rows.

## 1. Versions and the release train

| Item | Value | Source |
| --- | --- | --- |
| Version in the tree | 1.0.6 | `CollectionViewClassifyMenu.podspec:3`; `bash scripts/release-version.sh check 1.0.6` printed `ok` for the podspec, `README.md` (SwiftPM `from: "1.0.6"`, line 68), `flutter/cyl_tag_list/pubspec.yaml` and the Flutter plugin podspec |
| Latest release tag, source repository | 1.0.5 (`1f7751ad`, merge of PR #66, 2026-12-08) | `git tag`, `git ls-remote --tags` |
| Latest tag, mirror `CollectionViewClassifyMenu-Swift` | 1.0.5 | `git ls-remote --tags` (tags 1.0.2 to 1.0.5 listed) |
| Next release | 1.0.6 (unreleased). From 1.0.6 the registry package names change (owner's naming rule): pub.dev `cyl_collection_view_classify_menu`, npm `cyl-collection-view-classify-menu-react-native` and `-miniprogram`, ohpm `cyl-collection-view-classify-menu` | `docs/Publishing-Platforms.md`, `flutter/cyl_tag_list/pubspec.yaml:1`, package manifests |
| Minimum iOS | 15.0 | `Package.swift:22` (`.iOS(.v15)`), podspec line 9 |
| Swift tools version | 6.1 (Xcode 16.3); language mode Swift 5 (`swiftLanguageModes: [.v5]`); podspec `swift_version` 5.9 | `Package.swift:1,93`, podspec line 13 |

Release steps (`docs/release.md`, `scripts/release.sh`, `.github/workflows/release.yml`):

1. On a pull request branch: `scripts/release-version.sh bump <x.y.z>`. It writes the version into the podspec, the Flutter plugin's
   podspec, `README.md` (the `CollectionViewClassifyMenu-Swift.git", from: "<v>"` line) and `flutter/cyl_tag_list/pubspec.yaml`, then
   runs `check`. Add the notes to `flutter/cyl_tag_list/CHANGELOG.md`. CI's `shellcheck` job runs `release-version.sh check` and
   `flutter-release.sh ... --no-remote` on every pull request.
2. Merge with a merge commit.
3. `scripts/release.sh <x.y.z>` (on a Mac with git): checks the versions in `origin/master`'s own archive, syncs the mirror first
   (`sync-spm-mirror.sh master` with `CYL_SPM_MIRROR_TAG` and `CYL_SPM_MIRROR_SHA`), then tags `origin/master` and pushes the tag,
   then `check-release-tags.sh` (both repositories must list the tag), then builds the Flutter package against the mirror tag. A
   mirror failure stops it before any tag is pushed here. Never forces a push.
4. A tag `[0-9]+.[0-9]+.[0-9]+` triggers `release.yml` (jobs: GitHub Release with generated notes; `spm-mirror`, which needs the
   secret `SPM_MIRROR_TOKEN` or `SWIFT_MIRROR_TOKEN` and finds the tag already present when `release.sh` ran first; `flutter-package`,
   which attaches `cyl_tag_list-<tag>.tar.gz` and publishes to pub.dev only when the variable `PUB_DEV_ENABLED` is `true` and the
   version is not on pub.dev yet) and `publish-platforms.yml` (jobs `check`, Maven Central, npm React Native, npm Mini Program, all
   in the GitHub environment `release` with a required reviewer; `scripts/publish-platforms.sh`, which asks each registry first
   because versions cannot be replaced). Also `workflow_dispatch` with an existing tag.
5. No CocoaPods step: the trunk is read-only since 2026-12-02. The podspec stays for `:git` + `:tag` users. HarmonyOS (ohpm) is by hand.

Version files not bumped by `release-version.sh`: `react-native/react-native-cyl-tag-list/package.json` (0.1.0), the mini program package
(0.2.0), `harmony/classifymenu/oh-package.json5` (0.1.0), `android/merged/library` (property `classifymenuVersion`, default 0.1.0).
`publish-platforms.sh` takes the tag as the version for these at publish time (reading of the script header and
`publish-platforms.sh:98,139,165`; unverified by running).

## 2. SwiftPM manifest and dependency pins

`Package.swift` (read in full): one library product `CollectionViewClassifyMenu`, one target at `CollectionViewClassifyMenu/`, resources
`Resources/Localization` (process), the asset catalog, `Resources/CYLClassifyMenuImages.bundle`, `Resources/Privacy/PrivacyInfo.xcprivacy`
and `Resources/License` (copy); links UIKit, Accelerate and `sqlite3`; excludes the demo app files.

Exact dependency lines:

```swift
.package(url: "https://github.com/ChenYilong/CYLTabBarController-Swift.git", from: "1.100.2", traits: []),
.package(url: "https://github.com/ChenYilong/CYLDeallocBlockExecutor-Swift.git", from: "1.4.0")
```

Products used: `CYLAnimatedItem` (from the tab bar mirror) and `CYLDeallocBlockExecutor`. `Package.resolved` (origin hash `148c8039...`)
pins `cyltabbarcontroller-swift` 1.101.1 (`e94933c9`) and `cyldeallocblockexecutor-swift` 1.4.0 (`99344902`).

Newest tags on 2026-12-16 (`git ls-remote`): CYLTabBarController (main repository) 1.101.2 (`b10d4702...`); CYLTabBarController-Swift mirror 1.101.2
(`2a7b3d39...`); CYLDeallocBlockExecutor-Swift 1.5.2. So `from: "1.100.2"` resolves up to 1.101.2 for a consumer, while this repository's
committed `Package.resolved` stays at 1.101.1.

Podspec dependencies: `CYLAnimatedItem`, `CYLAnimatedItem/Engine`, `CYLDeallocBlockExecutor >= 1.4.0`; flag `CYL_ANIMATION_ENGINE_AVAILABLE`.

Other pins (read from the files):

| Place | Pin |
| --- | --- |
| `Example/CYLMenuExampleDependencies/Package.swift:25-26` | `CollectionViewClassifyMenu-Swift` `from: "1.0.1"` (the Example uses the released mirror), `CYLTabBarController-Swift` `from: "1.101.2"` with traits Lottie, Rive, PAG, SVGA, plus lottie-spm 4.5.1, rive-ios 6.29.0, pag-ios 4.5.106, SVGAPlayer-Lite 1.0.8 as direct dependencies |
| `Example-SPM/CYLSPMExampleDependencies/Package.swift`, `Example-Shared/CYLExampleDependencies/Package.swift` | `CYLTabBarController-Swift` `from: "1.100.2"` |
| React Native iOS traits package | `from: "1.101.2"` |
| Flutter example `pubspec.yaml:37` | `cyl_tab_bar_controller: 1.101.1` (hosted package) |
| `android/merged/library/build.gradle.kts:50`, two example `gradle.properties` | `cyl-animated-item:1.101.1`, `cylAndroidVersion=1.101.1` |
| `harmony/cyltabbar.pin` | `1.101.2+pr847 65cb3437...` |

`sh scripts/cyl-tabbar-latest-commit.sh --check` at this commit prints newest tag `1.101.2 b10d4702...` and exits 1 with five warnings
(Flutter pubspec, Android library, both `cylAndroidVersion`, `harmony/cyltabbar.pin`). CI runs it with `continue-on-error`, so it never
fails the job. The script does not read any SwiftPM `from:` line.

## 3. SwiftPM source mirror

`scripts/sync-spm-mirror.sh [branch]` (read in full): fetches the branch (HTTP/1.1), requires the commit to be an ancestor of
`origin/<branch>`, archives `Package.swift`, `CollectionViewClassifyMenu/`, `LICENSE` and, when the commit has them, `.agents/skills` and
`.claude-plugin`, clones the mirror (or inits it), deletes everything except `.git`, copies the archive, writes `README.md` from
`scripts/spm-mirror-README.md` (`@SHA@`, `@BRANCH@` replaced), commits `Sync from ChenYilong/CollectionViewClassifyMenu@<sha> (<branch>)`
(bot identity if the clone has none), pushes without force, and tags when `CYL_SPM_MIRROR_TAG` is set (an existing tag for the same source
commit is a no-op; for another commit it is an error). Not synced: `Package.resolved`, `docs/`, `scripts/`.

## 4. CI jobs and local equivalents

Workflows (`.github/workflows/`): `ios.yml` (jobs `changes`, `shellcheck`, `library`, `spm`, `spm-lint`, three `unit-tests-*`, `screenshots`),
`localization.yml` (`changes`, `check`), `miniprogram.yml` (`changes`, `test`; path-filtered), `screenshots.yml` (manual),
`release.yml`, `publish-platforms.yml`. Every macOS job has its own concurrency group (`ios-<ref>-<job>` or `ios-skip-<run id>-<job>`),
`cancel-in-progress: false`, `timeout-minutes: 45`, and runs on `vars.MACOS_RUNNER || 'macos-26'`.

Documents-only skip: `changes` runs `scripts/ci-changes.sh <workflow>` first (pull request: judged by its own changes since the merge base;
push: nearest of up to 50 ancestors with a green run of the same workflow, tested through all parents); every other job has
`needs: changes` and `if: needs.changes.outputs.code == 'true'` on the job. `scripts/ci-docs-only.sh` defines "document" (Markdown,
`docs/`, `LICENSE`), with `git diff --no-renames`. `scripts/ci-stale-runs.sh [--cancel]` lists pointless runs.

| CI job / step | Local equivalent (script read) |
| --- | --- |
| `Changes` > `Path length` | `bash scripts/check-path-length.sh 160` |
| `shellcheck` | `shellcheck scripts/*.sh`; `scripts/test-ci-changes.sh`, `test-ci-stale-runs.sh`, `test-sync-harmony-vendored.sh`; `release-version.sh get/check`; `flutter-release.sh <v> <dir> --ref HEAD --no-remote`; `check-doc-comments.py`; pin check |
| `Localization checks` | `check-conflict-markers.sh`, `check-localization.py`, `check-localization-ports.py`, the two `export_strings.py --check` |
| `Unit tests and data check` (mini program) | the export scripts with `--check`, `fetch-animation-resources.py PAGResources`, `fetch-cyltabbar.js`, `npm install && npm test`, `verify-package.js` |
| `Library build and analyze` | `scripts/library-warnings.sh` (Example-Swift, `generic/platform=iOS Simulator`; fails on any warning in `CollectionViewClassifyMenu/Class`) |
| `SwiftPM build` | `scripts/spm-build.sh` (root package, Example-SPM build and tests, remote-URL consumer; fails when the library step downloads more than 60000 KB) |
| `SwiftPM lint` | `scripts/spm-lint.sh` (manifest checks incl. iOS 15.0, Swift 5 mode, license resource; resolve; device and simulator builds with explicit modules) |
| `Unit tests (menu / example / swift)` | `scripts/unit-tests.sh menu|example|swift` (schemes `CollectionViewClassifyMenuTests`, `CYLMenuExample`, `CYLTagEditorExample`; three resolve attempts on network errors) |
| `Example screenshots` | `scripts/example-screenshots.sh` |

Not in any workflow: `scripts/check-licenses.sh`, `scripts/swift-api-check.sh` (baseline is the Objective-C API), `scripts/check-screenshots.py`
(a pre-commit check run by `check-branch-pr.sh`, exit 3), `scripts/sync-core-images.py --check`, `generate-places-db.py --check`,
`cross_platform_api.py --check`, `check-example-tag-radius.py`, `sync-harmony-vendored.sh --check` (only its test runs), `bilingual-docs.py`.
`lefthook.yml` is the unchanged lefthook sample (all lines comments).

## 5. Licenses, resources, root files

- Own code: MIT (`LICENSE`). The library ships `Resources/License/{LICENSE,THIRD-PARTY-NOTICES.md}` in its bundle (podspec line 36,
  `Package.swift:83`). Other packages: Android AAR `META-INF/classifymenu/` (`LICENSE`, `NOTICE`, `LICENSE-APACHE-2.0`); Flutter, React
  Native, ohpm and mini program roots (per `check-licenses.sh`).
- `bash scripts/check-licenses.sh` at this commit: exit 1, 3 errors: it still expects `android/AndroidTagView/androidtagview/...` (LICENSE,
  NOTICE, `build.gradle.kts`), which `2c2ec0c4` removed. Lead for the owner of the script.
- `python3 scripts/sync-core-images.py --check`: `53 / 53 copies match the iOS core`, exit 0 (ten `CORE_IMAGES`, launch art copies included).
- `.sonarcloud.properties` (automatic analysis): excludes `.agents/**`, the agent-settings folder, manifests without lock files, the vendored HarmonyOS
  modules, the mini program vendored folder and data, `docs/learn-codebase/**`; string tables skip the duplicate check.
- `.gitattributes`: LF for generated mini program data, `*.sh`, and two generated API tables. `.gitignore` is synced from CYLTabBarController
  before commits (rule in `docs/instructions/git.md`).
- `release-ram.sh` / `.ps1`: frees RAM by closing apps and restarting simulators and emulators (`--dry-run`, `--keep`, `--skip-gui`);
  not part of CI or release. Guide: `docs/Release-RAM.md`.
- `.claude-plugin/plugin.json` (version 0.1.0) lists five skills: `cyl-accessibility`, `ios-accessibility`, `accessibility-audit`,
  `uikit-accessibility-auditor`, `ios-localization`; `marketplace.json` names the marketplace `collectionviewclassifymenu` and the
  plugin `collectionviewclassifymenu-skills` (`source: "./"`).

## 6. Skills read and what was changed

All twelve process skills were read against the code. Edits (each verified against the file or command named in the run report):
`cyl-verify` (SwiftPM, not CocoaPods; `spm-build.sh`; Linux twins of the CI jobs; AndroidTagView removed), `cyl-dependency` (pins are release
tags and SwiftPM mirrors; table of pins; `--check` behaviour), `cyl-license` (AndroidTagView row removed; package names; check script state),
`cyl-resources` (launch art, check result), `cyl-commit` and `cyl-upstream` (AndroidTagView, pin check), `cyl-comments` (check script is a no-op
now), `cyl-screenshots` (Python stitcher, `Package.resolved`), `cyl-instructions` (tag list, line counts), `cyl-task-start` (advisor-first
questions), `cyl-simulator-cleanup` (no script shuts a simulator down). `cyl-release` does not exist at this commit and was not created.

## 7. Open leads (unverified; each a lead, not a fact about behaviour)

1. `AGENTS.md` has 203 lines; the file's own rule and `cyl-instructions` say 200 or fewer (`wc -l`).
2. `AGENTS.md` tag table (lines 22-44) has no rows for `ci-cd`, `resources`, `assets`, `instructions`, although the headings and files exist.
3. `scripts/check-licenses.sh` fails (section 5) and no workflow runs it; `cyl-license` and `docs/instructions/code.md:120` still list `android/AndroidTagView/...`.
   `android/merged/library/src/main/resources/META-INF/classifymenu/NOTICE` still says the library contains code translated from AndroidTagView and
   android-tagview, but `src/main/java` holds only `com/cyl/classifymenu` and `com/licrafter/tagview` (find over `*.kt`): the notice may now be stale.
4. `scripts/cyl-tabbar-latest-commit.sh --check`: (a) exits 1 today, (b) greps `ref: '<tag>'` in the Flutter pubspec although it now holds
   `cyl_tab_bar_controller: 1.101.1` (the check can never pass), (c) skips `Example/Podfile` and the Flutter Podfile (gone) and ignores all SwiftPM `from:` lines.
5. `scripts/check-doc-comments.py` globs `Class/*.h` only; the core has no header, so it checks 0 headers and passes. Swift public API comments are unchecked.
6. `docs/instructions/dependencies.md` lines 16-22 and 86-89 still describe Podfile commit pins as current ("Never a version number, `:branch` or `:tag`") next to the 2026-12-06 tag rule in `AGENTS.md:127`.
7. `scripts/example-screenshots.sh:4` header says "on a Mac with Xcode and CocoaPods"; the examples use SwiftPM. `scripts/publish-screenshots.sh` is unused by any workflow (`ios.yml` comment: screenshots stay in the run's artifact).
8. `docs/release.md` "Versions" table ends at 1.0.2 (tags 1.0.3 to 1.0.5 exist); `docs/Publishing-Platforms.md` status row says the version files say 1.0.2 and the newest tag is 1.0.1.
9. `.github/workflows/publish-platforms.yml:5` says "UNVERIFIED here: this workflow has never run", while `docs/Publishing-Platforms.md` records published versions through it (npm run 47722806264).
10. Package pins differ by place (section 2): `Package.resolved` 1.101.1, Flutter and Android 1.101.1, newest 1.101.2; CYLTabBarController-Swift `from: "1.100.2"` in the library manifest versus `from: "1.101.2"` in the Example.
11. `docs/skills/integrate-collectionviewclassifymenu/SKILL.md` links `Example/Podfile` (deleted in `65b7ab10`, line 60), says the tab bar tag is `1.101.1` "today", and uses `from: "1.0.5"` in its snippet while the tree is 1.0.6.
12. `README.md:82` says Swift 6.2 is needed to skip unused engine downloads; the integrate skill (line 154) records Swift 6.3 and calls the README line stale.
13. `docs/learn-codebase/README.md` section 10 says the first real sync and `#<tag>` pin form are not verified; still true at this commit (mirror has no `.agents/skills` before the first sync; not checked here).
