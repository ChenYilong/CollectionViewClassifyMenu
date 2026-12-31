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
The five path-filtered workflows (Android, Flutter, HarmonyOS, Mini Program, React Native) have no job of that name (2026-12-29):
their `changes` job runs the script first, and `merge-conflicts.yml`, which has no path filter, reports the required contexts
`Merge conflict check (…)` on every pull request.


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


## Read this file in full before any CI/CD operation

Owner's rule (2026-12-07; the full prompt is in `docs/issue-progress.md`, "CI/CD rules in the instructions, pub.dev first version
by hand"): before any CI/CD operation (a push that starts CI, a CI watch, a re-run or cancel, a release tag, a registry
publish, a change to a workflow, an environment, a secret or a variable), read this file, every line, and the workflow files
and scripts the operation runs (`.github/workflows/<file>.yml`, `scripts/release.sh`, `scripts/publish-platforms.sh`,
`scripts/flutter-release.sh`). Only then act. "This file" includes its two continuations, [ci-cd-local.md](ci-cd-local.md) (local verification,
dry runs, the job-to-command table) and [ci-cd-tools.md](ci-cd-tools.md) (CI queries, environments, pub.dev): read all three.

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

## Continued in other files

Read the file that covers your task; the sections were moved there word for word.

- [docs/instructions/ci-cd-local.md](ci-cd-local.md): While CI runs, verify locally; Report local CI before GitHub CI; Dry-run local CI to green, post it on the pull request, explain every GitHub-only failure; Dry-run local CI: simulator work goes through mobai (simslim) first; After the dry run is green: advisor review, comments on the pull request, fixes, replies
- [docs/instructions/ci-cd-tools.md](ci-cd-tools.md): Query CI through the GitHub MCP, never an unauthenticated curl; Git over HTTP/1.1 first; SonarCloud static analysis; Workflow files and environments: the owner's `gh` login, on this machine; pub.dev: the first version by hand, then automated publishing
