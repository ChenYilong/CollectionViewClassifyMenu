# learn-codebase exports and claude-mem memory

Read this file in full before you run `/claude-mem:learn-codebase` in this repository.

It explains where the export goes, how to make claude-mem ingest it again on another computer, and how to remove private
data before committing it. It comes from the first export (2026-11-29, claude-mem 17.0.2). Facts about the folder watcher
were read from the claude-mem 17.0.2 source; check them again after an upgrade.

Placeholders: `<repo>` is the absolute path of your clone, `<home>` is your home folder, `<port>` is
`CLAUDE_MEM_WORKER_PORT` from your claude-mem settings. Never commit their real values.

Run the commands from the repository root in bash (Git Bash on Windows; PowerShell has no heredocs), with
`PYTHONUTF8=1` set on Windows. They use `py -3 -I` (Windows, where `python3` may be only a Microsoft Store
stub). On macOS and Linux use `python3 -I`.

## Order of work

0. Preflight: check the watch root (section 0).
1. Export into the repository.
2. Remove private data.
3. Split Markdown files over 64 KB.
4. Add the watch root and restart the worker.
5. Check that the files were ingested.
6. Commit.

Keep this order. The watcher stores what it reads in the claude-mem database (which cloud sync, if enabled, may upload),
so private data should be gone **before** the watcher sees a file. This README sits in the watched folder, so keep it
free of private data too.

**If a watch root for this folder already exists** (a second export on the same computer, or a clone at the same path),
the watcher reads new files as soon as they stop changing. Remove this repository's entry from the setting and restart
the worker first (step 4), or write and scrub the export in a git-ignored folder outside `docs/instructions/learn-codebase/` and move
it in after step 3.

## 0. Before every run: check the watch root (preflight)

Run this check **before the first file is read**. The notes only reach claude-mem if `<home>/.claude-mem/settings.json` has a watch
root for this repository; a run without it writes notes that are never imported.

The field is `CLAUDE_MEM_MEMORY_WATCH_ROOTS`: a **string** that holds a JSON array, one entry per project on this computer. An entry
belongs to this repository when **both** hold:

- its `path` resolves to `<repo>/docs/instructions/learn-codebase` (after `~` expansion), or to a folder that contains `OUTPUT_DIR` when the request
  names another output folder (section 1);
- its `project` is `CollectionViewClassifyMenu` (the project name of this repository; the folder name of a clone can differ).

Check it with this read-only script. Run it **from inside `<repo>`**; the optional first argument is `OUTPUT_DIR`, the optional second the
project name:

```sh
py -3 -I - <<'EOF'
import json, os, pathlib, subprocess, sys
repo = pathlib.Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True, encoding="utf-8").strip()).resolve()
out = (repo / (sys.argv[1] if len(sys.argv) > 1 else "docs/instructions/learn-codebase/notes")).resolve()
project = sys.argv[2] if len(sys.argv) > 2 else "CollectionViewClassifyMenu"
data_dir = pathlib.Path(os.environ.get("CLAUDE_MEM_DATA_DIR") or pathlib.Path.home() / ".claude-mem")
data = json.loads((data_dir / "settings.json").read_text(encoding="utf-8-sig"))
raw = data.get("CLAUDE_MEM_MEMORY_WATCH_ROOTS") or ""
roots = json.loads(raw) if raw.strip() else []
for r in roots:
    root = pathlib.Path(r["path"]).expanduser().resolve()
    if r.get("project") == project and (out == root or root in out.parents):
        print("OK:", project)
        sys.exit(0)
print("MISSING: no watch root for project", project, "that contains", out)
sys.exit(1)
EOF
```

The script prints no paths or other projects' names. Do not print them yourself into notes, commits or pull requests: they are machine-specific.

What to do with the result:

1. **`OK`:** go on with the run.
2. **`MISSING`:** stop, do not read the code yet. Append the entry with the script in section 4 (it keeps the other entries and the file's permissions;
   take a copy of `settings.json` first and keep the copy outside the repository), restart the worker, verify (section 5), and run this check again.
   Tell the owner that the worker was restarted, because every session that uses claude-mem shares it.
3. **The file or the field is missing, or it is not valid JSON:** stop and tell the owner. Never create or repair `settings.json` yourself.
4. **The entry has the right path but another `project`:** do not add a second entry for the same path; tell the owner.

## 1. Where the export goes: one stable set of notes

**One set of notes, not one folder per run** (decision 2026-12-16, evaluation in section 7). `OUTPUT_DIR` defaults to
`docs/instructions/learn-codebase/notes/`, with stable file names and no date in any folder or file name:

- `report.md`: the entry point. The commit that was read, the date, the state of each area, the open leads.
- `notes-<area>-<n>.md`: the per-area reading notes (one area per agent; `<n>` only when an area needs more than one file).
- `CHANGES.md`: an append-only log with one short entry per run: date, mode, commit range, areas re-read, skills updated, mirror commit.
  It is the only place where dates accumulate.
- Every note starts with a header: the commit read, the date, and "unverified". Nothing was built, run or tested by reading; a defect claim
  is a lead until it is checked in the current code.
- **Migration (done at the first run under this guide):** `git mv docs/instructions/learn-codebase/learn-codebase-2026-11-29 docs/instructions/learn-codebase/notes`
  (it holds the notes of commit `03707ba2`), rename its files to the scheme above in the same commit (`appendix-report.md` becomes the base of
  `report.md`; list every old and new name in `CHANGES.md`), and update the links to the old folder (`docs/issue-progress.md` and
  `docs/instructions/memory.md`). Git history keeps the old snapshot. Its Chinese `FAQ`-style record, if any, stays historical; where it differs from this guide, this guide wins.

The `learn-codebase` skill has no output option: it only tells the agent to read every source file. So **every request carries two
parameters, and every agent in the run gets both in its own prompt, verbatim** (an agent never chooses another folder):

| Parameter | Meaning | Default |
| --- | --- | --- |
| `OUTPUT_DIR` | Folder, relative to the repository root, where the notes, `report.md` and `CHANGES.md` are written | `docs/instructions/learn-codebase/notes/` |
| `SKILLS_DIR` | Folder of the skills that are updated while reading | `docs/instructions/skills/` |

A mode selects the routine of section 7: `weekly`, or `release <tag>`. A prompt to copy:

```text
/claude-mem:learn-codebase
Read AGENTS.md and docs/instructions/learn-codebase/README.md first, then run learn-codebase for this repository.
Mode: weekly            (or: release <tag>)
OUTPUT_DIR: docs/instructions/learn-codebase/notes/
SKILLS_DIR: docs/instructions/skills/
Write English Markdown into OUTPUT_DIR in place (stable file names, no dates in names); re-read only the areas changed since the commit
in OUTPUT_DIR/report.md; append one entry to OUTPUT_DIR/CHANGES.md. Record the commit read. Use repository-relative paths only.
While reading, update the matching skill in SKILLS_DIR as soon as a change is verified (README section 8), not at the end.
Keep every .md file at 64 KB or less. Include no private data. Do not write into ~/.claude-mem/deliverables.
Do not commit the notes until I approve.
```

Before the first write, check `OUTPUT_DIR`: it must be inside the repository, not git-ignored and not `<home>/.claude-mem/deliverables`.
If it is not `docs/instructions/learn-codebase/notes/`, say so in `report.md` and `CHANGES.md`, and tell the owner to add a watch root for it
(section 4) if the notes should reach claude-mem. Create it when it is missing.

- claude-mem does **not** scan `<home>/.claude-mem/deliverables/`. A file placed there is not ingested as memory.
- Do not register files of this folder as a `work_product` of a claude-mem work list: claude-mem may copy them into the
  deliverables folder, and the two copies then drift apart.
- Start `report.md` with the commit, the branch, the date, what was and was not read, and what was verified by building or running.
- Do not rewrite a file that did not change: every changed version is a new claude-mem record (section 3).

If an export already is in `<home>/.claude-mem/deliverables/CollectionViewClassifyMenu/`:

1. List the folder and read what you are about to move.
2. Copy it into `docs/instructions/learn-codebase/`.
3. Compare the file hashes of both copies.
4. Delete the original only when every hash matches.

Move only this project's folder. Leave other projects' folders alone, and leave the automatic copies that claude-mem
keeps under `deliverables/GitHub/`: they may be referenced by database records. Update any note that holds the old path.

## Continued in other files

Read the file that covers your task; the sections were moved there word for word.

- [docs/instructions/memory-export.md](../memory-export.md): 2. Remove private data; 3. Respect the watcher's limits; 4. Set `CLAUDE_MEM_MEMORY_WATCH_ROOTS`; 5. Check the ingestion; 6. Commit
- [docs/instructions/memory-upkeep.md](../memory-upkeep.md): 7. Why one set of notes, and how often to run (evaluation, 2026-12-16); 8. Update the skills while reading; 9. Sync the skills to the mirror and refresh its README; 10. Use the skills with `claude plugin` (for integrators); Checklist (every run)
