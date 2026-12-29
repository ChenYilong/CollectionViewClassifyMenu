# CI/CD: queries, tools and publishing

Moved word for word from [docs/instructions/ci-cd.md](ci-cd.md) on 2026-12-27, to keep that file at 200 lines or fewer.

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
