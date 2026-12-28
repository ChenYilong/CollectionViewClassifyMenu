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

**While CI runs, verify locally (tag `ci-cd`, docs/instructions/ci-cd.md).** Every time you wait for a CI result, watch the
run for up to one hour and keep fixing CI errors (failed job log, reproduce, fix, push, watch again); meanwhile run the CI
jobs' own commands on this machine for the same commit and forward the jobs this machine cannot run (macOS jobs to a
`mac…` session). A push replaces a waiting (not started) macOS job of the same name (concurrency is per job): push fixes at once, bundle other commits. Report each job as
passed, failed (with the fix) or not run (why). The job-to-command table is in docs/instructions/ci-cd.md. Dry-run local CI to all green before GitHub CI reports, post the dry-run job table as a pull request comment, and for every GitHub-only failure find why local CI missed it and align the workflow or the local script (ci-cd.md, "Dry-run local CI to green"). Once green: advisor review (else the default model) as pull request review comments, then fix and reply to each (ci-cd.md, "After the dry run is green").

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
Stitch and label screenshots for `docs/` or the README with `docs/instructions/skills/cyl-screenshots/SKILL.md`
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

## Screenshots (build, CI/CD and local)

The same rules as AGENTS.md, "CI/CD and Example screenshots":

- **Screenshots: where they go.** Every screenshot, from CI/CD and from local builds alike, is saved in the
  Git repository and shown in the related document in `docs/` (images in the image repository, `ChenYilong/ChenYilong` under `CollectionViewClassifyMenu/docs/assets/`, never in this repository); when no document fits,
  create one (the default is `docs/screenshots.md`). At the right moment, when you judge that the result looks as
  expected, update `README.md` with the newest images, in the matching section (create it if missing).
- **Screenshots: labels.** Every screenshot shown in `docs/` or `README.md` is labeled with:
  - the platform it ran on: iOS, Android, Flutter, React Native, HarmonyOS or Mini Program;
  - the environment: the operating system version, the simulator / emulator version, and the platform's SDK version
    (iOS, Android, Flutter, React Native, HarmonyOS or Mini Program SDK);
  - this repository's version number or commit URL;
  - the current time (when it was taken).
- **Screenshots: quality.** Use clear original images; never downscale or recompress them.
- **Screenshots: key moments.** Update the README images at key moments: for example when a `TODO` keyword or a
  `Linux` keyword can be removed, when a pull request can be merged, or when you judge the result as expected, with
  no bug and no open issue.
- **Screenshots: crop to the detail.** Screenshots in `README.md` show the key details, cropped; do not use
  full-screen captures unless necessary. Prefer one stitched image that shows several key details.
- **Screenshots: stitching layout.** Stitch in this order of preference: (1) stacked vertically, top to bottom, which
  reads best on a phone; (2) two columns, several rows; (3) last resort, side by side in one row, at most three
  columns per row. Correction (2026-11-12): the original request said both "prefer a horizontal layout" and "a horizontal stitch is the worst", which contradict each other; the user corrected it to vertical first.

## Closing the task

When the verification is done, mark the task's `TODO` entry in `docs/` done (AGENTS.md, "Task log in docs/") and
add the evidence: commits, test counts per suite, CI run and screenshots. An entry stays `TODO` while any step is
unverified, with the reason.

## Animation examples: playback controls (iOS and Android done 2026-11-14)

Every example page that shows animations, on every platform, offers "Play all" (each animation restarts from progress 0), a speed slider and a loop switch, combined into one playback strategy applied live (accessibility labels and values included); verify all three on the page. Change the core when an example needs it. Rule, pages and status: [docs/example-demo-rules.md](../../../example-demo-rules.md).

## Stop the simulator when the run is done

Before you run a simulator, read "Simulators and emulators: stop them when the work is done" in
`docs/instructions/sessions.md`. After the tests or screenshots, immediately terminate the app and shut the simulator down:
your own devices only (`xcrun simctl terminate <udid> <bundle id>`, `xcrun simctl shutdown <udid>`), by UDID, never
`shutdown all` or a broad `pkill`; boot again for the next run. Report "stopped: <udids>".

## Dry-run local CI: simulators through mobai (simslim) first

Owner's rule, 2026-12-18. Before a simulator run of a dry-run local CI, check `command -v simslim`; if it is missing,
`brew install mobai-app/tap/simslim` (on an Apple silicon Mac whose `brew` is the Intel one, run `/opt/homebrew/bin/brew`).
Slim each simulator the run boots (`simslim on <udid>`, or `auto` on iOS 18.5+), run the job, take the screenshots with
`xcrun simctl io <udid> screenshot` (`simslim` has no screenshot, install or launch command), then `simslim off <udid>` and shut the
device down. Say in the dry-run comment whether `simslim` was used. Full rule: `docs/instructions/ci-cd.md` ("Dry-run local CI: simulator work goes through mobai (simslim) first").

## Query CI through the GitHub MCP, never an unauthenticated curl

Owner's rule (2026-12-02; the full prompt is in `docs/issue-progress.md`, "every CI query prefers the GitHub MCP"). Why: in
CYLSearchViewController a background watcher polled `https://api.github.com/...` with curl, hit the unauthenticated rate limit
(60 requests per hour per IP, shared by every session on the machine), got an error body, and one version read the empty
answer as "all finished" and reported a false result; the same limit broke a branch-protection lookup. The GitHub MCP is
authenticated and was not limited.

- To read the state of CI (workflow runs, jobs, job logs, check runs, pull request status, branch protection, rulesets, run
  cancel or re-run), use the GitHub MCP tools first: `actions_list`, `actions_get`, `get_job_logs`, `pull_request_read`
  (`get_status`), `list_branches`, `actions_run_trigger`. Do not use curl, WebFetch or the unauthenticated REST API for this.
- curl against api.github.com is allowed only when the MCP cannot answer, and then with a token (`GH_TOKEN`) and never in a
  loop faster than one request per 60 seconds. An answer without the expected field (for example no `workflow_runs`), an
  HTTP 403 or 429, or an empty body means UNKNOWN. UNKNOWN is never "finished", never "green" and never "no failure"; report
  it and retry through the MCP.
- A background watcher (Monitor with an until loop) must not decide from a bare curl answer. It may only (a) poll slowly with
  a token and treat any error as UNKNOWN, or (b) just notify when a time limit has passed, after which the agent asks the MCP.
  The final answer about a run always comes from an MCP call made in the agent's own turn.
- In CI workflow files, `gh api` with `GH_TOKEN: ${{ github.token }}` is fine (the job token has its own limit).
- When a result looks surprising (a job "finished" in a minute, a count of zero), check it once through the MCP before
  reporting.
- Where a session has no GitHub MCP (the built-in server retired for the organization), the authenticated `gh api` REST call
  is "the MCP cannot answer" case above: token, at most one request per 60 seconds in a loop, errors and missing fields are
  UNKNOWN.

## Git over HTTP/1.1 first

- Before a git operation (also a CI fix pushed during a watch), read `docs/instructions/git.md` in full.
- Clone, fetch and push over HTTP/1.1 first: `git -c http.version=HTTP/1.1 …`. The local stand-ins of CI jobs that fetch the
  large CYLTabBarController repository (`scripts/cyl-tabbar-latest-commit.sh`, `scripts/spm-lint.sh`) do the same:
  over HTTP/2 its stream was cancelled mid-download. Details: `docs/instructions/ci-cd.md`, "Git over HTTP/1.1 first".
