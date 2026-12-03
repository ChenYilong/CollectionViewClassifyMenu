# Prompt: documents-only changes skip the full CI (for other repositories)

Paste the block below into a session that works on another repository (CYLTabBarController, CYLSearchViewController,
CYLTableViewPlaceHolder, CYLDeallocBlockExecutor, …). It brings that repository's CI to the rule CollectionViewClassifyMenu uses
(`docs/instructions/ci-cd.md`, "Documents-only pushes skip the CI jobs"), including the agent instruction files.
Created 2026-12-02 at the owner's request.

```text
Make this repository's CI follow CollectionViewClassifyMenu's documents-only rule, and record it in this repository's agent
instructions under the `ci-cd` tag. Reference implementation (read it first, copy and adapt, do not retype from memory):
https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/feat/harmony/scripts/ci-changes.sh
https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/feat/harmony/scripts/ci-docs-only.sh
https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/feat/harmony/.github/workflows/ios.yml   (job `changes` and the job-level ifs)
https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/feat/harmony/docs/instructions/ci-cd.md  (section "Documents-only pushes skip the CI jobs")
(Use `master` instead of `feat/harmony` once CollectionViewClassifyMenu's PR #32 is merged.)

Goal: a push or pull request that changes only documents does not run the full CI, never stays pending, and leaves the pull
request mergeable. Code changes still run the full CI. A documents commit never makes a red, cancelled or unfinished state look green.

Requirements:
1. Documents = any Markdown file, everything under docs/, and LICENSE. Workflows, scripts, sources, resources, build and lock
   files are code.
2. Every workflow that runs on push or pull request starts with one cheap job `changes` (ubuntu-latest; permissions
   `contents: read`, `actions: read`; actions/checkout with fetch-depth: 0). Its first step after the checkout is the decision
   (`id: decide`): `bash scripts/ci-changes.sh <this workflow file> >> "$GITHUB_OUTPUT"` with env GH_TOKEN = github.token,
   BEFORE = github.event.before, HEAD_SHA = github.event.pull_request.head.sha || github.sha, BASE_SHA =
   github.event.pull_request.base.sha. Any other step of that job (path length and the like) comes after the decision.
3. scripts/ci-changes.sh: on a pull_request event, `code=false` when everything the pull request changes since its merge base
   with the base branch is a document (whatever state the base is in: the base's own push runs report it). Otherwise (pushes,
   pull requests with code): `code=false` only when every file changed since the reference commit is a document AND the
   reference has a completed successful run of the same workflow. Search every ancestor through all parents (not
   --first-parent), try each green commit in order and take the first whose files equal the head's or differ only in
   documents (an empty diff is a match; keep ci-docs-only.sh's own meaning), up to 50 commits. Test it on throw-away
   repositories (see this repository's scripts/test-ci-changes.sh). A release job that commits or tags in a fresh clone
   sets a git identity in that clone when none is set. Reference = the nearest commit before the head whose run of this
   workflow succeeded: `before`, then the pull request's base (compare from the merge base when the base moved on; then the
   base's own run must be green), then up to 50 first-parent commits. workflow_dispatch always gives `code=true`.
4. scripts/ci-docs-only.sh <reference> <head>: `git diff --no-renames --name-only`, so moving code into docs/ or renaming it to
   .md still counts as code. An empty, all-zero or unknown reference, or no change, gives `docs_only=false`.
5. Every other job: `needs: changes` and `if: needs.changes.outputs.code == 'true'` ON THE JOB, never only on its steps. A job
   skipped by its job-level if needs no runner and reports success, so required checks pass; a job whose steps are skipped
   still waits for a (macOS) runner.
6. No workflow-level `concurrency` with cancel-in-progress: false: it keeps a whole new run, `changes` included, pending behind
   an older run. Put concurrency on the expensive jobs instead, and give a skipped job a group of its own run:
   group: ${{ needs.changes.outputs.code == 'true' && format('<wf>-{0}-<job>', github.ref) || format('<wf>-skip-{0}-<job>', github.run_id) }}
   cancel-in-progress: false
7. No matrix job behind the `if` when its checks are required: a skipped matrix job reports one check with the unexpanded name
   (`Unit tests (${{ matrix.suite }})`). Split it into one job per entry with fixed names.
8. Never write a skip marker ([skip ci], [ci skip], [no ci], …) in a commit message: the `changes` job is the only way to skip.
9. Never cancel a documents-only run or the head's run: a cancelled job fails its required check and blocks the merge. Cancel
   only superseded runs of code commits. Re-run a run cancelled by mistake.
10. Agent instructions: add or update the `ci-cd` tag. AGENTS.md (and CLAUDE.md if present) keep a `## [ci-cd] …` heading with a
    short form; the full rule goes into docs/instructions/ci-cd.md (create it if missing), English only. AGENTS.md stays at 200
    lines or fewer (join wrapped bullets or move text into the tag file if needed). Update any skill that describes CI waits.
11. If the repository's branch rules list required checks, keep the names of the jobs unchanged (renaming needs the owner),
    and tell the owner which checks are required; whether to keep only `Changes` required is the owner's decision.

Verify before you report:
- Run the decision script locally on real commits of this repository and show the result for: documents on top of a green run
  (false), documents on top of a cancelled or failed run (true), a code change (true), a pull request's first run with only
  documents (false when the base is green), a rename of a script into docs/ (true), workflow_dispatch (true).
- shellcheck on both scripts; parse every workflow as YAML.
- After pushing, push one documents-only commit on top of a green code run and show from the GitHub API that `changes` passed
  and every other job is `skipped` within about a minute, and that the pull request is mergeable.

Report: the files changed, the commit SHAs, the decision table above, the two run URLs (code run, documents-only run), and any
required check that needs the owner.
```
