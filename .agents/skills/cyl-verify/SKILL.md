---
name: cyl-verify
description: Build and verify the CollectionViewClassifyMenu app, the Example and the CocoaPods configuration; query CI through the GitHub MCP, never an unauthenticated curl; fetch git over HTTP/1.1 first.
---

# Verify changes

**Documents-only pushes skip the CI jobs (tag `ci-cd`).** Each workflow's `changes` job runs `scripts/ci-changes.sh <workflow>` (as CYLDeallocBlockExecutor; jobs carry the `if:` on the job, not on
their steps); when every file changed since the nearest commit with a green run of that workflow is a document (Markdown, `docs/`, `LICENSE`), the other
jobs show `skipped` within a minute, so there is nothing to wait for (when that code commit's run has not finished, CI runs
as for code; manual runs and renames into `docs/` always run CI). Never write a skip marker in a commit message.

**Before any CI/CD operation (tag `ci-cd`).** Read docs/instructions/ci-cd.md in full and the workflow files and scripts the
operation runs. Report a two-column Item / State table with the Local CI row first and the GitHub CI row (commit, gate) second.
Environments and workflow files are done with the owner's `gh` login (workflow scope) on this machine. pub.dev: the first
version by hand from the copy `scripts/flutter-release.sh <x.y.z> <dir> --ref <x.y.z>` builds, then the owner turns on
automated publishing (`https://pub.dev/packages/<package>/admin`, GitHub Actions, tag pattern `{{version}}`, environment off);
the session sets `PUB_DEV_ENABLED=true` with `gh variable set` and confirms it with `gh variable list`.

**While CI runs, verify locally (tag `ci-cd`, docs/instructions/ci-cd-local.md).** Every time you wait for a CI result, watch the
run for up to one hour and keep fixing CI errors (failed job log, reproduce, fix, push, watch again); meanwhile run the CI
jobs' own commands on this machine for the same commit and forward the jobs this machine cannot run (macOS jobs to a
`mac…` session). A push replaces a waiting (not started) macOS job of the same name (concurrency is per job): push fixes at once, bundle other commits. Report each job as
passed, failed (with the fix) or not run (why). The job-to-command table is in docs/instructions/ci-cd-local.md. Dry-run local CI to all green before GitHub CI reports, post the dry-run job table as a pull request comment, and for every GitHub-only failure find why local CI missed it and align the workflow or the local script (ci-cd-local.md, "Dry-run local CI to green"). Once green: advisor review (else the default model) as pull request review comments, then fix and reply to each (ci-cd.md, "After the dry run is green").

CI (`.github/workflows/ios.yml`, modelled on CYLTabBarController) runs the same
scripts on a macOS runner. Locally, on a Mac with Xcode (SwiftPM only: CI and the examples keep no CocoaPods command),
run the smallest checks relevant to the change (checked against commit `2e537dae`):

```sh
scripts/unit-tests.sh menu       # CollectionViewClassifyMenuTests
scripts/unit-tests.sh example    # Example (CYLTagListView API and README scenarios)
scripts/unit-tests.sh swift      # Example-Swift (pure Swift tag editor: new tags)
scripts/library-warnings.sh      # build + analyze; fails on warnings in the library sources
scripts/spm-lint.sh              # SwiftPM lint (replaces pod lib lint): manifest, resolve, device + simulator build
scripts/spm-build.sh             # SwiftPM build of Package.swift + Example-SPM (build and tests); fails over 60 MB of cloned repositories
scripts/cyl-tabbar-latest-commit.sh --check   # the CYLTabBarController pin is its newest commit (before building)
scripts/example-screenshots.sh   # simulator screenshots in build/screenshots/ (swift-*.png: Example-Swift)
shellcheck scripts/*.sh
```

The Linux jobs of CI have local twins that need no Xcode (`ios.yml` job `shellcheck` and step `Path length`, `localization.yml`):

```sh
bash scripts/check-path-length.sh 160
bash scripts/test-ci-changes.sh; bash scripts/test-ci-stale-runs.sh; bash scripts/test-sync-harmony-vendored.sh
v=$(bash scripts/release-version.sh get); bash scripts/release-version.sh check "$v"
bash scripts/flutter-release.sh "$v" "$TMPDIR/flutter-release" --ref HEAD --no-remote
python3 scripts/check-doc-comments.py          # checks only Class/*.h: the core has none left, so it checks 0 headers
bash scripts/check-conflict-markers.sh; python3 scripts/check-localization.py; python3 scripts/check-localization-ports.py
bash scripts/check-licenses.sh                 # not run by any workflow
```

`unit-tests.sh example|swift` also writes the screenshots the tests record (`CYLScreenshotCapturing`) to
`build/test-screenshots/<suite>/`; look at them and copy the ones the README shows to `assets/test-*.png`.
Stitch and label screenshots for `docs/` or the README with `.agents/skills/cyl-screenshots/SKILL.md`
(one column, two when taller than a phone screen; header and footer with the purpose and the test environment).

Apps built with the iOS 27 SDK (Xcode 27) must adopt the scene lifecycle, otherwise UIKit stops them at launch
(`_UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption`, "The test runner crashed before establishing
connection"). Both examples and both root demo apps (the hosts of `menu` and `tag`) have a scene delegate; test windows
join the app's scene (`CYLWindowHosting`). `simulator-id.sh` without a name may pick a new device type (such as
"iPhone Duo") whose tab bar is not at the bottom; pass "iPhone 17 Pro" to compare with earlier runs.

## Fix issues in the core first

- The core is the code published to a package registry: the CocoaPods pod / Swift package, the Maven / Gradle
  library (`android/merged/library`; `android/AndroidTagView` was removed in `2c2ec0c4`), the npm package
  `react-native/react-native-cyl-tag-list` (not its examples), the pub.dev plugins (not their `example/`), the ohpm HAR
  `harmony/classifymenu` (not `harmony/entry`) and the mini program packages. Everything else is the example layer.
- Fix every issue or bug in the core first, even one seen only in an example screenshot, so that every app using the
  library and every similar case is fixed. Look for the core cause (a default, a missing option, a layout or
  measurement rule, a missing localization or accessibility hook, a color that ignores the color mode) before
  touching the example.
- An example-layer fix is the worst option: only for a defect that really is in example code or data (a demo string,
  a demo page's own layout, a screenshot script), or when the core cannot fix it.
- When a core defect cannot be fixed in the core: ask the user first and say why (a third-party bug, a platform
  limitation, an API kept for compatibility).
- Record every example-layer fix in `docs/example-layer-fixes.md` (issue, files, why not in the core) and mention it in
  the issue's progress-table row. Full rule: AGENTS.md "Fix issues in the core first".

## Parity tables and the score loop

- Parity tables and the score loop (AGENTS.md "Parity tables and the score loop"): source API | description | counterpart (`TODO` by default); 100 when no `TODO` is left, 0 when all are; loop: match existing code, score, implement the `TODO` rows in the core first and show them in the example, score again, until 100; then the reverse table.
- Generated tables (`docs/android-ios-api.md`, `docs/android-api.md`) are regenerated by their scripts, never edited by hand.

## Bugs: record, screenshot, fix upstream

- Bugs (AGENTS.md "Bugs: record, screenshot, fix in CYLTabBarController's animated item"): record first, then screenshot, then fix; animation and icon + title bugs are fixed in CYLTabBarController's animated item component, not in the examples; a demo that needs more gets a new component API from CYLTabBarController.

## Running scripts

- **Run scripts with bash, not the interactive shell.** Shell scripts and multi-line command sequences run in bash:
  `bash path/to/script.sh`, or `bash <<'EOF' … EOF` (or `bash -c '…'`) for an inline sequence; new scripts start with
  `#!/usr/bin/env bash` (a POSIX `#!/bin/sh` script is run with `sh` or `bash`, never sourced into zsh). The
  interactive shell on macOS is zsh, which behaves differently: it does not split an unquoted `$var` into words
  (`box="10 20 30 40"; set -- $box` gives one argument, so a measurement over `$box` silently reads one value), a
  variable holding a command with its arguments (`hdc="hdc -t 127.0.0.1:5563"; $hdc shell …`) fails with "no such
  file or directory", and a glob that matches nothing aborts the whole command. The error this rule prevents: "zsh
  doesn't split $box into words either. Running the same measurement as a bash script." Keep a command with
  arguments in a wrapper script or a bash array (`hdc=(hdc -t 127.0.0.1:5563); "${hdc[@]}" shell …`), never in a
  string variable.

## Environments

| Where | System | Xcode | How |
| --- | --- | --- | --- |
| GitHub CI/CD (default) | macOS 26 runner (`macos-26`, Apple Silicon) | the image's default Xcode 26.x | `.github/workflows/ios.yml`: `runs-on: ${{ vars.MACOS_RUNNER \|\| 'macos-26' }}` |
| GitHub CI/CD, other runner | the repository variable `MACOS_RUNNER` (for example `xcode-27`, Xcode 27 preview) | that image's Xcode | Settings → Secrets and variables → Actions → Variables |
| Local run | macOS 27 (default assumption) | Xcode 27 | the scripts above, run directly on the Mac, with its Simulator |

- **Always check CYLTabBarController's workflow first** before changing a runner, an Xcode version, a simulator
  name or a setting that depends on them:
  <https://github.com/ChenYilong/CYLTabBarController/blob/master/.github/workflows/ios.yml>, and the same file at
  its newest commit over every branch (`cyl-dependency`):

  ```sh
  D=$(mktemp -d) && git clone -q --filter=blob:none https://github.com/ChenYilong/CYLTabBarController.git "$D"
  git -C "$D" show origin/master:.github/workflows/ios.yml | grep -nE 'runs-on|macos|xcode'
  git -C "$D" show "$(scripts/cyl-tabbar-latest-commit.sh | cut -d' ' -f1)":.github/workflows/ios.yml | grep -nE 'runs-on|macos|xcode'
  ```

  Keep this project's `ios.yml` on the same runner (today both use `macos-26`).
- **A local run** does not use GitHub CI/CD: it runs on the developer's Mac, starting Xcode and the iOS Simulator
  there. The runner rule does not apply; assume macOS 27 and Xcode 27, confirm with `sw_vers` and
  `xcodebuild -version`, and let `scripts/simulator-id.sh` pick a simulator this Xcode has (pass a name to choose
  one). Report the versions you actually used.
- A Linux container (such as a cloud agent session) has neither: it can only push and read the CI results and
  screenshots.

Report existing warnings and unavailable checks. For UI or layout changes,
also exercise reuse, section changes and narrow screen sizes in a simulator,
and attach the screenshots.

Every CI run that builds code must provide Example screenshots (the
`example-screenshots` artifact of the `Example screenshots` job in `ios.yml`,
no longer committed to a `ci-screenshots` branch: images stay out of this repository).
Download them, look at each screen and show them to the user. If they are
missing, fix the CI so it produces them; if that is impossible, explain why.

## Continued in other files

Read the file that covers your task; the sections were moved there word for word.

- [docs/instructions/skills/cyl-verify.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/instructions/skills/cyl-verify.md): Screenshots (build, CI/CD and local); Closing the task; Animation examples: playback controls (iOS and Android done 2026-11-14); Stop the simulator when the run is done; Dry-run local CI: simulators through mobai (simslim) first; Query CI through the GitHub MCP, never an unauthenticated curl; Git over HTTP/1.1 first
