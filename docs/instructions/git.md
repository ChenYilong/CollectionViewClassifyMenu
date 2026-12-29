# Git, branches and repository hygiene

Tag: `git`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[git] Git, branches and repository hygiene`; read this file when a task touches the tag. Moved from AGENTS.md word for word on 2026-11-22, when
AGENTS.md was limited to 200 lines; section names are unchanged, so a reference such as AGENTS.md "Branches and pull requests" now
means the section of that name here.


## Read this file before every git operation

- **Before any git operation, read this whole file, every line, and only then run the operation** (owner's rule,
  2026-11-22): `git commit`, `push`, `merge`, `pull`, `branch`, `checkout`, `rebase`, `reset`, `rm`, `mv`, tags, and
  `gh pr` create / merge. The rules below (pull request first, `check-branch-pr.sh`, the `.gitignore` sync, the
  staged-diff check, never pushing to `master` / `main` without the user) are easy to miss when only the short form in
  AGENTS.md is read.


## Git over HTTP/1.1 first

- **Every git command that talks to a remote over HTTPS (clone, fetch, pull, push, `ls-remote`, submodule updates) uses
  HTTP/1.1 first, before HTTP/2** (owner's rule, 2026-12-02): `git -c http.version=HTTP/1.1 <command>`, or once per clone
  `git config http.version HTTP/1.1`. Scripts that clone or fetch another repository pass the same option.
- Why: downloading the large CYLTabBarController repository (about 291 MB with all its branches) over HTTP/2 through the
  session proxy had its HTTP/2 stream cancelled mid-transfer (`RPC failed`, `stream ... was not closed cleanly`,
  `CANCEL (err 8)`), and the clone or fetch failed. HTTP/1.1 does not share one connection between streams and finished.
- HTTP/2 only when HTTP/1.1 itself fails with a protocol error; say so in the report. Retry network errors as usual
  (up to 4 times with backoff); a retry does not switch back to HTTP/2.
- The same rule is in [ci-cd.md](ci-cd.md#git-over-http11-first): CI waits and local verification fetch the same repositories.


## Branches and pull requests

- **Every new branch gets a pull request right away, without asking.** As soon as a branch is created and first
  pushed, open its pull request (`gh pr create --base <source branch>`) and give the link in the reply.
- Target (base) branch: the branch the new one was created from (its source branch), preferred; otherwise `main` or
  `master`.
- Opening is automatic; merging still follows the rules of the repository and the user's approval.
- **A branch with commits always has an open pull request.** Never create a branch and keep committing to it
  without a pull request: the commits of a branch without one are ignored (nobody reviews or merges them).
- **Before every commit, check the branch's pull request** (`bash scripts/check-branch-pr.sh`). If the branch has no
  open pull request (none yet, or the previous one was closed or merged), open a new one before committing.
- **Target (base) of a new pull request:** the branch of the pull request that was active (open) before the new branch
  was created, preferred; only when there is none, `master` (or `main`).
- **More than two open pull requests: stop and ask the user** whether to create a new branch and pull request or to keep
  committing on the current branch. More than two open branches make merging hard and leave no sensible target branch
  for each.
- **Commit and push at the end of every answer, without asking, on any branch other than `master` / `main`.** When
  a question-and-answer turn ends and the current branch is not `master` or `main`, commit the work (following the
  checks above: an open pull request, `bash scripts/check-branch-pr.sh`) and push it. This is safe: the code is always
  on a branch, never pushed to `master` / `main`, so a push carries no risk that needs a question first. Never push to
  `master` / `main` this way.
- Details: `.agents/skills/cyl-commit/`. The same rule is in the vault's root `instructions.md` (section 15).


## Gitar auto-apply on every new pull request

- **Each time a pull request is created, enable Gitar auto-apply on all open pull requests** (owner's rule, 2026-12-29):
  post a comment whose whole body is `gitar auto-apply:on`, for example
  `gh pr comment <number> --body 'gitar auto-apply:on'`.
- Post it once per pull request. Check first and skip a pull request that already has it:
  `gh pr view <number> --json comments -q '.comments[].body' | grep -qxF 'gitar auto-apply:on'`.
- It lets Gitar push fixes to the pull request's branch, so fetch the branch before pushing to it again.


## Repository hygiene

- Ignore macOS AppleDouble metadata (`._*`), `.DS_Store`, and stray doubled-dot
  copies such as `..git`, `..github`, `..gitignore`, and `..claude`.
- If such files are already tracked, remove them from Git's index while
  preserving local files; never commit them. Do not rewrite published history
  without explicit approval.
- If AppleDouble files inside `.git/objects` interfere with Git, inspect the
  exact files and preserve them before removing them; run `git fsck --full`
  afterward. Do not blindly delete files from Git's object store.
- Stage only intended changes and check the staged diff before committing.
- Before every commit, update `.gitignore` from CYLTabBarController's
  `.gitignore` (its newest commit, see "CYLTabBarController reference and
  dependency"): add every file and folder it ignores, and
  change only what does not match this project (project names such as
  `CYLTabBarController.xcodeproj`, example folder names). Keep this project's
  own rules. Then run `git ls-files -ci --exclude-standard`: remove every
  tracked file it lists from the index (`git rm --cached`, local files kept),
  after checking that nothing needs it (CocoaPods workspaces and lock files are
  regenerated by `pod install` in the CI scripts).
