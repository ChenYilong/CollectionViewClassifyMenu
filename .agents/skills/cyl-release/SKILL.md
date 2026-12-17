---
name: cyl-release
description: Release rules for CollectionViewClassifyMenu - the version floor (a release is never below CYLTabBarController's master podspec s.version), the one-command release.sh, where the version lives, and which scripts and workflows enforce the floor on every platform. Use before choosing a version, bumping it, tagging, or changing a release script or workflow.
---

# Release

Full rules: `docs/instructions/ci-cd.md` (tag `ci-cd`; read it in full before any CI/CD operation) and `docs/release.md`.

## Choose the version: the floor

- Read `s.version` (line 3) of `CYLTabBarController.podspec` on the `master` branch of `ChenYilong/CYLTabBarController`
  (<https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3>). The new release version must be
  **greater than or equal to it**, on every platform (iOS, Android, HarmonyOS, Mini Program, Flutter, React Native), because all of
  them take the tag's version. Example: the line says `1.101.2`, so the release is `1.101.2` or higher, never `1.0.7`.
- Check: `bash scripts/check-version-floor.sh <x.y.z>` (exit 0 ok, 1 below, 2 not a version, 3 floor unreadable: stop, do not guess).
- It runs by itself in `scripts/release.sh`, `scripts/release-version.sh bump`, `scripts/publish-platforms.sh --publish`, and the
  `github-release` job of `release.yml` and the `check` job of `publish-platforms.yml`. It is not part of `release-version.sh check`,
  which `ios.yml` runs on every pull request.
- Tests: `bash scripts/test-version-floor.sh` (no network).

## Steps

1. `scripts/release-version.sh bump <x.y.z>` in a pull request (the floor is checked first), notes in `flutter/cyl_tag_list/CHANGELOG.md`.
2. Merge; then `scripts/release.sh <x.y.z>` (floor, version files, mirror, tag, both repositories checked, Flutter package).
3. The workflows publish the GitHub Release, the mirror tag and the registries; registry versions can never be replaced.

Changing a release script or workflow: read `docs/instructions/ci-cd.md` in full and the file first; `shellcheck scripts/*.sh`,
`actionlint` and the tests above must pass; a workflow file is pushed with the owner's `gh` login.
