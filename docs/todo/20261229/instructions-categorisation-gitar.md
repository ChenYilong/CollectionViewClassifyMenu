# TODO (2026-12-29, `ChenYilong/docs-split-instructions-learn`): categorise the instruction files, record the Gitar rule

Status: DONE (see Result).

## Prompt (verbatim)

> Locate the relevant 'instructions' files for this project (which may include the 'instructions' file for the agent
> Claude in the root directory). First, confirm the categorisation of the following content. If the 'agent-Claude' files
> exceed the 200-line limit per file, prioritise placing the appropriate files in the 'instructions' folder within 'docs',
> along with the 'skills' files and the 'learn-codebase' files (if 'docs/learn-codebase/README.md' does not exist, create
> a new file to ensure successful creation; write it entirely in English). Furthermore, execute the following command only
> once during this task: git ar auto-apply:on. Before performing any Git operations, you must read the relevant Git tag
> file in full. Only then should you proceed with the Git operations. Each time a new pull request (PR) is created, you
> must enable auto-apply for all open PRs using the following command: gitar auto-apply:on

Reading used: `git ar auto-apply:on` and `gitar auto-apply:on` are the same Gitar command, posted as a pull request
comment.

## Context

`master` at `701a857`. Two open pull requests already do most of the request, so their work is not repeated here:

- #103 (`cf3c5cf`): splits every instruction file and skill entry file over 200 lines, `docs/learn-codebase/README.md`
  included.
- #109 (`3fbe77c`): moves the skills and learn-codebase files under `docs/instructions/` and leaves a 4-line
  `docs/learn-codebase/README.md` that points at them.

## Categorisation (lines: `master`, #103, #109)

| Files | Category | `master` | #103 | #109 |
|:---|:---|---:|---:|---:|
| `AGENTS.md` | agent: short forms and links | 198 | 198 | 198 |
| `CLAUDE.md` | agent: Claude entry, imports `AGENTS.md` | 119 | 119 | 119 |
| `docs/instructions.md`, `scripts/instructions.md`, `harmony/instructions.md` | folder instructions | 121, 53, 41 | 200 or fewer | 200 or fewer |
| `docs/instructions/ci-cd.md` | project instructions, tag `ci-cd` | 410 | 163 | 443 |
| `docs/instructions/examples.md` | project instructions, tag `examples` | 399 | 189 | 399 |
| other `docs/instructions/<tag>.md` | project instructions | 189 or fewer | 200 or fewer | 200 or fewer |
| `.agents/skills/cyl-verify/SKILL.md` | skill entry | 220 | 145 | 220 |
| `.agents/skills/integrate-collectionviewclassifymenu/SKILL.md` | skill entry | 261 | 175 | 261 |
| `.agents/skills/ios-accessibility/SKILL.md` | skill entry | 354 | 166 | 354 |
| `.agents/skills/ios-localization/SKILL.md` | skill entry | 328 | 195 | 328 |
| `.agents/skills/swift-concurrency/SKILL.md` | skill entry | 211 | 154 | 211 |
| `.agents/skills/uikit-accessibility-auditor/SKILL.md` | skill entry | 209 | 169 | 209 |
| `docs/learn-codebase/README.md` | learn-codebase | 461 | 145 | 4 (461 moved) |
| other skill files (`references/`, `migration-patterns/*.md`) | third-party skill references, not agent files | some over 200 | unchanged | moved |
| `docs/learn-codebase/notes/` | generated learn-codebase export | some over 200 | unchanged | moved |

`AGENTS.md` and `CLAUDE.md` are within the limit, so nothing moves in this pull request.
`docs/learn-codebase/README.md` exists and has no Chinese text, so no file is created.

## Acceptance criteria (100, pass 60)

| Criterion | Points | Got |
|:---|---:|---:|
| Categorisation with line counts, overlap with #103 and #109 recorded | 30 | 30 |
| Every file over 200 lines that the request covers is split on `master` | 30 | 0 |
| Gitar rule saved where a task finds it | 20 | 20 |
| Draft pull request, Gitar comment on every open pull request (none posted on #110) | 20 | 20 |

## Result

Score 70. `TODO (-30)`: the splits are on #103 and not on `master`; the owner decides the merge order of #103 and #109.
A trial merge of the two heads conflicts, `ci-cd.md` and the learn-codebase README included, and the second one to merge
must split the files the first one moved or grew.

This file holds the task log because `docs/issue-progress.md` is far over 200 lines.

Pull request: #111 (draft). Only #111 lacked the comment and got it in this task.

Open for the owner: #110 comes from an outside contributor's branch. This task posted nothing there, but it already
had the comment (ChenYilong account, 2026-12-29 02:54 UTC), so Gitar may push to that branch.
