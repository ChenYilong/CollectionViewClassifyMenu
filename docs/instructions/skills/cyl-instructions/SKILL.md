---
name: cyl-instructions
description: Keep this project's instruction files (AGENTS.md, CLAUDE.md, docs/instructions.md, scripts/instructions.md, harmony/instructions.md) organized by tag, each under 200 lines, with the full rules in docs/instructions/<tag>.md. Use when adding, moving or looking up a rule.
---

# Instructions by tag

## Rule (owner's request, 2026-11-22)

- Every rule in an instruction file sits under a visible tag heading: `## [<tag>] <title>`. A heading is never hidden
  or folded away.
- Tags in use (the `## [<tag>]` headings of AGENTS.md at commit `2e537dae`): `behavioral`, `instructions`, `workflow`, `sessions`,
  `windows`, `macos`, `testing`, `ci-cd`, `harmonyos`, `code`, `dependencies`, `resources`, `examples`, `i18n`, `accessibility`, `docs`,
  `assets`, `git`, `memory`, `docs-lookup`, `reply-greeting`, `repo-scope`. Each has a file `docs/instructions/<tag>.md` except
  `instructions`. Add a new tag only when no existing one fits, and add it to the tag table in AGENTS.md (the table has a row for every tag).
- Every instruction file stays at 200 lines or fewer. When a tag's text would push a file over, move the overflow into
  `docs/instructions/<tag>.md` (one file per tag) and link it from the tag heading with a relative path, so the details
  are read only when the task touches that tag.
- The tag files keep the moved sections word for word, with their original headings, so a reference such as
  AGENTS.md "Fix issues in the core first" still finds its section (now in `docs/instructions/code.md`).

## Instruction files, skills and the learn-codebase README (tag `instructions`, 2026-12-27)

| Category | Files | 200-line limit |
|:---|:---|:---|
| instruction | `AGENTS.md`, `CLAUDE.md`, `docs/instructions.md`, `scripts/instructions.md`, `harmony/instructions.md`, `docs/instructions/*.md` | yes; a tag file continues in `docs/instructions/<tag>-<topic>.md` |
| skill | `docs/instructions/skills/*/SKILL.md` | yes; the tail moves to `docs/instructions/skills/<name>.md` |
| learn-codebase | `docs/instructions/learn-codebase/README.md` (`docs/learn-codebase/README.md` only points to it) | yes; continues in `memory-export.md` and `memory-upkeep.md` |
| other, not limited | `.claude/settings.json`, `.claude-plugin/`, `docs/instructions/learn-codebase/notes/` (generated, watched by claude-mem), the reference files beside a `SKILL.md` | no |

- A skill keeps its frontmatter and main body at its path: `.claude-plugin/plugin.json`, the SwiftPM mirror and the `curl`
  line in `README.md` load it from there. Its pointer to a continuation is a relative link into `docs/instructions/skills/`
  (owner's decision, 2026-12-28): the mirror ships that folder, and the `curl` line fetches the file it needs.
- After updating a vendored skill from upstream, move its tail again.

## Required reading

- `docs/instructions/behavioral.md` is linked at the top of AGENTS.md and CLAUDE.md under `## [behavioral]` and must be read in full, every
  line, before any task. Keep that link at the top of both files.

- `docs/instructions/git.md` must be read in full before any git operation (AGENTS.md and CLAUDE.md say so under `[git]`).

## Adding a rule

1. Pick the tag. Write the full rule in `docs/instructions/<tag>.md` (under an existing section or a new `##` section).
2. Add a one-line short form under `## [<tag>]` in AGENTS.md (and in a folder's `instructions.md` when it concerns that
   folder), with a link to the section.
3. Check the sizes: `wc -l AGENTS.md CLAUDE.md docs/instructions.md scripts/instructions.md harmony/instructions.md`
   (each 200 or fewer; AGENTS.md has 198 lines, the others 119, 121, 53 and 41).
4. Write it in English.

When the owner gives a new rule in a prompt (owner's request, 2026-11-30):

1. First say which tag it belongs to, before writing it.
2. Keep AGENTS.md and CLAUDE.md within 200 lines each: the full text goes into the best file in `docs/instructions/`.
3. Update the skill that covers the tag, or add a skill when none does, so that the rule is saved where a task will
   find it. Instruction and skill files are written in English only; the verbatim prompt, in its own language, goes
   into the task log.
4. Carry the rule out once in the same task, and record which parts are done and which are still open.

## Looking up a rule

- Read the tag table at the top of AGENTS.md, then the headings whose tags match the task (for example `testing` and
  `harmonyos` for a HarmonyOS UI test, `windows` on a Windows session, `macos` for Xcode work), then the linked
  `docs/instructions/<tag>.md`.
