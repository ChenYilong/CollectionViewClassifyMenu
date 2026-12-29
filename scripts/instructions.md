---
title: Scripts folder instructions
date: 2026-11-08
tags: [scripts, cocoapods]
---

# Scripts folder instructions

Rules are grouped under tag headings (`## [<tag>] <title>`), the same tags as [AGENTS.md](../AGENTS.md); the full rules of each tag are in [docs/instructions/](../docs/instructions/).

## [workflow] Tasks and workflow

- Keep this folder's overview in `scripts.base` and follow the project instructions.

## [sessions] Sessions and shared devices

- Session roles by name (English rule, AGENTS.md "Session roles by name: Mac for iOS, Win for the other platforms"):
  before a task, check the active session names. A session whose name starts with `Mac` (case insensitive) mainly
  develops and tests iOS; one starting with `Win` (case insensitive) mainly develops the other platforms (Android,
  HarmonyOS, the mini program). When both are active, prefer handing each platform's part of a task to the matching
  session; when no session follows this naming, skip the rule and finish the task independently.

## [code] Code, Swift core and bugs

- Fix issues in the core first (AGENTS.md "Fix issues in the core first"): the core is the code published to a package registry (CocoaPods, Maven / Gradle, npm, pub.dev, ohpm); an example-layer fix is the worst option; when the core cannot fix a core defect, ask the user first and say why; record every example-layer fix and its reason in `docs/example-layer-fixes.md`.
- Bugs (AGENTS.md "Bugs: record, screenshot, fix in CYLTabBarController's animated item"): record first, then screenshot, then fix; animation and icon + title bugs are fixed in CYLTabBarController's animated item component, not in the examples; a demo that needs more gets a new component API from CYLTabBarController.

## [testing] Testing, parity and CI

- CI scripts follow CYLTabBarController: `unit-tests.sh <menu|example|swift>`, `library-warnings.sh`,
  `example-screenshots.sh` and `simulator-id.sh`. Keep them POSIX `sh` and clean under `shellcheck`.
- `example-screenshots.sh` runs in every build CI run; keep it producing one PNG per Example screen.
- `publish-screenshots.sh` copies them to the `ci-screenshots` branch, because artifact storage hosts change between runs.
- `stitch-screenshots.swift` (2026-11-18) stitches screenshots by AGENTS.md "Screenshots: stitching layout, update" and
  "Screenshots: header and footer": portrait, two columns, a header, a caption per panel and a footer in their own
  bands, original pixels. Usage is at the top of the file; checklist in `docs/instructions/skills/cyl-screenshots/SKILL.md`.
- `stitch-screenshots.swift --columns auto` (the default, 2026-11-18): one column, or two when the one-column image
  would be taller than a phone screen (height > 2.17 x width); `--columns 1` or `2` forces it.

## [ci-cd] CI/CD and releases

- Before any CI/CD operation (CI watch, release tag, registry publish, workflow or environment change), read
  [docs/instructions/ci-cd.md](../docs/instructions/ci-cd.md) in full and the workflow files and scripts the operation runs.
- Report the Local CI row before the GitHub CI row (Item / State table). Environments and workflow files: the owner's `gh`
  login (workflow scope), on this machine. pub.dev: first version by hand from `scripts/flutter-release.sh`'s copy.
- `scripts/release.sh`, `release-version.sh bump`, `publish-platforms.sh --publish` and the release workflows run
  `scripts/check-version-floor.sh <x.y.z>`: the version is never below CYLTabBarController's (`master` podspec, line 3);
  an unreadable floor stops the release. Tests: `scripts/test-version-floor.sh` (shellcheck job).

## [macos] macOS-only scenarios

- Release scripts validate the podspec and the matching remote Git tag before publishing.
- Publishing is explicit: never run `pod trunk push` as part of a build or test.
