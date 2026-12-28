# Skill cyl-verify: continued

Moved word for word from [.agents/skills/cyl-verify/SKILL.md](../../../.agents/skills/cyl-verify/SKILL.md) on 2026-12-27, to keep that file at 200 lines or fewer. Paths written as code in this file are relative to `.agents/skills/cyl-verify/`.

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

Every example page that shows animations, on every platform, offers "Play all" (each animation restarts from progress 0), a speed slider and a loop switch, combined into one playback strategy applied live (accessibility labels and values included); verify all three on the page. Change the core when an example needs it. Rule, pages and status: [docs/example-demo-rules.md](https://github.com/ChenYilong/CollectionViewClassifyMenu/blob/master/docs/example-demo-rules.md).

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
device down. Say in the dry-run comment whether `simslim` was used. Full rule: `docs/instructions/ci-cd-local.md` ("Dry-run local CI: simulator work goes through mobai (simslim) first").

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
  over HTTP/2 its stream was cancelled mid-download. Details: `docs/instructions/ci-cd-tools.md`, "Git over HTTP/1.1 first".
