# Memory: learn-codebase exports and claude-mem

Tag: `memory`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[memory] Memory: learn-codebase exports and claude-mem`; read this file when a task touches the tag.


## Read before running learn-codebase

- **Before running `/claude-mem:learn-codebase`, read [docs/instructions/learn-codebase/README.md](learn-codebase/README.md) in
  full** (owner's rule, 2026-11-29). The procedure is kept there.
- The export goes into one stable folder, `docs/instructions/learn-codebase/notes/`, updated in place with no date in any name (owner's decision, 2026-12-16;
  the request names `OUTPUT_DIR` and `SKILLS_DIR`), not into the claude-mem deliverables folder. Before a run, the guide's preflight (section 0)
  must print `OK`. The skills in `docs/instructions/skills/` are updated while reading and reach the mirror (guide sections 8 to 10).
- Remove private data before claude-mem ingests the files and before they are committed; the repository is public.
- Every file of an export is committed, after its private data is removed (owner's decision, 2026-11-29). Only
  `docs/todo/**/memory/` stays local.
- `CLAUDE_MEM_MEMORY_WATCH_ROOTS` is set on each computer, with the project name `CollectionViewClassifyMenu`; the
  settings file is never committed.
