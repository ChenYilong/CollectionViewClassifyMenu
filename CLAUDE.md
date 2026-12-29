@AGENTS.md

## [behavioral] Behavioral guidelines: read in full first

You must read [docs/instructions/behavioral.md](docs/instructions/behavioral.md) in full, every line, before any task.

Rules are filed under tag headings, as in AGENTS.md (`## [<tag>] <title>`); the details of each tag are in
`docs/instructions/<tag>.md`.

## [git] Read the git rules before any git operation

Before any git operation (commit, push, merge, branch, rebase, reset, `gh pr`), read [docs/instructions/git.md](docs/instructions/git.md) in full, every
line, then run the operation. Git over HTTPS uses HTTP/1.1 first (`git -c http.version=HTTP/1.1 <command>`): HTTP/2 streams were
cancelled while downloading the large CYLTabBarController repository. Full rule:
[docs/instructions/git.md](docs/instructions/git.md#git-over-http11-first).

## [harmonyos] HarmonyOS x86_64 emulator

When `hdc install` fails with code 9568347 ("the Abi type supported by the device does not match"), the default HAP's
Rive and PAG libraries are arm64-only. Install the `emulator` target's HAP
(`entry/build/default/outputs/emulator/entry-emulator-unsigned.hap`, built by `harmony/scripts/build.sh`) or use
`harmony/cylanimateditem/tools/cyl_hap_x86_64.py install`; `harmony/scripts/ui-test.sh` picks the emulator target by
itself. CYLTabBarController's `CYLAnimatedItemView` shows PAG and Rive items as still images there. PAG and Rive playback
still needs an arm64 emulator or a device. Full rule: [docs/instructions/harmonyos.md](docs/instructions/harmonyos.md).

## [harmonyos] Rive and PAG tests that need arm64

Plan 1 adds x86_64 builds of the Rive and PAG native libraries (from GitHub) in CYLTabBarController's
`CYLAnimatedItemView`, used only when the running system is x86_64 (the debug-build guard was removed with the owner's approval, 2026-11-23, confirmed again 2026-12-17). First it
must compile and not crash or affect other features, then Rive and PAG must play. If plan 1 fails, plan 2: forward the tests to the macOS (arm64) session. Full rule: same file.

## [instructions] Keeping the instructions organized

AGENTS.md stays at 200 lines or fewer, every rule under a visible `## [<tag>] <title>` heading; overflow goes into
`docs/instructions/<tag>.md`, linked by relative path. Details: `docs/instructions/skills/cyl-instructions/SKILL.md`.

## [sessions] Read the simulator rules before you run a simulator

Before you run a simulator, read [docs/instructions/sessions.md](docs/instructions/sessions.md#simulators-and-emulators-stop-them-when-the-work-is-done) ("Simulators and emulators: stop them when the work is done"), or this
text: after running a simulator and finishing the test or screenshots, immediately kill the app and the simulator
process (your own devices only: `xcrun simctl terminate <udid> <bundle id>`, `xcrun simctl shutdown <udid>`); start them again when
needed. Do not leave the app or the simulator running after the task is done.

## [memory] Read before running learn-codebase

Before running `/claude-mem:learn-codebase`, read [docs/instructions/learn-codebase/README.md](docs/instructions/learn-codebase/README.md) in
full, every line, with [memory-export.md](docs/instructions/memory-export.md) and [memory-upkeep.md](docs/instructions/memory-upkeep.md). Full rule: [docs/instructions/memory.md](docs/instructions/memory.md).

## [docs] Attachments live in the image repository

Screenshots and other document images never go into this repository (a Swift Package Manager clone downloads all of
it). Put them in <https://github.com/ChenYilong/ChenYilong> under `CollectionViewClassifyMenu/docs/assets/` (the folder
is named after the repository: CYLTabBarController's go to `CYLTabBarController/docs/assets/`) and link the raw URL.
Full rule: [docs/instructions/docs.md](docs/instructions/docs.md#documentation-assets).

## [assets] Attachments: local image repository first

When you download or load an attachment, above all an image, use the local path
`../ChenYilong/CollectionViewClassifyMenu/docs/assets/<file>` instead of its URL
(`https://github.com/ChenYilong/ChenYilong/blob/master/CollectionViewClassifyMenu/docs/assets/<file>`, or the raw URL): assume the image repository
<https://github.com/ChenYilong/ChenYilong> is cloned next to this repository. Not found there: `git -C ../ChenYilong pull`
and look again. Still not found: load the network resource. Full rule: [docs/instructions/assets.md](docs/instructions/assets.md).

## [ci-cd] While CI runs, verify locally

Before any CI/CD operation, read [docs/instructions/ci-cd.md](docs/instructions/ci-cd.md) in full and the workflow files and
scripts it runs. Report the Local CI row before the GitHub CI row (Item / State table). Environments and workflow files: the
owner's `gh` login (workflow scope), on this machine. pub.dev: first version by hand from `scripts/flutter-release.sh`'s copy; set `PUB_DEV_ENABLED=true` and confirm with `gh variable list`.

A release version (every platform: iOS, Android, HarmonyOS, Mini Program, Flutter, React Native) is never below `s.version` (line 3) of
CYLTabBarController's `master` podspec; `scripts/check-version-floor.sh` checks it before the tag, the mirror and every upload, and an
unreadable floor stops the release. Full rule: [docs/instructions/ci-cd.md](docs/instructions/ci-cd.md#a-release-is-never-below-cyltabbarcontrollers-version).

A push that changes only documents (any Markdown file, `docs/`, `LICENSE`) skips the CI jobs: each workflow's `changes` job
runs `scripts/ci-changes.sh <workflow>` (a pull request that changes only documents since its merge base skips; a push skips
when only documents changed since the nearest commit whose run of that workflow succeeded), and the other jobs carry the `if:` on the job, not on their steps. Never use a skip marker (`[skip ci]` and the like). After a documents-only push on top of a code commit with a green
run the checks show skipped within a minute; otherwise CI runs as for code. Manual runs always run CI.

Every time you have to wait for a CI result, watch the run for up to one hour and keep fixing CI errors (read the failed
job's log, reproduce, fix, push, watch the new run). Meanwhile run the CI jobs' own commands on this machine for the same
commit (equivalent local verification). Forward to a `mac…` / `win…` session what this machine cannot run; a push
replaces a waiting (not started) macOS job of the same name, so push fixes at once and bundle other commits. Full rule and the job-to-command
table: [docs/instructions/ci-cd-local.md](docs/instructions/ci-cd-local.md). Before a git operation during a CI watch, read
[docs/instructions/git.md](docs/instructions/git.md) in full, and fetch or push over HTTP/1.1 first
([ci-cd-tools.md](docs/instructions/ci-cd-tools.md#git-over-http11-first)).

Alongside every CI operation, dry-run local CI on this machine on the same commit and keep fixing it until it is all green
before GitHub CI reports; post the dry-run result (job table) as a comment on the pull request. When GitHub CI fails, find
why local CI missed it and, if needed, change the workflow files or the local scripts so both check the same things. Full
rule: [docs/instructions/ci-cd-local.md](docs/instructions/ci-cd-local.md#dry-run-local-ci-to-green-post-it-on-the-pull-request-explain-every-github-only-failure).
When the dry run is all green, the advisor reviews the pull request (without an advisor, the default model), the
findings go on the pull request as review comments, then the default model fixes the code and replies to every comment.
Full rule: [docs/instructions/ci-cd-local.md](docs/instructions/ci-cd-local.md#after-the-dry-run-is-green-advisor-review-comments-on-the-pull-request-fixes-replies).

In a dry-run local CI, use mobai's `simslim` for the simulators first (`brew install mobai-app/tap/simslim` when `command -v simslim` finds nothing; with the
Intel `brew` on an Apple silicon Mac use `/opt/homebrew/bin/brew`). Slim each booted simulator, keep using `xcrun simctl` for install, launch and
screenshots (`simslim` has no such commands), report its use in the dry-run comment. Full rule: [docs/instructions/ci-cd-local.md](docs/instructions/ci-cd-local.md#dry-run-local-ci-simulator-work-goes-through-mobai-simslim-first).

After every pushed commit, check the CI runs of every open pull request, first the commit's own pull request: a queued or
running run whose commit is no longer its branch's head, or whose pull request is closed, is pointless. List them with
`bash scripts/ci-stale-runs.sh` and cancel them (`--cancel`), or give the owner the `! gh run cancel <id>; gh run cancel <id>`
command; never cancel a head's run. Full rule:
[docs/instructions/ci-cd.md](docs/instructions/ci-cd.md#on-every-commit-stop-the-ci-runs-it-made-pointless).

Query CI (runs, jobs, logs, checks, PR status, protection) through the GitHub MCP first, never an unauthenticated curl; a
curl fallback needs a token and at most one request per 60 s, and an error, 403/429, empty body or missing field is UNKNOWN,
never "finished" or "green". The final answer about a run comes from an MCP call in your own turn. Full rule:
[docs/instructions/ci-cd-tools.md](docs/instructions/ci-cd-tools.md#query-ci-through-the-github-mcp-never-an-unauthenticated-curl).

## [examples] iOS examples and CI use Swift Package Manager

The native iOS examples and CI use SwiftPM (the library as a local package, CYLTabBarController through the mirror
`CYLTabBarController-Swift` by version), never CocoaPods; README shows SwiftPM only. The podspec stays for existing users but CI
does not lint it. Try Flutter's Swift Package Manager support; leave React Native as is (it has no SwiftPM path yet). A dependency
without a SwiftPM version: ask the advisor, then, if needed, the owner creates a new repository that provides one. Full rule:
[docs/instructions/examples.md](docs/instructions/examples.md#ios-examples-and-ci-use-swift-package-manager-not-cocoapods).

Target names: no target of an example project has the name of a target in a Swift package it depends on (name the app target `<Name>-App`). Xcode 26.6 gave both one intermediates folder and failed with `Multiple commands produce`; Xcode 27.2 did not, so a green local build does not clear it. Check after adding or renaming a target or a package. Full rule: [docs/instructions/examples.md](docs/instructions/examples.md#target-names-no-clash-with-a-package-target).

