# Agent instructions

CollectionViewClassifyMenu is an Objective-C iOS demo with a collapsible
collection-view menu and a multiple-choice filter. Read `README.md` and the
relevant source before changing behavior. If documentation and code disagree,
verify the behavior and update the applicable documentation.

## [behavioral] Behavioral guidelines: read in full first

- **Read [docs/instructions/behavioral.md](docs/instructions/behavioral.md) in full, every line, before any task.** It is required reading, not a summary: think before coding (state assumptions, ask when unclear), simplicity first, surgical changes, goal-driven execution with verifiable success criteria. Where it and a project rule below differ, the project rule decides.

## [instructions] How these instructions are organized

- Every rule is filed under a tag, and each tag is a visible heading here: `## [<tag>] <title>`. Read the headings
  whose tags match the task (testing, windows, macos, docs, …) and open the linked file for the details.
- This file stays at 200 lines or fewer. When a tag's text would push it over, the overflow goes into
  `docs/instructions/<tag>.md`, linked here with a relative path; the heading and a short form stay here.
- Section names are unchanged in the tag files: a reference such as AGENTS.md "Fix issues in the core first" means
  that section in the tag file listed below. CLAUDE.md, `docs/instructions.md`, `scripts/instructions.md` and
  `harmony/instructions.md` use the same tag headings. Details: `docs/instructions/skills/cyl-instructions/SKILL.md`.

| Tag | Covers | Details |
|:---|:---|:---|
| `instructions` | how these files are organized (tags, 200-line limit; no tag file) | [cyl-instructions skill](docs/instructions/skills/cyl-instructions/SKILL.md) |
| `behavioral` | behavioral guidelines, read in full before any task | [behavioral.md](docs/instructions/behavioral.md) |
| `workflow` | task log, task start, acceptance score, issue progress | [workflow.md](docs/instructions/workflow.md) |
| `sessions` | session roles, shared emulators, running scripts | [sessions.md](docs/instructions/sessions.md) |
| `windows` | Windows-only notes: shell, paths, HarmonyOS and Android tools | [windows.md](docs/instructions/windows.md) |
| `macos` | macOS-only: Xcode, CocoaPods, iOS simulator | [macos.md](docs/instructions/macos.md) |
| `testing` | example tests, parity tables, CI/CD, screenshots | [testing.md](docs/instructions/testing.md) |
| `ci-cd` | read it in full before any CI/CD step; local CI before GitHub CI; environments, workflows and pub.dev on this machine; a release version is never below CYLTabBarController's | [ci-cd.md](docs/instructions/ci-cd.md) |
| `harmonyos` | x86_64 emulator, accessibility-first UI tests | [harmonyos.md](docs/instructions/harmonyos.md) |
| `code` | naming, comments, commits, Swift core, core first, bugs | [code.md](docs/instructions/code.md) |
| `dependencies` | CYLTabBarController pins, licenses, resources, upstreams | [dependencies.md](docs/instructions/dependencies.md) |
| `examples` | example demo rules, search bars, tab bars | [examples.md](docs/instructions/examples.md) |
| `resources` | images and other resource files, the same on every platform | [resources.md](docs/instructions/resources.md) |
| `i18n` | localization bundles and lookups | [i18n.md](docs/instructions/i18n.md) |
| `accessibility` | accessibility everywhere | [accessibility.md](docs/instructions/accessibility.md) |
| `docs` | documentation assets, bilingual documents | [docs.md](docs/instructions/docs.md) |
| `assets` | attachments: local image repository first, then pull, then network | [assets.md](docs/instructions/assets.md) |
| `git` | branches, pull requests, repository hygiene | [git.md](docs/instructions/git.md) |
| `memory` | claude-mem: learn-codebase exports, watch roots, privacy before commit | [memory.md](docs/instructions/memory.md) |
| `docs-lookup` | finding the document a prompt refers to | [docs-lookup.md](docs/instructions/docs-lookup.md) |
| `reply-greeting` | greeting at the start of every reply | [reply-greeting.md](docs/instructions/reply-greeting.md) |
| `repo-scope` | file reading stays inside this repository | [repo-scope.md](docs/instructions/repo-scope.md) |

## [workflow] Tasks and workflow

- Record every task in `docs/` before starting it: a `TODO` entry with the context, the requirements and the user's
  prompt verbatim; mark it done with the result and evidence (commits, tests, screenshots).
- Check the other sessions first (same branch? duplicate task?). Write `TODO (branch <branch>): <task>` at the top of
  the first reply. Give the task acceptance criteria (100 = full marks, pass 60 unless stated) and score until it
  passes; write the missing points into the document and list them as `TODO` at the end of the session.
- A question for the owner goes to the advisor first: it decides what the owner already decided or instructed ([workflow.md](docs/instructions/workflow.md#questions-for-the-owner-the-advisor-reviews-them-first)).
- Keep every issue in `docs/issue-progress.md`; after each fix commit add its URL and the new score.
- Sections: [Task log in docs/](docs/instructions/workflow.md#task-log-in-docs) · [Task start: TODO, branch, acceptance score](docs/instructions/workflow.md#task-start-todo-branch-acceptance-score) · [Issue progress](docs/instructions/workflow.md#issue-progress).

## [sessions] Sessions and shared devices

- Session names: `Mac…` sessions mainly do iOS; `Win…` sessions do Android, HarmonyOS, the mini program and the
  Android runs of Flutter and React Native. When both are active, route each platform's part to its owner.
- Emulators and simulators are shared: tell the other sessions before restarting a hung one and when it is back; an
  emulator that will not boot is restarted without asking.
- Run scripts with bash (`bash script.sh`, `bash <<'EOF'`), never in the interactive zsh.
- **Before you run a simulator, read [Simulators and emulators: stop them when the work is done](docs/instructions/sessions.md#simulators-and-emulators-stop-them-when-the-work-is-done), or this text:** after running a
  simulator and finishing the test or screenshots, immediately kill the app and the simulator process (your own devices
  only: `xcrun simctl terminate <udid> <bundle id>`, `xcrun simctl shutdown <udid>`; never `shutdown all` or a broad `pkill`);
  start them again when needed. Do not leave the app or the simulator running after the task is done.
- Sections: [Session roles by name: Mac for iOS, Win for the other platforms](docs/instructions/sessions.md#session-roles-by-name-mac-for-ios-win-for-the-other-platforms) · [Shared emulators and simulators](docs/instructions/sessions.md#shared-emulators-and-simulators) · [Running scripts](docs/instructions/sessions.md#running-scripts).

## [windows] Windows-only scenarios

- Git Bash needs `MSYS_NO_PATHCONV=1` for `hdc shell` paths; `hdc` misreads some absolute paths (use relative ones); Python is `py -3` with `PYTHONUTF8=1`.
- The HarmonyOS emulators are x86_64: use the `emulator` target (see [harmonyos](docs/instructions/harmonyos.md)). Windows cannot build iOS or run Rive and PAG playback: hand those to the macOS session or CI.
- Example backdrop colours come from iTerm2: forward that reading to a macOS session. Details: [windows.md](docs/instructions/windows.md).

## [macos] macOS-only scenarios

- iOS 15.0 minimum; keep `objectVersion = 46` and `compatibilityVersion = "Xcode 3.2"`; never commit Xcode user state or derived data; the podspec stays for existing users but CI no longer lints it (examples use SwiftPM).
- Local runs use the developer's Mac (assume macOS 27, Xcode 27; `scripts/simulator-id.sh`); the iOS build of every pin move is done on macOS (SwiftPM, no `pod install`). The macOS (arm64) session also runs Rive and PAG playback tests.
- Sections: [Xcode and CocoaPods](docs/instructions/macos.md#xcode-and-cocoapods); CI runners: [testing.md](docs/instructions/testing.md#cicd-and-example-screenshots).

## [testing] Testing, parity and CI

- Example tests: one test class per feature, one file each; shared helpers are protocols in
  `Example-Shared/TestSupport/`. UI tests find controls through accessibility first.
- Parity tables: source API | description | counterpart (`TODO` by default); score = rows with a counterpart / all
  rows × 100; loop until 100, core first, then the reverse table. Generated tables are never edited by hand.
- CI results: run locally first, else forward (`mac...` sessions: iOS; `win...`: the rest), GitHub CI last. CI follows
  CYLTabBarController's `ios.yml` (`MACOS_RUNNER`). Each build run makes Example screenshots; look at and show them.
  Screenshots are made only via `scripts/stitch-screenshots.py` / `.swift` (see `cyl-screenshots`) and stored in the image repository.
- Sections: [Example tests](docs/instructions/testing.md#example-tests) · [Parity tables and the score loop](docs/instructions/testing.md#parity-tables-and-the-score-loop) · [Local first, GitHub CI last](docs/instructions/testing.md#local-first-github-ci-last) · [CI/CD and Example screenshots](docs/instructions/testing.md#cicd-and-example-screenshots).

## [ci-cd] While CI runs, verify locally

- Documents-only pushes (Markdown, `docs/`, `LICENSE`) skip the CI jobs via each workflow's `changes` job (`scripts/ci-changes.sh`: a pull request that changes only documents since its merge base skips; a push skips when only documents changed since the nearest commit with a green run of the workflow; `if:` on the job, not its steps); never a skip marker; when the nearest earlier code commit has a green run the checks show skipped within a minute, otherwise CI runs; manual runs and renames into `docs/` always run CI. Draft pull requests skip every job; a skipped run is not a pass ([ci-cd.md](docs/instructions/ci-cd.md#draft-pull-requests-run-no-ci)). Every time you wait for a CI result: watch the run for up to 1 hour and keep fixing CI errors (log, reproduce, fix, push, watch again); meanwhile run the CI jobs' own commands locally on the same commit (table in [ci-cd-local.md](docs/instructions/ci-cd-local.md)); forward what this machine cannot run. Query CI through the GitHub MCP, never an unauthenticated curl; errors, 403/429 or empty answers are UNKNOWN ([ci-cd-tools.md](docs/instructions/ci-cd-tools.md#query-ci-through-the-github-mcp-never-an-unauthenticated-curl)). Before any git operation read [git.md](docs/instructions/git.md) in full; fetch and push over HTTP/1.1 first ([ci-cd-tools.md](docs/instructions/ci-cd-tools.md#git-over-http11-first)). After every pushed commit, list the queued or running runs it made pointless (superseded heads, closed pull requests; the commit's own pull request first) with `bash scripts/ci-stale-runs.sh` and cancel them (`--cancel`) or give the owner the `gh run cancel <id>` lines; never cancel a head's run ([ci-cd.md](docs/instructions/ci-cd.md#on-every-commit-stop-the-ci-runs-it-made-pointless)). Dry-run local CI to all green before GitHub CI reports, post the dry-run table on the pull request, and close every gap a GitHub-only failure shows ([ci-cd-local.md](docs/instructions/ci-cd-local.md#dry-run-local-ci-to-green-post-it-on-the-pull-request-explain-every-github-only-failure)); once it is green, the advisor (else the default model) reviews the pull request, posts review comments, then the default model fixes and replies ([ci-cd-local.md](docs/instructions/ci-cd-local.md#after-the-dry-run-is-green-advisor-review-comments-on-the-pull-request-fixes-replies)). In a dry-run local CI, slim and drive the simulators with mobai's `simslim` first (`brew install mobai-app/tap/simslim` if missing; on Apple silicon with the Intel `brew` first, use `/opt/homebrew/bin/brew`) ([ci-cd-local.md](docs/instructions/ci-cd-local.md#dry-run-local-ci-simulator-work-goes-through-mobai-simslim-first)). Other repositories: [docs/prompts/ci-documents-only.md](docs/prompts/ci-documents-only.md). A release version is never below `s.version` of CYLTabBarController's `master` podspec (line 3): `scripts/check-version-floor.sh`, on every platform.

## [harmonyos] HarmonyOS

- x86_64 emulator (install error 9568347): the default HAP's Rive and PAG libraries are arm64-only. Use the entry's
  `emulator` target / `emulatorTest` mode (`ui-test.sh` picks them); CYLTabBarController's `CYLAnimatedItemView`
  shows PAG and Rive as still images there. Never add the ABI filter to the default target.
- Rive and PAG tests that need arm64: plan 1, x86_64 libraries from GitHub in `CYLAnimatedItemView`, guarded by the
  running architecture (the debug build guard was removed with the owner's approval, 2026-11-23, [harmonyos.md](docs/instructions/harmonyos.md)); compile and
  no crash first, then playback. Plan 2 if it fails: forward the tests to the macOS (arm64) session.
- All HarmonyOS code is accessible and localized (`accessibilityText`, groups, decorative icons, `fp` sizes); UI tests
  locate controls by localized label, then description, then id.
- Sections: [HarmonyOS: the HAP will not install on an x86_64 emulator (arm64-only Rive and PAG)](docs/instructions/harmonyos.md#harmonyos-the-hap-will-not-install-on-an-x86_64-emulator-arm64-only-rive-and-pag) · [HarmonyOS: accessibility, localization and accessibility-first UI tests](docs/instructions/harmonyos.md#harmonyos-accessibility-localization-and-accessibility-first-ui-tests) · [Flutter calls the HarmonyOS tab bar core](docs/instructions/harmonyos.md#harmonyos-the-flutter-example-calls-the-harmonyos-tab-bar-core).

## [code] Code, Swift core and bugs

- `CYL` prefix, `cyl_` category methods; keep public APIs; document user-visible changes and verify them.
- Public API comments are blocks (`/*! … */` in Objective-C headers, `/** … */` in Swift and other languages), never
  stacked one-line comments (`docs/instructions/skills/cyl-comments/`).
- Commits: `git cz` style (`<type>(<scope>): <emoji> <summary>`), English only, with the author line
  `By @ChenYilong <luohanchenyilong@163.com>`; check with `scripts/check-commit-message.sh`.
- Every iOS example is Swift; the core is moving to Swift (`docs/Swift-Migration.md`); core quality first, examples
  last.
- Fix issues in the core first (the code published to a registry); an example-layer fix is the last resort, asked
  for first and recorded in `docs/example-layer-fixes.md`. Bugs: record, screenshot, fix, screenshot again; animation
  and icon + title bugs are fixed in CYLTabBarController's animated item.
- Sections: [Code and naming](docs/instructions/code.md#code-and-naming) · [Swift examples and a Swift-friendly core](docs/instructions/code.md#swift-examples-and-a-swift-friendly-core) · [Fix issues in the core first](docs/instructions/code.md#fix-issues-in-the-core-first) · [Bugs: record, screenshot, fix in CYLTabBarController's animated item](docs/instructions/code.md#bugs-record-screenshot-fix-in-cyltabbarcontrollers-animated-item).

## [dependencies] Dependencies, licenses and resources

- CYLTabBarController means its newest **release tag** (owner, 2026-12-06: [Q1](docs/issue-progress.md#owner-quotes-moved-from-the-instruction-files)): run `scripts/cyl-tabbar-latest-commit.sh`
  before every build and move every pin (Podfiles `:tag`, `Package.swift`, Flutter, React Native, Android, mini program) in one commit; its
  `--check` lists a drift, and a documented exception (`scripts/cyl-tabbar-latest-commit.allow`) only prints a note. Copied HarmonyOS and
  mini program sources keep their recorded commit until copied again. CYLSearchViewController pins the same.
- Every published package ships its license in its resource container; bundled animation files stay unmodified
  (documented exceptions only); upstream projects of a port: bring in their open pull requests and track their issues.
- Sections: [CYLTabBarController reference and dependency](docs/instructions/dependencies.md#cyltabbarcontroller-reference-and-dependency) · [License in every published package](docs/instructions/dependencies.md#license-in-every-published-package) · [Bundled animation files](docs/instructions/dependencies.md#bundled-animation-files) · [Upstream projects (translations and ports)](docs/instructions/dependencies.md#upstream-projects-translations-and-ports).

## [resources] Resource files

- Core images are the same on every platform: byte copies of the iOS files in each core library's resource folder, made
  and checked with `scripts/sync-core-images.py [--check]`; new core images live in folder bundles. [resources.md](docs/instructions/resources.md).

## [examples] Example demo rules

- Animation screens on every platform offer Play all, a speed slider and a loop switch (`docs/example-demo-rules.md`).
- A demo screen that needs a sectioned list uses the tag list (titles + icons, a tail fold control (the last tag, icon only, itself a Liquid Glass tag), a colourful page behind the list (set in one shared place; the library draws one Liquid Glass card per section, the example draws no plate; long headers use headerMaxLines 2, icon colours are static template colours through menuStyleForItem + setIconColor, never .alwaysOriginal), tap = cell tap, long press = subtitle callout, `titleMaxLines`), then re-tests contact-list reordering.
- A search bar never covers any view. Tab bars are CYLTabBar, at the bottom; pushed screens hide it; set `navigationItem.title`, not the tab root's `title`. iOS examples and CI use SwiftPM, never CocoaPods; README shows SwiftPM only; try Flutter's SwiftPM support, leave React Native as is (no SwiftPM path yet); a dependency without SwiftPM: ask the advisor, then a new SwiftPM repository if needed ([examples.md](docs/instructions/examples.md#ios-examples-and-ci-use-swift-package-manager-not-cocoapods)).
- Tag list and CYLTabBar: Liquid Glass first, one switch to flat; behind the bar an animated wave gradient in the iTerm2 colours, light in light mode and dark in dark mode; components keep their own colours. Mini Program: use the AppID stored locally on the Windows computer (never commit it); a macOS session forwards Mini Program development to a Windows session.
- Sections: [Example demo rules](docs/instructions/examples.md#example-demo-rules) · [Sectioned lists use the tag list](docs/instructions/examples.md#sectioned-lists-in-demos-use-the-tag-list) · [Search bars](docs/instructions/examples.md#search-bars) · [Tab bars](docs/instructions/examples.md#tab-bars) · [Liquid Glass and the gradient](docs/instructions/examples-liquid-glass.md#liquid-glass-first-and-an-animated-gradient-behind-the-tab-bar) · [Mini Program AppID](docs/instructions/examples-miniprogram.md#mini-program-appid-and-who-develops-it) · [Target names](docs/instructions/examples.md#target-names-no-clash-with-a-package-target). Target names: no target of an example project has the name of a target in a Swift package it depends on (name the app target `<Name>-App`). Xcode 26.6 gave both one intermediates folder and failed with `Multiple commands produce`; Xcode 27.2 did not, so a green local build does not clear it. Check after adding or renaming a target or a package.

## [i18n] Internationalization and localization

- One bundle per module; the core bundle stays and its keys are stable. Strings go through the level's lookup (`CYLMenuLocalizedString`, one function per example); no user-facing literal in code.
- Before a commit that touches strings: `python3 scripts/check-localization.py`; the Localization CI blocks like a failing test.
- Sections: [Internationalization and localization](docs/instructions/i18n.md#internationalization-and-localization).

## [accessibility] Accessibility

- The core and every example support VoiceOver, Voice Control, Switch Control, Full Keyboard Access, Dynamic Type, Reduce Motion, Bold Text and Increase Contrast. Every control has a localized label; decorative views are hidden; core views have stable identifiers. A change that adds a control without accessibility is not done.
- Sections: [Accessibility](docs/instructions/accessibility.md#accessibility).

## [docs] Documentation

- Attachments never go into this repository: image repository `ChenYilong/ChenYilong`, folder `CollectionViewClassifyMenu/docs/assets`, raw URL links; finding them: [assets](docs/instructions/assets.md).
- `README.md` and the converted documents in `docs/` are bilingual (`docs/Bilingual-Documentation.md`); check with
  `python3 scripts/bilingual-docs.py check <file> --against origin/master`.
- Sections: [Documentation assets](docs/instructions/docs.md#documentation-assets) · [Documentation: bilingual Chinese–English (added 2026-11-20)](docs/instructions/docs.md#documentation-bilingual-chineseenglish-added-2026-11-20).

## [assets] Attachments: local image repository first

- To load an attachment (above all an image), map its URL (`…/ChenYilong/ChenYilong/blob/master/CollectionViewClassifyMenu/docs/assets/<file>` or raw) to `../ChenYilong/CollectionViewClassifyMenu/docs/assets/<file>` (the image repository cloned next to this one) and read that; not found: `git -C ../ChenYilong pull` and read again; still not found: load the network URL. [assets.md](docs/instructions/assets.md).

## [git] Git, branches and repository hygiene

- **Before any git operation (commit, push, merge, branch, rebase, reset, `gh pr`), read [docs/instructions/git.md](docs/instructions/git.md) in full,
  every line, then run the operation.**
- Every new branch gets a pull request right away; a branch with commits always has one. Run
  `bash scripts/check-branch-pr.sh` before every commit; more than two open pull requests: ask the user first.
- At the end of every answer on a branch other than `master` / `main`, commit and push.
- Never commit `._*`, `.DS_Store` or doubled-dot copies; never rewrite published history without approval. Git over HTTPS uses HTTP/1.1 first (`git -c http.version=HTTP/1.1 …`): HTTP/2 streams were cancelled while downloading the large CYLTabBarController repository ([git.md](docs/instructions/git.md#git-over-http11-first)).
- Sections: [Git over HTTP/1.1 first](docs/instructions/git.md#git-over-http11-first) · [Branches and pull requests](docs/instructions/git.md#branches-and-pull-requests) · [Repository hygiene](docs/instructions/git.md#repository-hygiene).

## [memory] Memory: learn-codebase exports and claude-mem

- **Before running `/claude-mem:learn-codebase`, read [docs/instructions/learn-codebase/README.md](docs/instructions/learn-codebase/README.md) in
  full**: where the export goes, how to set `CLAUDE_MEM_MEMORY_WATCH_ROOTS` on a computer, and how to remove private
  data before committing it; its continuations [memory-export.md](docs/instructions/memory-export.md) and [memory-upkeep.md](docs/instructions/memory-upkeep.md) too. Sections: [Read before running learn-codebase](docs/instructions/memory.md#read-before-running-learn-codebase).

## [docs-lookup] Finding the document a prompt refers to

- When a prompt mentions a related document without naming it, find it in memory and the conversation context first:
  prefer the file mentioned most often and most recently. Still unclear: create a new document instead of searching.
- Never scan the contents of every file under `docs/`, and never read a document under `docs/` in full unless the owner
  names it and asks for a full read, or authorizes it. Details: [docs-lookup.md](docs/instructions/docs-lookup.md).

## [reply-greeting] Reply greeting

- Start every reply with `Hi, <OS>/<folder>:`, then answer. `<folder>` is the folder name of the Git project the session works in, **not** the folder the agent was started in, e.g. `Hi, macOS/CYL CollectionView Classify Menu:`. Details: [reply-greeting.md](docs/instructions/reply-greeting.md).

## [repo-scope] File reading stays inside this repository

- **By default, read only files inside this Git repository. One outside file needs no authorization; two or more do:** ask the advisor whether they are necessary (yes: read them), the owner only if it cannot decide. Never unrelated folders.
- The repository is the Git project named by `<folder>` in the reply greeting (see [reply-greeting](docs/instructions/reply-greeting.md)). Details: [repo-scope.md](docs/instructions/repo-scope.md).
