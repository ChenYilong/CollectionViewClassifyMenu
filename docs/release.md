# Release

How a version of CollectionViewClassifyMenu is released, and how integrators depend on it. Added 2026-12-02 for the first release,
`1.0.0` (owner's request: "合并到master 打tag，复制cyltabbar里的脚本改造为本仓库的发布脚本，发布新版本。并通知集成方以版本方式依赖").

## Steps

Swift Package Manager first (2026-12-04, owner's request: "修改本仓库发布脚本，请完成iOS 由cocoapods迁移spm后，继续flutter的类似发布脚本spm迁移。").

0. **Choose a version that is not below CYLTabBarController's** (owner's rule, 2026-12-16): `s.version` in line 3 of
   [CYLTabBarController.podspec on master](https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3) is the
   floor, on every platform (the tag's version is the version of all of them). `bash scripts/check-version-floor.sh <x.y.z>` checks it;
   `bump`, `release.sh`, `release.yml` and `publish-platforms.yml` run it too, and an unreadable floor stops the release
   (docs/instructions/ci-cd.md, "A release is never below CYLTabBarController's version"). While this project is at 1.0.x, the next
   release is therefore 1.101.2 or higher.
1. On a branch with an open pull request to `master`: `scripts/release-version.sh bump <x.y.z>` (see "Where the version lives"),
   add the version's notes to `flutter/cyl_tag_list/CHANGELOG.md`, commit, let CI pass (the `shellcheck` job runs the release
   scripts on the pull request).
2. Merge the pull request (merge commit).
3. `scripts/release.sh <x.y.z>` (run the dry run of the note below first): checks the versions in the merge commit, first syncs the source
   mirror `CollectionViewClassifyMenu-Swift` (master and the same tag), then tags `origin/master`, pushes the tag, checks that
   **both repositories** have it (`scripts/check-release-tags.sh <x.y.z>`; a release is not done without it) and packs the Flutter plugin against that mirror tag
   (`build/flutter-release/cyl_tag_list-<x.y.z>.tar.gz`). Pushing the tag by hand also works: the workflow below does the rest.
   Dry run: `scripts/release.sh <x.y.z> --dry-run` checks the floor, the versions in the merge commit and whether origin
   has the tag; nothing is synced, tagged or pushed. It does not run on Windows (`tar` cannot create the symlink in
   `.example-packages`).
4. `.github/workflows/release.yml` (adapted from CYLTabBarController's) runs on the tag:
   - `scripts/release-version.sh check <tag>`: every file names the tag's version;
   - creates the GitHub Release with generated notes;
   - `spm-mirror` job: syncs the mirror's `master` to the tag's commit and tags it with the same version (`scripts/sync-spm-mirror.sh`, a re-run is
     a no-op). Needs the repository secret `SPM_MIRROR_TOKEN` (or `SWIFT_MIRROR_TOKEN`), a token with `contents: write` on the mirror (the workflow's own token cannot push to
     another repository); without it the job fails with the command to run by hand;
   - `flutter-package` job (after the mirror): `scripts/flutter-release.sh <tag>` builds the plugin package, runs
     `flutter pub publish --dry-run` and attaches the tarball to the Release; `flutter pub publish` only when the repository
     variable `PUB_DEV_ENABLED` is `true`;
   - no CocoaPods job: CI keeps no CocoaPods command (owner, 2026-12-04), and the trunk is read-only (below): the git tag is the
     release. The podspec stays for existing users, who reference the tag (`:git` + `:tag`).

## Where the version lives

`scripts/release-version.sh get | check <v> | bump <v>` reads and writes all of them; `check` names each file that differs.

| File | Field | Read by |
|:--|:--|:--|
| `CollectionViewClassifyMenu.podspec` | `s.version` (the reference for `get`) | existing CocoaPods users (`:tag =>`) |
| `README.md` | the SwiftPM line `CollectionViewClassifyMenu-Swift.git", from: "<v>"` (README shows no Podfile) | integrators |
| `flutter/cyl_tag_list/pubspec.yaml` | `version:` | Flutter (pub) |
| `flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu.podspec` | `s.version` | Flutter apps that still use CocoaPods |

SwiftPM itself has no version field: a version is the tag, on this repository and on the mirror.

## Flutter plugin

The Flutter counterpart of the SwiftPM mirror. Inside this repository the plugin's Swift package
(`flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu/Package.swift`) reaches the core by a local path (`path: "../../../.."`), so the example
builds against the current sources, and a `git:` dependency on this repository (with `path: flutter/cyl_tag_list`) keeps working.
A package published on its own (pub.dev, the Release tarball) has no repository around it, so `scripts/flutter-release.sh`:

1. takes the plugin's tracked files at the tag (`git archive`) and checks the versions;
2. rewrites that dependency to `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", exact: "<v>")`
   and the product's package to `CollectionViewClassifyMenu-Swift` (`exact:`: the plugin and the core are released together);
3. fails when a Swift package path still leaves the plugin (only `../FlutterFramework`, which Flutter generates, may), when
   `pubspec.yaml` has a path dependency or `publish_to: none`, or when the plugin has no `LICENSE`;
4. checks that the mirror has the tag (skipped with `--no-remote`, as in the pull-request check) and runs
   `flutter pub publish --dry-run` when Flutter is installed;
5. packs `<out>/cyl_tag_list-<v>.tar.gz` and leaves an unpacked copy next to it (the folder pub.dev publishes from).

The plugin takes the library's version from 1.0.2 on (it was `0.0.1`). Since 2026-12-06 the example app builds with Swift Package Manager
(`enable-swift-package-manager: true`, no Podfile); the plugin's manifest resolves Flutter's symbolic link to find the
repository, and `flutter-release.sh` removes those lines from the release package.

TODO (owner): pub.dev publishing needs the package `cyl_tag_list` created on pub.dev by the owner's account, automated
publishing enabled for `ChenYilong/CollectionViewClassifyMenu` with the tag pattern `{{version}}`, then the repository variable
`PUB_DEV_ENABLED=true`. The Android part of the published plugin uses `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0` from Maven; check that it is
published before the first pub.dev release. Not verified here: `flutter pub publish --dry-run` (no Flutter in this Linux session; the
release workflow runs it).

## Why there is no CocoaPods trunk step

The CocoaPods trunk is read-only since 2026-12-02 and accepts no new versions (reported by the CYLTabBarController session,
2026-12-04), so `pod trunk push` fails (the former `scripts/pod-lint.sh` with its `push` command is removed), by hand as well as in CI. Before that, the podspec could not be
pushed anyway: it depends on `CYLAnimatedItem`, and CYLAnimatedItem, CYLBadge and CYLUtils were never on the trunk (checked
2026-12-02). A release is the git tag: SwiftPM users take the mirror's tag, CocoaPods users the `:git` + `:tag` line below.

## How integrators depend on a version

| Package manager | Line | Why |
|:--|:--|:--|
| CocoaPods | `pod 'CollectionViewClassifyMenu', :git => 'https://github.com/ChenYilong/CollectionViewClassifyMenu.git', :tag => '1.0.2'`, plus CYLAnimatedItem, CYLBadge and CYLUtils from CYLTabBarController at the commit that version's Podfile names (`543073de` for 1.0.0) and `pod 'CYLDeallocBlockExecutor', '~> 1.4'` | Not on the trunk yet (above). |
| SwiftPM | `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", from: "1.0.2")` | The mirror holds the sources only (tag `1.0.1` = master `6894ec44`, `scripts/sync-spm-mirror.sh`): a cold resolve is about 8 MB. `from:` works since 1.0.1 (`from: "1.100.1"` on the tab bar mirror); 1.0.0 named the tab bar mirror by revision, which SwiftPM refuses in a version-resolved package. |

`'~> 1.0'` for CocoaPods is not possible: the trunk takes no new versions.

## Versions

| Version | Commit | CYLTabBarController | SwiftPM mirror | CYLDeallocBlockExecutor |
|:--|:--|:--|:--|:--|
| 1.0.0 | `639a2cca` (merge commit of PR #32) | `543073de` | `CYLTabBarController-Swift` `65c6160c` (revision) | `~> 1.4` (1.4.0) |
| 1.0.1 | `6894ec44` (merge commit of PR #45) | pods: `543073de`; SwiftPM: mirror `1.100.1` (`d5c62923`) | `CYLTabBarController-Swift` `from: "1.100.1"` | `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"` (through the tab bar mirror) |
| 1.0.2 | `52264971` (merge commit of PR #60) | pods: `543073de`; SwiftPM: mirror `from: "1.100.1"` (resolves 1.100.2) | `CYLTabBarController-Swift` `from: "1.100.1"` | `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"` (through the tab bar mirror) |
| 1.0.3 | `f4b82051` (merge commit of PR #62) | SwiftPM: mirror `from: "1.100.2"` (pods: the podspec says `s.dependency 'CYLAnimatedItem'` with no version; checked with `git show <tag>:CollectionViewClassifyMenu.podspec`) | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0 (`993449020c4b`, resolved through the tab bar mirror; `git show <tag>:Package.resolved`) |
| 1.0.4 | `610c3289` (merge commit of PR #63) | SwiftPM: mirror `from: "1.100.2"` (pods: the podspec says `s.dependency 'CYLAnimatedItem'` with no version; checked with `git show <tag>:CollectionViewClassifyMenu.podspec`) | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0 (`993449020c4b`, resolved through the tab bar mirror; `git show <tag>:Package.resolved`) |
| 1.0.5 | `1f7751ad` (merge commit of PR #66) | SwiftPM: mirror `from: "1.100.2"` (pods: the podspec says `s.dependency 'CYLAnimatedItem'` with no version; checked with `git show <tag>:CollectionViewClassifyMenu.podspec`) | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0 (`993449020c4b`, resolved through the tab bar mirror; `git show <tag>:Package.resolved`) |
