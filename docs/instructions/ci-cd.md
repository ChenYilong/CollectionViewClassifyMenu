# CI/CD

Tag: `ci-cd`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[ci-cd] While CI runs, verify locally`. Related: [testing.md](testing.md) ("Local first, GitHub CI last", "CI/CD and
Example screenshots") and the `cyl-verify` skill.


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
  | Changes: path length (`ios.yml`) | `bash scripts/check-path-length.sh 160` | any |
  | shellcheck, doc comments, pin check (`ios.yml`) | `shellcheck scripts/*.sh`; `python3 scripts/check-doc-comments.py`; `sh scripts/cyl-tabbar-latest-commit.sh --check` (a warning in CI) | any |
  | Localization checks (`localization.yml`) | `bash scripts/check-conflict-markers.sh`; `python3 scripts/check-localization.py`; `python3 scripts/check-localization-ports.py`; both `export_strings.py --check` | any |
  | Unit tests and data check (`miniprogram.yml`) | `export-miniprogram-data.py --check`, `export-search-data.py --check`, `export-animations.py --check`; in `CrossPlatform/wechat-miniprogram`: `fetch-cyltabbar.js` + `--check`, `npm install && npm test`, `node scripts/verify-package.js` | any (Node 22, Python 3 with Pillow) |
  | pod lib lint (`ios.yml`) | `scripts/pod-lint.sh lib --verbose` | macOS |
  | Library build and analyze (`ios.yml`) | `scripts/library-warnings.sh` | macOS |
  | SwiftPM build (`ios.yml`) | `scripts/spm-build.sh`; on Linux, `swift package resolve` / `dump-package` of `Package.swift` with a Swift 6.1+ toolchain checks the manifest and the dependency graph (it cannot build UIKit code) | macOS (build), any (resolve) |
  | Unit tests (menu, example, swift) (`ios.yml`) | `scripts/unit-tests.sh <suite>` | macOS |
  | Example screenshots (`ios.yml`) | `scripts/example-screenshots.sh` | macOS |
  | Core images, screenshot rule (pre-commit) | `python3 scripts/sync-core-images.py --check`; `python3 scripts/check-screenshots.py --range origin/master..HEAD` | any |

- **What this machine cannot run, forward.** A `mac…` session runs the macOS jobs; a `win…` session the Android,
  HarmonyOS and Mini Program ones ([sessions.md](sessions.md)). If no session can take it, say plainly which jobs were not
  run locally and wait for CI for those only.
- **Debug and fix.** A local failure is fixed before CI reports it; a CI failure is reproduced locally first (same
  command, same commit), then fixed, then the same command is shown passing before the push.
- **Pushing while a run is queued.** A new push to the branch replaces its queued (not yet started) CI run. Push fixes
  at once (they are what the run needs); bundle other commits so that a run can start, and say in the report when a push
  replaced a queued run.
- **Report.** For every wait, list each CI job with its local result: passed, failed (with the fix), or not run (why).
