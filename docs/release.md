# Release

How a version of CollectionViewClassifyMenu is released, and how integrators depend on it. Added 2026-12-02 for the first release,
`1.0.0` (owner's request: "合并到master 打tag，复制cyltabbar里的脚本改造为本仓库的发布脚本，发布新版本。并通知集成方以版本方式依赖").

## Steps

1. On a branch with an open pull request to `master`: `scripts/pod-lint.sh bump <x.y.z>` (sets `s.version` in
   `CollectionViewClassifyMenu.podspec`), update the version in the README install snippets, commit, let CI pass.
2. Merge the pull request (merge commit).
3. `scripts/release.sh <x.y.z>` (on the Mac): checks the tag against `s.version`, tags `origin/master`, pushes the tag and syncs the source
   mirror `CollectionViewClassifyMenu-Swift` (master and the same tag) in one go. Pushing the tag by hand also works: the workflow below
   syncs the mirror too.
4. `.github/workflows/release.yml` (adapted from CYLTabBarController's) runs on the tag:
   - `scripts/pod-lint.sh check-tag <tag>`: the tag must equal `s.version`;
   - creates the GitHub Release with generated notes;
   - `spm-mirror` job: syncs the mirror's `master` to the tag's commit and tags it with the same version (`scripts/sync-spm-mirror.sh`, a re-run is
     a no-op). Needs the repository secret `SPM_MIRROR_TOKEN`, a token with `contents: write` on the mirror (the workflow's own token cannot push to
     another repository); without it the job fails with the command to run by hand;
   - CocoaPods trunk (`scripts/pod-lint.sh push`, macOS) only when the repository variable `COCOAPODS_TRUNK_ENABLED` is `true`
     and the secret `COCOAPODS_TRUNK_TOKEN` is set.

## Why the CocoaPods trunk is off

The podspec depends on `CYLAnimatedItem`, and `pod trunk push` only accepts dependencies that are on the trunk. Checked
2026-12-02 (`cdn.cocoapods.org/all_pods_versions_*.txt`): CYLAnimatedItem, CYLBadge and CYLUtils are not on the trunk;
CYLTabBarController 1.99.9 and CYLDeallocBlockExecutor 1.4.0 are. Turn the trunk job on once CYLTabBarController publishes
those three pods.

## How integrators depend on a version

| Package manager | Line | Why |
|:--|:--|:--|
| CocoaPods | `pod 'CollectionViewClassifyMenu', :git => 'https://github.com/ChenYilong/CollectionViewClassifyMenu.git', :tag => '1.0.0'`, plus CYLAnimatedItem, CYLBadge and CYLUtils from CYLTabBarController at the commit that version's Podfile names (`543073de` for 1.0.0) and `pod 'CYLDeallocBlockExecutor', '~> 1.4'` | Not on the trunk yet (above). |
| SwiftPM | `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu.git", revision: "1.0.0")` | `from:` / `exact:` fail: this package depends on the `CYLTabBarController-Swift` mirror by revision (the mirror has no version tags), and SwiftPM refuses a version-resolved package with revision-based dependencies. `revision:` accepts a tag name (checked with Swift 6.2.1: `revision: "1.4.0"` resolves CYLDeallocBlockExecutor to `7c636dde`). |

`from: "1.0.0"` for SwiftPM and `'~> 1.0'` for CocoaPods become possible when the mirror is tagged and the CYLAnimatedItem pods are
on the trunk.

## Versions

| Version | Commit | CYLTabBarController | SwiftPM mirror | CYLDeallocBlockExecutor |
|:--|:--|:--|:--|:--|
| 1.0.0 | merge commit of PR #32 (filled in after the merge) | `543073de` | `CYLTabBarController-Swift` `65c6160c` | `~> 1.4` (1.4.0) |
