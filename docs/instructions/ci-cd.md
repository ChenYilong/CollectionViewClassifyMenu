# CI/CD

Tag: `ci-cd`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[ci-cd] While CI runs, verify locally`. Related: [testing.md](testing.md) ("Local first, GitHub CI last", "CI/CD and
Example screenshots") and the `cyl-verify` skill.


## Documents-only pushes skip the CI jobs

Owner's rule (2026-12-02; the full prompt is in `docs/issue-progress.md`, "documents-only pushes skip the CI jobs"): a push
that changes only documents does not run the CI jobs; code changes still run the full CI. The approach is the one of
CYLDeallocBlockExecutor (its `.github/workflows/ci.yml` job `changes` and `Tests/ci-docs-only.sh`).

- **Documents** are: any Markdown file (`README.md`, AGENTS.md, CLAUDE.md, `instructions.md`, every `SKILL.md`), everything
  under `docs/`, and `LICENSE`. Workflows, scripts, sources, resources, build files and lock files are code.
- **How it decides.** Each workflow that runs on a push to `master` or on a pull request (`ios.yml`, `localization.yml`,
  `miniprogram.yml`, `android.yml`; other branches are checked only through their pull request, so each commit gets one run)
  starts with a cheap job `changes` (ubuntu-latest; `permissions: contents: read, actions: read`; checkout with
  `fetch-depth: 0`) that runs `scripts/ci-changes.sh <workflow file>` with `HEAD_SHA` =
  `github.event.pull_request.head.sha || github.sha`, `BEFORE` = `github.event.before` and `BASE_SHA` =
  `github.event.pull_request.base.sha`. A pull request is judged by its own changes (next bullet but one). For a push, the
  reference commit is the first commit with a green push or manual run of the same workflow, nearest first, whose files equal
  the head's or differ only in documents (pull request runs never count: a skipped documents run is "success" on untested
  code). Candidates (2026-12-03, after CYLSearchViewController's report): `before`, the pull request's base, then every
  ancestor through **all** parents (`git rev-list` over `HEAD^@`, not `--first-parent`, so a green commit on a merged branch, behind a
  merge commit, counts), up to 50; every green candidate is tried in order (no stop at the first green one that differs by
  code); the same files (an empty diff) count as a match. Tests: `scripts/test-ci-changes.sh` (12 cases, run by the
  `shellcheck` job). When the base moved on, files are compared from the merge base and the base's own run must be green.
  A match means `code=false` (`scripts/ci-docs-only.sh <reference> <head>`, or an empty diff). This is
  CYLDeallocBlockExecutor's rule ("documents on top of a green commit skip"); the search past `before` is needed here
  because several sessions push within minutes and superseded runs are cancelled, so the immediate `before` rarely has a
  finished run. Every other job has `needs: changes` and `if: needs.changes.outputs.code == 'true'` **on the job, not on its
  steps**: a skipped job needs no runner and counts as passed, while a job whose steps are skipped still waits for a (macOS)
  runner.
- **Order: the documents-only decision comes first** (owner's rule, 2026-12-02). `changes` is the first job of every workflow, and
  its first step after the checkout (which it needs to read the files) is the decision (`id: decide`); other checks of that job,
  such as `Path length` in `ios.yml`, come after it, so they can never stop the decision. Every other job waits for it
  (`needs: changes`).
- **Pull requests are judged by their own changes** (fixed 2026-12-03 after PR #50 ran the full CI): on a `pull_request` event,
  when everything the pull request changes since its merge base with the base branch is a document, `code=false` whatever state
  the base is in. The base's own push runs report the base, so this hides nothing; comparing with an older green commit had
  counted the base's newer code as the pull request's (the base's newest commit is rarely green yet, macOS runs take hours).
  Pushes (and a pull request that changes code) keep the nearest-green rule below.
- **Safety (pushes).** A push gets `code=false` only when the reference has a completed push or manual run with conclusion `success` of the same workflow
  (`gh api repos/$GITHUB_REPOSITORY/actions/workflows/<file>/runs?status=success`) and only documents changed since. No such
  commit within 50, or code changed since it: CI runs. A documents commit on top of a red, cancelled or unfinished commit
  never turns the branch green, because the reference is then an older green commit and the code changed since it counts.
- **Why a documents-only pull request ran the full CI (fixed 2026-12-02).** Two causes: (1) master's old `ios.yml` put the
  `if:` on the steps of each macOS job, so a documents-only pull request (#43) still queued every macOS job for a runner;
  `feat/harmony`'s workflows put it on the job. (2) The decision used only `github.event.before`, which a pull request's first
  run does not have, so a new documents-only pull request always ran the full CI; `scripts/ci-changes.sh` now falls back to
  the base.
- **Other repositories** adopt this rule with the prompt in [docs/prompts/ci-documents-only.md](../prompts/ci-documents-only.md)
  (paste it into that repository's session; it also updates that repository's `ci-cd` tag).
- **Known limitation:** a pull request that changes only documents skips even when the base branch gained code after the pull
  request's last code run; the base branch's own push run after the merge tests that code. Likewise, a documents push on a
  branch skips against an older green commit with the same code, and the merged result is tested by the base's run.
- **Mirror commits need an identity:** `scripts/sync-spm-mirror.sh` commits and tags in a fresh clone; when that clone has no
  git identity (a CI runner), it uses the GitHub Actions bot identity in that clone only (2026-12-03, "Author identity unknown").
- **No skip markers.** Never write `[skip ci]`, `[ci skip]`, `[no ci]` or the like in a commit message: the `changes` job is
  the only way to skip.
- **Required checks.** master's ruleset requires `Changes`, `shellcheck`, `Localization checks`, `pod lib lint` (gone from the workflow since the SwiftPM migration; replaced by `SwiftPM lint`, the owner updates the ruleset),
  `Library build and analyze` and `Unit tests (menu|example|swift)`. Skipped jobs count as passing. The unit tests are three
  jobs, not a matrix, because a matrix job skipped by its `if` reports an unexpanded name and the required checks would get
  no result. Renaming a required job needs the owner to update the ruleset.
- **Never pending behind an older run.** Concurrency is set on the macOS jobs, not on the workflow: a workflow-level group
  (`cancel-in-progress: false`) kept a whole new run, its `changes` job included, pending behind an older run that waited
  hours for a macOS runner, so a documents-only push could not even be checked (2026-12-02). With per-job groups the
  decision runs at once, and a documents-only change finishes as soon as `changes` has decided. A job that `changes` skips
  gets a group of its own run (`ios-skip-<run id>-<job>`, from `needs.changes.outputs.code`), so it can never wait as pending
  behind another run's job; only jobs that really run share `ios-<ref>-<job>`.
- **The flow, step by step:** 1. `changes` runs alone and decides. 2. `code=false`: every other job is skipped at once, counts
  as passed, and the run is complete (seen on `d5f645ee`: `changes` 15 s, the other jobs skipped within 1 s). 3. `code=true`:
  the other jobs start in parallel.
- **Mergeable, not only skipped.** A job skipped by its job-level `if:` reports its check as passed, so the required checks
  are met and the pull request can merge without a bypass. A job that was **cancelled** reports a failed required check
  and blocks the merge ("7 cancelled" on PR #43, 2026-12-02). So never cancel the head's documents-only run, and in a workflow that
  still puts the `if:` on steps (master until PR #32 merges, as of 2026-12-02) let its jobs get a runner and finish: their steps are skipped
  and the jobs pass. A run cancelled by mistake is re-run (`gh api -X POST repos/<owner>/<repo>/actions/runs/<id>/rerun`).
  Cancelling by hand is only for a run a newer commit made pointless (next section), never for the head's run. (`localization.yml` cancels its
  own older run on a new push, `cancel-in-progress: true`; that only removes a cheap Linux run of a superseded commit.)
- **Waiting after a documents-only push:** when the nearest earlier code commit already has a green run of the workflow,
  there is nothing to watch: the checks show `skipped` and `Changes` passed within about a minute. When that code commit's run
  has not finished (or failed), the documents commit runs the CI like a code commit; wait for it as usual.
- **Never documents-only:** a manual run (`workflow_dispatch`) always runs the CI, and `scripts/ci-docs-only.sh` uses
  `git diff --no-renames`, so moving code into `docs/` or renaming it to `.md` still counts as a code change (advisor
  review, 2026-12-02).


## Draft pull requests run no CI

Every workflow with a `pull_request` trigger (`android.yml`, `flutter.yml`, `harmonyos.yml`, `ios.yml`, `localization.yml`,
`miniprogram.yml`, `react-native.yml`) skips a draft: each root job has
`if: github.event_name != 'pull_request' || github.event.pull_request.draft == false` (`localization.yml`'s `commit-messages`
job, which runs only for pull requests, has `... == 'pull_request' && ...draft == false`), and the jobs that need it are skipped
with it. The trigger lists `types: [opened, synchronize, reopened, ready_for_review]`, so marking a pull request ready starts CI.
`push` and `workflow_dispatch` are unchanged. A skipped run tested nothing: it is not a green CI result, so run the local CI and
never report a draft as passing. A new workflow with a `pull_request` trigger gets the same condition and types.


## A pull request with merge conflicts starts no CI

Owner's rule (2026-12-28): check merge conflicts before CI; with conflicts, start and continue no CI step. The first job of every
workflow with a `pull_request` trigger is `merge-conflict-check` (`scripts/check-merge-conflicts.sh origin/<base> <head>`,
`git merge-tree --write-tree`; conflicting paths in the log). Every other job `needs` it, `changes` included, so this check now
comes before the documents-only decision. Push and manual runs pass it without a check; `release.yml`, `publish-platforms.yml` and
`screenshots.yml` have no pull request and no gate. A job skipped because the gate failed reads `skipped`, not `failure`, and a
skipped required check counts as passed. GitHub itself starts no `pull_request` run while a pull request conflicts, so the gate
catches a base that moved after the run was created and re-runs. Do not add a job-level `if: always()` without
`needs.merge-conflict-check.result == 'success'`.


## The first failed job stops the run

In `ios.yml` and `localization.yml` each job that runs beside another ends with a step `Cancel the rest of the run`
(`if: failure()`, `gh run cancel "$GITHUB_RUN_ID"`, job permission `actions: write`). It stays the last step, after every
`if: always()` upload. It cancels only its own run. The run and even the failed job may then read `cancelled` instead of
`failure`: look for the failed step. Jobs cancelled this way have no result; after the fix, or with
`gh run rerun <id> --failed`, they run again. The other workflows have a single job after `changes`, so nothing is left to stop.


## On every commit: stop the CI runs it made pointless

Owner's rule, 2026-12-04, verbatim: "更新agent 文档中的ci cd tag ，要求在每次commit时，总是检查所有处于open状态的pr的ci流程是否还还需继续
运行，如果本次commit已经导致相关pr的ci流程无任何实际意义，则需要提醒我，给我提示，让我运行类似的指令，以提高ci的效率，重点检查本commit的同一个pr
里的正在运行的ci，可以提醒我，你也可以自行执行停止无用任务的指令：相关指令：执行 ! gh run cancel 47236582633; gh run cancel 47218719402; gh run cancel 47239357324"

- **When:** after every commit you push (and after merging or closing a pull request), before you report or start a CI watch.
- **What:** check the CI runs of every open pull request, first the pull request of the commit you just pushed. A run is
  pointless when it is queued or running and its commit is no longer the head of its branch (a newer push superseded it), its
  pull request is closed or merged, or its branch is gone. macOS runners are scarce (jobs wait hours), so such a run only delays
  the head's run.
- **How:** `bash scripts/ci-stale-runs.sh` lists them, current branch first, with one `gh run cancel <id>` line each.
  `bash scripts/ci-stale-runs.sh --cancel` cancels them through the REST API; you may run it yourself. When it cannot cancel
  (no permission, refused by the proxy), give the owner the lines to run, in one command:
  `! gh run cancel <id>; gh run cancel <id>`.
- **Never** cancel the head's run of a branch (documents-only or code): a cancelled job fails its required check and blocks
  the merge. The script never lists it. A run cancelled by mistake is re-run (previous section).
- **Keep** a superseded run when every commit after it changes only documents (`scripts/ci-docs-only.sh`): the head's own run
  skips its jobs, so the superseded run is the only test of that code. The script does not list it (2026-12-09: a documents push
  on PR #74 cancelled the only iOS run of a SwiftPM fix; it was re-run with `gh run rerun <id> --failed`).
- **Report** what you cancelled, or the command for the owner, in the reply.
- First use, 2026-12-04, after PRs #49–#52 were merged into #53: five pointless `iOS` runs cancelled (two superseded heads of
  #53, three of closed pull requests).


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
  | Changes: path length (`ios.yml`) | `bash scripts/check-path-length.sh 160` | any |
  | shellcheck, doc comments, pin check (`ios.yml`) | `shellcheck scripts/*.sh`; `python3 scripts/check-doc-comments.py`; `sh scripts/cyl-tabbar-latest-commit.sh --check` (a warning in CI) | any |
  | Localization checks (`localization.yml`) | `bash scripts/check-conflict-markers.sh`; `python3 scripts/check-localization.py`; `python3 scripts/check-localization-ports.py`; both `export_strings.py --check` | any |
  | Commit messages (`localization.yml`, pull requests only, not behind `changes`) | `sh scripts/check-commit-message.sh $(git merge-base origin/master HEAD)..HEAD` (merge commits are skipped) | any |
  | Android library compile (`android.yml`) | `sh android/scripts/gradle.sh merged :library:compileDebugKotlin` (CI: `gradle --no-daemon :library:compileDebugKotlin` in `android/merged`, Gradle 9.3.1, JDK 17); about 6 minutes cold | any (JDK 17, Android SDK) |
  | Unit tests and data check (`miniprogram.yml`) | `export-miniprogram-data.py --check`, `export-search-data.py --check`, `export-animations.py --check`; in `CrossPlatform/wechat-miniprogram`: `python3 ../../scripts/fetch-animation-resources.py PAGResources`, `fetch-cyltabbar.js` + `--check`, `npm install && npm test`, `node scripts/verify-package.js` | any (Node 22, Python 3 with Pillow) |
  | Flutter analyze and test (`flutter.yml`) | in `flutter/cyl_tag_list`: `flutter pub get && flutter analyze && flutter test` (Flutter 3.47.9; `._*` files make `flutter test` crash on this volume, so pass the three test files) | any (Flutter) |
  | SwiftPM lint (`ios.yml`, replaces `pod lib lint`) | `scripts/spm-lint.sh`; on Linux only its manifest step with a Swift 6.1+ toolchain | macOS |
  | React Native typecheck and jest (`react-native.yml`) | in `react-native/react-native-cyl-tag-list`: `sh scripts/fetch-cyltabbar.sh && yarn install --mode=skip-build && yarn typecheck && yarn jest --watchman=false` (Node from `.nvmrc`, Yarn 4.18.1; `yarn lint` is not in CI: 95 prettier errors) | any (Node, git) |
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


## Query CI through the GitHub MCP, never an unauthenticated curl

Owner's rule (2026-12-02; the full prompt is in `docs/issue-progress.md`, "every CI query prefers the GitHub MCP"). Why: in
CYLSearchViewController a background watcher polled `https://api.github.com/...` with curl, hit the unauthenticated rate limit
(60 requests per hour per IP, shared by every session on the machine), got an error body, and one version read the empty
answer as "all finished" and reported a false result; the same limit broke a branch-protection lookup. The GitHub MCP is
authenticated and was not limited.

- In sessions where the built-in GitHub MCP is retired (this one, 2026-12-02), use authenticated `gh api` REST calls (see the
  last bullet). Elsewhere, to read the state of CI (workflow runs, jobs, job logs, check runs, pull request status, branch
  protection, rulesets, run cancel or re-run), use the GitHub MCP tools first: `actions_list`, `actions_get`, `get_job_logs`, `pull_request_read`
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

- **Read [git.md](git.md) in full, every line, before any git operation** (commit, push, merge, tag, rebase, reset, fetch),
  also in the middle of a CI watch: a CI fix is pushed only after that read.
- **Fetch, clone and push over HTTP/1.1 first, before HTTP/2** (owner's rule, 2026-12-02): `git -c http.version=HTTP/1.1
  <command>`, or `git config http.version HTTP/1.1` once per clone. This covers CI fixes pushed while a run is watched,
  the local stand-ins of CI jobs that fetch other repositories (`scripts/cyl-tabbar-latest-commit.sh`,
  `scripts/spm-lint.sh`), and clones made to reproduce a failure.
- Why: the large CYLTabBarController repository downloaded over HTTP/2 had its stream cancelled mid-transfer
  (`RPC failed`, `stream ... was not closed cleanly`, `CANCEL (err 8)`); over HTTP/1.1 the same download finished.
- HTTP/2 only when HTTP/1.1 itself fails with a protocol error, and the report says so. Full rule: [git.md](git.md#git-over-http11-first).

## SonarCloud static analysis

- Set up like CYLTabBarController (owner's request, 2026-12-04, verbatim: "模仿cyltabbar项目给本项目加SonarCloud 静态分析"):
  SonarCloud's **automatic analysis**, configured only by `.sonarcloud.properties` at the root; no workflow, no token in CI.
  Automatic analysis reads `sonar.exclusions` and `sonar.cpd.exclusions` there and ignores `sonar.issue.ignore.*`.
- Excluded, with the reason next to each in the file: vendored agent skills, the manifests whose `*.lock` files are never committed
  (`package.json`, `Gemfile`, `pubspec.yaml`: their only finding is "lock file is missing"), the HarmonyOS modules copied from
  CYLTabBarController and CYLDeallocBlockExecutor (each has `VENDORED.md`), the mini program's vendored
  `cyl-dealloc-block-executor`, generated mini program data, `docs/instructions/learn-codebase/`. String tables skip the duplication check.
- A new vendored or generated folder gets its exclusion, with a reason, in the same commit. Fix findings in this project's own code;
  never exclude a folder to hide a finding.
- Findings fixed, not excluded (first analysis, PR #53, 2026-12-04: quality gate failed on "C Security Rating on New Code", 4
  vulnerabilities): third-party actions are pinned by full commit SHA with the tag as a comment (`githubactions:S7637`, e.g.
  `subosito/flutter-action@<sha> # v2`; `actions/*` are exempt); every Swift package commits its `Package.resolved`
  (`swift:S7694`: the root and the three example dependency packages), and a commit that moves a requirement updates it
  (`swift package resolve`; on Linux rive-ios does not resolve, so `Example/CYLMenuExampleDependencies/Package.resolved` was
  written from the tags' SHAs, format version 2, and Xcode rewrites it on the first resolve). `scripts/spm-build.sh` and
  `scripts/spm-lint.sh` copy only `Package.swift`, so their cold-cache measurements are unchanged.
- DONE (2026-12-04): SonarCloud is already enabled for this repository (its bot reported on PR #53).
- (Superseded) TODO (owner): on sonarcloud.io, import `ChenYilong/CollectionViewClassifyMenu` into the ChenYilong organization and keep
  automatic analysis on (sessions cannot do this). Then a session reads the first report and fixes or records its findings.

## Read this file in full before any CI/CD operation

Owner's rule (2026-12-07; the full prompt is in `docs/issue-progress.md`, "CI/CD rules in the instructions, pub.dev first version
by hand"): before any CI/CD operation (a push that starts CI, a CI watch, a re-run or cancel, a release tag, a registry
publish, a change to a workflow, an environment, a secret or a variable), read this file, every line, and the workflow files
and scripts the operation runs (`.github/workflows/<file>.yml`, `scripts/release.sh`, `scripts/publish-platforms.sh`,
`scripts/flutter-release.sh`). Only then act.

## Workflow files and environments: the owner's `gh` login, on this machine

Owner's rule (2026-12-07, verbatim): "gh login has the workflow scope so do /settings/environments Create the release
environment  Add the workflow file on master； do it on this machine".

- The `gh` login on the owner's Mac has the `workflow` scope. Create or update an environment yourself
  (`gh api -X PUT repos/ChenYilong/CollectionViewClassifyMenu/environments/<name>`, reviewers and deployment branch policies
  included), and add or change a workflow file on master yourself (`gh api -X PUT .../contents/.github/workflows/<file>`, or a
  push through the `gh` credential). This replaces "leave a patch in `docs/todo/` for the owner".
- Check first: the environment or the file may already exist (another session). Read it, change it only when it differs.
- Secret values stay the owner's: a session sets no secret it does not have, and never prints one.
- Done on 2026-12-07: environment `release` (required reviewer ChenYilong; deployments from branch `master` and tags
  `[0-9]*.[0-9]*.[0-9]*`) and `.github/workflows/publish-platforms.yml` on master (`dcb0f844`).

## pub.dev: the first version by hand, then automated publishing

Owner's rule (2026-12-07): "pub.dev only accepts automated publishing for an existing package. please do steps like cyltabbar
does. just adjust name to our component". As in CYLTabBarController (`flutter_cyltabbar`, published by hand on 2026-12-07), with
this repository's package `cyl_collection_view_classify_menu` (until 1.0.5 `cyl_tag_list`, see below):

1. Never publish the tracked folder `flutter/cyl_tag_list`: its iOS `Package.swift` points at the repository root and its
   Android part at a placeholder `classifymenu` version. Build the release copy:
   `bash scripts/flutter-release.sh <x.y.z> "$TMPDIR/cvcm-pub" --ref <x.y.z>` (the tag must exist on both repositories). It
   points iOS at the SwiftPM mirror tag, Android at `io.github.chenyilong:cyl-collection-view-classify-menu:<x.y.z>`, and runs the dry run.
2. `cd "$TMPDIR/cvcm-pub/cyl_tag_list" && flutter pub publish --dry-run` must say "0 warnings"; then `dart pub publish`
   (`--force` skips the prompt). On this Mac, Flutter runs outside the sandbox (it writes its own SDK cache).
3. Check `https://pub.dev/api/packages/cyl_collection_view_classify_menu` lists the version.
4. The owner turns on automated publishing (needs the owner's browser login): open
   `https://pub.dev/packages/<package>/admin` (here `cyl_collection_view_classify_menu`), find Automated publishing, enable GitHub Actions,
   repository `ChenYilong/<repository>` (here `ChenYilong/CollectionViewClassifyMenu`), tag pattern `{{version}}`. Leave
   "require environment" off: `release.yml`'s `flutter-package` job has no `environment:`.
5. The session sets the repository variable itself with the owner's `gh` login and confirms it (owner's rule, 2026-12-07,
   verbatim: "set PUB_DEV_ENABLED=true, and gh variable list confirms it. On the next version tag, release.yml will publish
   components to pub.dev"):
   `gh variable set PUB_DEV_ENABLED -R ChenYilong/<repository> --body true`, then `gh variable list -R ChenYilong/<repository>`
   must show `PUB_DEV_ENABLED  true`. Report the line it prints. From then on the next version tag publishes the package from
   `release.yml`; a run before step 4 fails at the pub.dev upload.
- Renamed on 2026-12-08 (owner's naming rule; only the package name, not the code): the pub.dev package is
  `cyl_collection_view_classify_menu` from 1.0.6 on; the repository folder stays `flutter/cyl_tag_list` and the Dart library file is
  `lib/cyl_collection_view_classify_menu.dart` (`import 'package:cyl_collection_view_classify_menu/cyl_collection_view_classify_menu.dart'`). pub.dev cannot rename, so its first
  version is published by hand again (steps 1-4), and `cyl_tag_list` is discontinued with that replacement. `release.yml` skips a
  version that is already on pub.dev.
- Done on 2026-12-07: `cyl_tag_list` 1.0.2 published by hand from this Mac; automated publishing turned on by the owner;
  `PUB_DEV_ENABLED=true` set (01:52 UTC) and confirmed by `gh variable list`. Its Android part resolves only after
  `io.github.chenyilong:classifymenu:1.0.2` (and CYLTabBarController's modules) are on Maven Central.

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

## A release is never below CYLTabBarController's version

Owner's rule (2026-12-16, verbatim): "Modify this project's release script and the CI/CD workflow to restrict the version number
range. Prior to releasing a version, you must navigate to the `master` branch of `CYLTabBarController` to check the following code and
read the `https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3` version number. I require that
this project's version number must be greater than or equal to that version number. For example, if this project is CYLCURLNetworking
and its version number is 1.0. However, if you check `https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3`
and find that the line displays `s.version      = "1.101.2"`, then the version number for the new release must be set to 1.101.2. This
requirement applies to all platforms, including but not limited to iOS, Android, HarmonyOS, WeChat Mini Programmes, Flutter and React Native."

- **The rule:** a release version `x.y.z` must be greater than or equal to `s.version` in line 3 of
  `CYLTabBarController.podspec` on the `master` branch of `ChenYilong/CYLTabBarController`, read at release time (it follows later
  bumps of the tab bar). Compared numerically, part by part (`1.101.2` is above `1.99.9`). Every platform takes the tag's version
  (iOS and the SwiftPM mirror, Flutter, Android on Maven Central, both npm packages, HarmonyOS), so one check on the version covers all
  of them. This project was at `1.0.x` when the rule was made: the next release is therefore `1.101.2` or higher, not `1.0.7`.
- **The check:** `bash scripts/check-version-floor.sh <x.y.z>`. Exit 0 = at or above the floor; 1 = below (it names the floor and the
  line); 2 = not a version; 3 = the floor could not be read. **An unreadable floor stops the release**: a network error, a changed file
  or a missing `s.version` is never treated as "fine". The podspec comes from `gh api` (authenticated; the job token in CI), then curl
  on `raw.githubusercontent.com` with retries; `CYL_TABBAR_PODSPEC_FILE` points it at a local file and is for tests only.
- **Where it runs (before anything irreversible):**
  1. `scripts/release.sh <x.y.z>`: first step, before the mirror sync and the tag.
  2. `scripts/release-version.sh bump <x.y.z>`: refuses to write a version below the floor, so the release pull request cannot carry one.
     `release-version.sh check` does **not** run it: `ios.yml` runs `check "$(get)"` on every pull request, and the current version is
     below the floor until the next release.
  3. `.github/workflows/release.yml`, job `github-release`, the step before the version-files check; the mirror and Flutter jobs wait for it.
  4. `.github/workflows/publish-platforms.yml`, job `check` (the Maven Central and npm jobs wait for it), and `scripts/publish-platforms.sh`
     in `--publish` mode (a manual upload). A dry run stays free of the network check.
- **Tests:** `bash scripts/test-version-floor.sh` (15 cases with stand-in podspecs, no network: equal, above, below, numeric comparison,
  malformed versions, unreadable floors); the `shellcheck` job of `ios.yml` runs it on every pull request.
- **Another repository adopts the rule** by copying `scripts/check-version-floor.sh` and its test, calling the script at the same four
  places, and adding this section to its own `ci-cd` tag file. Skill: `docs/instructions/skills/cyl-release/SKILL.md`.
- **Not verified yet (TODO):** a real tag run of `release.yml` and `publish-platforms.yml` with the new step (the check ran live against
  the real podspec and the shell tests pass; the workflows were parsed with `actionlint`, not run). It is verified on the next release tag.
