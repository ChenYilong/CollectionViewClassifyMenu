# CI/CD: local verification and dry runs

Moved word for word from [docs/instructions/ci-cd.md](ci-cd.md) on 2026-12-27, to keep that file at 200 lines or fewer.

## While CI runs, verify locally

Owner's rule (2026-12-02, verbatim): "更新 或新增ci cd tag：每一次需要等待ci结果的时候 等ci的同时，在本机运行与ci任务相同效果 等效的本机验证
调试修复ci失败。"

English: every time you have to wait for a CI result, run, while CI runs, local checks with the same effect as the CI jobs
(equivalent local verification), and debug and fix CI failures.

Extended by the owner the same day (verbatim): "更新 或新增ci cd tag：每一次需要等待ci结果的时候 等ci的同时，watch ci for 1hour keep fix ci error"

English: every time you have to wait for a CI result, watch CI for one hour while it runs and keep fixing CI errors.

- **Watch for one hour.** After a push that starts CI, keep watching that run for up to one hour (or until every job has
  finished): check its jobs regularly (`gh api repos/<owner>/<repo>/commits/<sha>/check-runs`), and as soon as a job fails,
  read its log (`gh api repos/<owner>/<repo>/actions/jobs/<job id>/logs`), reproduce the failure locally, fix it, push the
  fix and keep watching the new run. Stop earlier only when every job has passed. After the hour, report what is still
  running, queued or failing.
- **Every wait counts.** Whenever a push starts CI and the next step depends on its result, do not just wait: start the
  local equivalents of the CI jobs at once, on the same commit, and keep working on what they report.
- **Same commands as CI.** Read the workflows (`.github/workflows/*.yml`) and run the jobs' own commands, not
  approximations. Today they are:

  | CI job (workflow) | Local equivalent | Runs on |
  |:---|:---|:---|
  | Merge conflict check (every pull request workflow) | `sh scripts/check-merge-conflicts.sh origin/master HEAD` | any (git 2.38+) |
  | Changes: path length, self links (`ios.yml`) | `bash scripts/check-path-length.sh 160`; `bash scripts/check-self-links.sh` (the README's raw links to this repository name existing files) | any |
  | Actions pinned, licenses (`ios.yml` job `shellcheck`) | `bash scripts/check-action-pins.sh` (every `uses:` names a 40-hex commit, `githubactions:S7637`); `bash scripts/check-licenses.sh` | any |
  | Vendored modules match the pin (`harmonyos.yml`) | `bash scripts/sync-harmony-vendored.sh --check` | any |
  | shellcheck, doc comments, pin check (`ios.yml`) | `shellcheck scripts/*.sh`; `python3 scripts/check-doc-comments.py`; `sh scripts/cyl-tabbar-latest-commit.sh --check` (a warning in CI) | any |
  | Localization checks (`localization.yml`) | `bash scripts/check-conflict-markers.sh`; `python3 scripts/check-localization.py`; `python3 scripts/check-localization-ports.py`; both `export_strings.py --check` | any |
  | Commit messages (`localization.yml`, pull requests only, not behind `changes`) | `sh scripts/check-commit-message.sh $(git merge-base origin/master HEAD)..HEAD` (merge commits are skipped) | any |
  | Android library compile (`android.yml`) | `sh android/scripts/gradle.sh merged :library:compileDebugKotlin` (CI: `gradle --no-daemon :library:compileDebugKotlin` in `android/merged`, Gradle 9.3.1, JDK 17); about 6 minutes cold | any (JDK 17, Android SDK) |
  | Unit tests and data check (`miniprogram.yml`) | `export-miniprogram-data.py --check`, `export-search-data.py --check`, `export-animations.py --check`; in `CrossPlatform/wechat-miniprogram`: `python3 ../../scripts/fetch-animation-resources.py PAGResources`, `fetch-cyltabbar.js` + `--check`, `npm install && npm test`, `node scripts/verify-package.js` | any (Node 22, Python 3 with Pillow) |
  | Flutter analyze and test (`flutter.yml`) | in `flutter/cyl_tag_list`: `flutter pub get && flutter analyze && flutter test` (Flutter 3.47.9; `._*` files make `flutter test` crash on this volume, so pass the three test files) | any (Flutter) |
  | SwiftPM lint (`ios.yml`, replaces `pod lib lint`) | `scripts/spm-lint.sh`; on Linux only its manifest step with a Swift 6.1+ toolchain | macOS |
  | React Native lint, typecheck and jest (`react-native.yml`) | in `react-native/react-native-cyl-tag-list`: `sh scripts/fetch-cyltabbar.sh && yarn install --mode=skip-build && yarn lint && yarn typecheck && yarn jest --watchman=false` (Node from `.nvmrc`, Yarn 4.18.1) | any (Node, git) |
  | Library build and analyze (`ios.yml`) | `scripts/library-warnings.sh` | macOS |
  | SwiftPM build (`ios.yml`) | `scripts/spm-build.sh`; on Linux, `swift package resolve` / `dump-package` of `Package.swift` with a Swift 6.1+ toolchain checks the manifest and the dependency graph (it cannot build UIKit code) | macOS (build), any (resolve) |
  | Unit tests (menu, example, swift) (`ios.yml`) | `scripts/unit-tests.sh <suite>` | macOS |
  | Example screenshots (`ios.yml`) | `scripts/example-screenshots.sh` | macOS |
  | HarmonyOS host checks (`harmonyos.yml`) | `PYTHONUTF8=1`: `python3 harmony/scripts/accessibility-check.py`; `check-native-strings.py`; `export-core-strings.py --check`; `export-example-strings.py --check`; `harmony_parity.py --check` (run them on a clean checkout: `._*` files break the first) | any (Python 3) |
  | Core images, screenshot rule (pre-commit) | `python3 scripts/sync-core-images.py --check`; `python3 scripts/check-screenshots.py --range origin/master..HEAD` | any |

- **What this machine cannot run, forward.** A `mac…` session runs the macOS jobs; a `win…` session the Android,
  HarmonyOS and Mini Program ones ([sessions.md](sessions.md)). If no session can take it, say plainly which jobs were not
  run locally and wait for CI for those only.
- **Debug and fix.** A local failure is fixed before CI reports it; a CI failure is reproduced locally first (same
  command, same commit), then fixed, then the same command is shown passing before the push.
- **Pushing while a run is queued.** `ios.yml` has no workflow-level concurrency: each macOS job has its own group
  (`ios-<ref>-<job>`, `cancel-in-progress: false`), so a new run's `changes` job and skipped jobs start at once, and a new
  push replaces only the waiting (not yet started) macOS jobs of the same name. Push fixes at once (they are what the run
  needs); bundle other commits so that a job can start, and say in the report when a push replaced a waiting job.
- **Report.** For every wait, list each CI job with its local result: passed, failed (with the fix), or not run (why).


## Report local CI before GitHub CI

Owner's rule (2026-12-07): always give the local CI result first, then GitHub CI, in a two-column table, like this:

| Item | State |
|:---|:---|
| Local CI | 16 passed, 1 failed on the network (Example-Rive), Example-PAG running, spm-products and android not started |
| GitHub CI on 3f6ae278d | Still running; it is the gate for the merge |

- The Local CI row counts passed, failed (with the cause), running and not started jobs, from the table in
  "While CI runs, verify locally". The GitHub CI row names the commit and says whether it gates a merge or a release.
- Every report about a push, a pull request, a merge or a release has this table; never GitHub CI alone.

## Dry-run local CI to green, post it on the pull request, explain every GitHub-only failure

Owner's rule (2026-12-10, verbatim): "执行ci 操作前，必须全文阅读ci cd对应的tag文件。再进行ci操作。 进行ci 前 同步进行dry run local ci
on local machine并等GitHub ci出来前反复修复local ci结果，以达到local ci全绿。并将dry run ci 结果贴在pr评论区。如果GitHub ci出现错误，需要检查为什么
local ci没有检测出来，如有必要修改 ci yaml文件确保local ci和GitHub ci 检查内容一致。"

English: before any CI operation, read this tag file (`ci-cd.md`) in full; only then act. Alongside every CI operation, dry-run
the CI on this machine, and keep fixing what it reports until local CI is all green, before GitHub CI reports. Post the dry-run
result as a comment on the pull request. When GitHub CI fails, find out why local CI did not catch it, and if needed change the
CI workflow files (or the local scripts) so local CI and GitHub CI check the same things.

1. **Read first.** This file, every line, then the workflow files the operation starts (`.github/workflows/*.yml`) and the
   scripts their jobs run ("Read this file in full before any CI/CD operation").
2. **Dry run on this machine, same commit.** Run every job of the table in "While CI runs, verify locally" on the commit that is
   (or will be) the pull request's head, in a fresh clone (no local edits, no ignored build products): the jobs' own commands,
   not approximations. A job this machine cannot run goes to a `mac…` / `win…` session; if none can take it, it is listed as
   not run, with the reason.
3. **Fix until green, before GitHub reports.** A local failure is fixed (the same command shown passing), committed and pushed
   at once (fixes are what the run needs; bundle other commits). A result that comes only from this machine's setup (for
   example a different zlib or line endings) is still fixed: change the check so it gives the same answer on every machine
   (2026-12-10: `export-search-data.py --check` compares PNG pixels, not bytes), so that "all green" means all green.
4. **Post the dry run on the pull request.** One comment per dry run (`gh pr comment <number> --body-file <file>`): the commit,
   the machine (OS, Xcode, simulator), a table of every CI job with its local result (passed, failed with the fix, not run
   with the reason) and the time each took. When the dry run is repeated after fixes, edit that comment
   (`gh api -X PATCH repos/<owner>/<repo>/issues/comments/<id>`) or post a new one that links the old one; never leave a
   stale "all green" on a commit that is no longer the head.
5. **A GitHub-only failure is a gap in local CI.** When a GitHub job fails and the local dry run passed it, find the cause
   before or together with the fix: a step the local script does not run, a different tool or SDK version, network or
   cache state, or a flaky runner. Then close the gap: change the local script or the workflow (`.github/workflows/*.yml`,
   pushed with the owner's `gh` login, see "Workflow files and environments") so both run the same checks, and say in the
   pull request comment what was missing. A runner fault (cancelled with no runner, a hosted image outage) is re-run, not a gap.
6. **Report** with the Item / State table of "Report local CI before GitHub CI"; the Local CI row is the dry run.

## Dry-run local CI: simulator work goes through mobai (simslim) first

Owner's rule (2026-12-18; the verbatim prompt is in `docs/issue-progress.md`, "mobai first for simulators in a dry-run local CI"):
when you dry-run local CI, use mobai's `simslim` for the simulator work first; if it is not installed on this machine, install it
and then use it, for the simulator debugging and the screenshots of the run.

- **Install (once per machine):** `brew install mobai-app/tap/simslim` (tap `mobai-app/tap`, formula `simslim`, MIT). It needs
  arm64 Homebrew. On an Apple silicon Mac whose `brew` in `PATH` is the Intel one (`/usr/local/bin/brew`, running under Rosetta) it
  stops with "The arm64 architecture is required"; run `/opt/homebrew/bin/brew install mobai-app/tap/simslim` instead (the binary
  is `/opt/homebrew/bin/simslim`). Check first with `command -v simslim`.
- **What it is (0.18.0, checked 2026-12-18 with `simslim --help`):** it slims a simulator by disabling the background daemons that
  simulator does not need, so more simulators run on one Mac: `simslim list [--booted]`, `simslim on <udid>`, `simslim auto <udid>`
  (iOS 18.5+, services on demand), `simslim off <udid>` (back to stock), `simslim watch --set <path>` (xcodebuild parallel-testing
  clones). It has no screenshot, install or launch command.
- **How the dry run uses it:** for every simulator the dry run boots (`scripts/unit-tests.sh`, `scripts/example-screenshots.sh`,
  `scripts/spm-build.sh`'s simulator steps), slim it with `simslim on <udid>` (or `auto`) right after it boots, run the job, take the
  debugging screenshots and the CI screenshots as the scripts already do (`xcrun simctl io <udid> screenshot`, through
  `scripts/stitch-screenshots.py` for anything committed), then `simslim off <udid>` if the device is kept and shut it down as
  [sessions.md](sessions.md#simulators-and-emulators-stop-them-when-the-work-is-done) says. Use `xcrun simctl` for what `simslim` lacks
  (install, launch, screenshots, terminate, shutdown), and say so in the dry-run comment on the pull request. Only your own devices, by UDID.
- **Report** in the dry-run table of the pull request comment: whether `simslim` was used (version) or not (why).
- **Open (TODO):** the tap also has `mobai-ci`, `ios-builder` and `simtime`; they were not evaluated. If one of them does the screenshots
  or UI steps the owner means by "mobai", this rule is updated. The scripts do not call `simslim` yet: the dry run runs it by hand.

## After the dry run is green: advisor review, comments on the pull request, fixes, replies

Owner's rule (2026-12-10, verbatim): "执行ci 操作前，必须全文阅读ci cd 对应的tag文件。再进行ci 操作。 dry run local 结束全绿后，请advisor 进行review
本pr，如果没有advisor 就让默认模型进行comments ... 之后再让默认模型基于review feedback 进行代码修改并回复review"

English: before any CI operation, read this tag file in full; only then act. When the local dry run has finished all green,
ask the advisor to review this pull request; if there is no advisor, the default model reviews it and writes the comments.
Then the default model changes the code based on the review feedback and replies to the review.

1. **When:** after the dry run of the previous section is all green on the pull request's head (every job passed, or not
   run with a reason that no session can remove). Not before: a red dry run is fixed first.
2. **Review:** call the advisor and ask it to review the whole pull request (its diff against the base branch, the pull
   request description, the task log in `docs/issue-progress.md`): correctness, side effects, tests, documentation, the
   project's rules. Without an advisor, the default model reviews it the same way. The review is the reviewer's own
   reading, not a summary of the author's claims.
3. **Comments on the pull request:** post each finding as a review comment on the pull request: inline on the file and line
   when it has one (`gh api repos/<owner>/<repo>/pulls/<number>/reviews` with `comments[]`), else in the review body.
   Each finding says what is wrong, where, and why; label who reviewed (advisor or default model). The owner's account posts,
   so the review event is `COMMENT` (an author cannot approve or request changes on their own pull request).
4. **Fix:** the default model works through every finding: change the code (same commit rules, local dry run of the jobs
   the change touches), or decide not to, with the reason. Push the fixes together (one CI run).
5. **Reply:** answer every review comment in its thread (`gh api repos/<owner>/<repo>/pulls/<number>/comments/<id>/replies`):
   the fixing commit and what changed, or why it was not changed. A finding in the review body gets its answer in one
   pull request comment. Resolve nothing on the owner's behalf.
6. **Report** the number of findings, fixed and not fixed, with the Item / State table (Local CI, review, GitHub CI).
