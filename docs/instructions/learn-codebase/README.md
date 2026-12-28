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

## 2. Remove private data

**This repository is public.** Check it again with `gh repo view --json visibility`. A pushed commit cannot be taken back
without rewriting history, which needs the owner's approval.

### What to remove or rewrite

| Data | Action |
|:---|:---|
| Email addresses | remove |
| Tokens, API keys, passwords, cookies, content of `settings.json` or `.env` | remove; if one was ever pushed, tell the owner so it can be revoked |
| Home paths (`C:\Users\...`, `/Users/...`, `/home/...`) | write `<home>` or `<repo>` |
| Cloud-drive and organization folder names (`OneDrive - ...`) | write `<org>` or drop the path |
| `AppData`, temporary and scratchpad paths of the machine | remove |
| Agent session names, claude-mem observation IDs, messages between sessions | remove |
| Chat transcripts, context summaries, system prompt text | remove from the export |
| Metadata of a copied memory note (session IDs, `[[...]]` memory links) | remove, keep the technical text |
| Raw reading notes and appendices | remove the data above, then commit them |
| Unverified bug or defect lists | commit them, and label what was not run |

**Every file of the export must be committed** (owner's decision, 2026-11-29): do not leave a file out because it holds
private data; remove the data instead. Only the local handover notes under `docs/todo/**/memory/` stay on the computer
(`.gitignore` lists them).

Text copied from tracked source files (for example an author name in a copyright header, the owner's public GitHub
handle in package names and URLs, or an example path with placeholders) is already public. Expect such hits, and check
that a hit really comes from the source before you leave it.

### Scan

The script reads every file, not only Markdown (the first export also had a `.tsv` inventory). It adds your user name,
home folder and `git config user.email` / `user.name` to the search. Pass more private words (employer, school, machine
name, other accounts) as arguments; do not write them into the repository.

```sh
py -3 -I - "private word" "another one" <<'EOF'
import os, pathlib, re, subprocess, sys
root = 'docs/instructions/learn-codebase'
home = pathlib.Path.home()
words = [home.name, *sys.argv[1:]]
for key in ('user.name', 'user.email'):
    words.append(subprocess.run(['git', 'config', key], capture_output=True, text=True).stdout.strip())
patterns = {
    'email': r'[\w.+-]+@(?!\dx\b)[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}\b',
    'home path': r'(?i)[a-z]:[\\/]+users[\\/]|/(?:Users|home)/\w',
    'cloud or temp path': r'OneDrive|AppData|/tmp/|scratchpad',
    'secret': r"""(?i)(api[_-]?key|token|secret|password)["']?\s*[:=]\s*["']?[A-Za-z0-9_\-]{12,}""",
    'session or memory': r'(?i)\.claude[/\\]|claude-mem #\d+|another session|memory note',
}
words = [w for w in words if len(w) > 2]
if words:
    patterns['private word'] = '(?i)' + '|'.join(map(re.escape, words))
hits = 0
for folder, _, names in os.walk(root):
    for name in names:
        path = os.path.join(folder, name)
        lines = open(path, encoding='utf-8', errors='replace').read().split('\n')
        for number, line in enumerate(lines, 1):
            for kind, pattern in patterns.items():
                if re.search(pattern, line):
                    hits += 1
                    print(f'{kind}: {path}:{number}')
print('hits:', hits)
EOF
```

The output shows places, not the matched text. Open each hit and fix it, or confirm that it is harmless (this README
names some of the patterns, so a few hits in it are expected). A clean scan does not prove that a file is safe: also read
the new files, above all the notes and findings.

## 3. Respect the watcher's limits

In claude-mem 17.0.2 the folder watcher:

- reads only files ending in `.md`, at most **64 KB** each; larger files are skipped without a visible error;
- skips symbolic links and names that start with a dot;
- goes at most 8 folder levels deep and reads at most **500 files per root**, so old dated exports count too;
- stores a file once its content is stable, and stores **every changed version as a new record**. Finish your edits
  first and then make them in one batch.

Split large files at their `## ` headings into `name-part1.md`, `name-part2.md`, ... Check that the parts together keep
all the text, then fix every link or mention of the old file name. List the files that are still too large:

```sh
py -3 -I -c "import pathlib; [print(p) for p in pathlib.Path('docs/instructions/learn-codebase').rglob('*.md') if p.stat().st_size > 65536]"
```

## 4. Set `CLAUDE_MEM_MEMORY_WATCH_ROOTS`

The setting is per computer and is not part of the repository, so set it again after a new clone or on a new computer. It
is in `<home>/.claude-mem/settings.json` (or in the folder set by `CLAUDE_MEM_DATA_DIR`).

- The value is a **string** that contains a JSON array, so its quotes and backslashes are escaped in `settings.json`.
- At most **8** entries, for all projects together. An invalid value turns the watcher off for all of them.
- Each entry needs `path` (absolute, or starting with `~/`) and `project`.
- Point it at `docs/instructions/learn-codebase`, not at all of `docs/`.
- Use the project name `CollectionViewClassifyMenu`.

Decoded, one entry looks like this:

```json
[{"path": "<repo>/docs/instructions/learn-codebase", "project": "CollectionViewClassifyMenu"}]
```

`settings.json` is shared by every session and project on the computer and may hold secrets: do not print the whole file,
do not copy it (or a backup of it) into the repository, and change only this key. The script below keeps the other
entries, replaces an older entry for this project's folder (for example after the clone moved), and stops if the file
changed while it ran.

```sh
py -3 -I - <<'EOF'
import json, os, pathlib, shutil
folder = pathlib.Path('docs/instructions/learn-codebase').resolve()
assert folder.is_dir(), 'run from the repository root'
data_dir = os.environ.get('CLAUDE_MEM_DATA_DIR') or pathlib.Path.home() / '.claude-mem'
path = pathlib.Path(data_dir) / 'settings.json'
raw = path.read_text(encoding='utf-8')
settings = json.loads(raw)
roots = json.loads(settings.get('CLAUDE_MEM_MEMORY_WATCH_ROOTS') or '[]')
roots = [r for r in roots if r['project'] != 'CollectionViewClassifyMenu']
roots.append({'path': str(folder), 'project': 'CollectionViewClassifyMenu'})
assert len(roots) <= 8, 'more than 8 watch roots: ask the owner which one to remove'
settings['CLAUDE_MEM_MEMORY_WATCH_ROOTS'] = json.dumps(roots, ensure_ascii=False, separators=(',', ':'))
assert path.read_text(encoding='utf-8') == raw, 'settings changed meanwhile: run again'
temporary = path.with_name(path.name + '.tmp-learn-codebase')
temporary.touch(mode=0o600)
shutil.copymode(path, temporary)  # the file holds secrets: keep its permissions
temporary.write_text(json.dumps(settings, ensure_ascii=False, indent=2) + '\n', encoding='utf-8', newline='\n')
os.replace(temporary, path)
print('watch roots:', [r['project'] for r in roots])
EOF
```

The worker reads the setting **when it starts**, so restart it. All sessions on the computer share the worker: tell the
other sessions first.

```sh
curl -X POST http://127.0.0.1:<port>/api/admin/restart
curl http://127.0.0.1:<port>/api/health
```

Wait until the health check answers with a small `uptime`. Other sessions may edit the same setting at about the same
time, so after the restart read the key again and confirm that this project's entry is still there.

## 5. Check the ingestion

Wait some seconds, then compare the Markdown files with the database (read only):

```sh
py -3 -I - <<'EOF'
import json, os, pathlib, sqlite3
folder = pathlib.Path('docs/instructions/learn-codebase').resolve()
data_dir = pathlib.Path(os.environ.get('CLAUDE_MEM_DATA_DIR') or pathlib.Path.home() / '.claude-mem')
database = sqlite3.connect((data_dir / 'claude-mem.db').as_uri() + '?mode=ro', uri=True)
wanted = {os.path.normcase(str(p)) for p in folder.rglob('*.md')}
found = {}
query = ("select project, metadata from observations where json_valid(metadata) "
         "and json_extract(metadata, '$.source') = 'memory-file'")
for project, metadata in database.execute(query):
    source = os.path.normcase(os.path.normpath(json.loads(metadata)['sourcePath']))
    if source in wanted:
        found.setdefault(source, set()).add(project)
print('markdown files:', len(wanted), 'ingested:', len(found))
print('projects:', sorted(set().union(*found.values())) if found else [])
for missing in sorted(wanted - set(found)):
    print('missing:', os.path.relpath(missing, folder))
EOF
```

Every file should be ingested under `CollectionViewClassifyMenu` only. If a file is missing, check its size and name
(step 3), the setting (step 4) and that the worker restarted. This uses claude-mem's internal database layout, which an
upgrade may change.

On another computer, cloning the repository and doing steps 4 and 5 is enough to ingest the committed exports; run steps
2 and 3 first if you changed any file. Other memories from the old computer do not come with the repository. They need
claude-mem's own cloud sync or a database backup. If the database was copied from the old computer, a clone at another
path is stored again, as new records.

## 6. Commit

1. Read [docs/instructions/git.md](../git.md) in full and follow it: `bash scripts/check-branch-pr.sh` (with
   more than two open pull requests, ask the owner first), the `.gitignore` sync, and no push to `master` / `main`.
2. Run the scan of step 2 again.
3. Stage every file of the export under `docs/instructions/learn-codebase/`, the skill edits (`SKILLS_DIR`), `scripts/spm-mirror-README.md` (section 9) and the task log by path, never `git add -A`.
4. Read `git diff --cached` (at least `--stat` and every notes or findings file) before committing.
5. Write a `git cz` message in English with the author line from [AGENTS.md](../../../AGENTS.md) and check it with
   `scripts/check-commit-message.sh`.

After the commit, `git status --short --untracked-files=all docs/instructions/learn-codebase` must list nothing.

## 7. Why one set of notes, and how often to run (evaluation, 2026-12-16)

The plan is one run a week and one more before every release, which is 50+ runs a year. Option A is a dated folder per run
(`learn-codebase-YYYY-MM-DD/`); option B is one stable set of files updated in place.

| Criterion | A: dated folder per run | B: one set, updated in place |
| --- | --- | --- |
| Repository size per year | A full set (tens of files, up to the 500-file watcher limit per root) copied 50+ times | One set; git stores only what changed |
| claude-mem search | Every run adds new records with the same file names; a search returns several runs of the same note, and old runs claim things the code no longer does | An unchanged file adds nothing; a changed file adds one revision, so the newest content is easy to find |
| Watcher limit | Old folders count toward the 500 files per root (section 3), so the root fills up | The count stays flat |
| Trust and staleness | The reader must pick the newest folder; an agent that opens an old one reads stale claims | One path, always the newest; the header names the commit |
| History | Kept in the folder names | Kept by git (`git log -p -- docs/instructions/learn-codebase/notes`) and by `CHANGES.md` |
| Review cost | The full set again every week | The diff shows only what changed |

**Recommendation: B, one set.** It costs one rule more (never rewrite a file that did not change); claude-mem keeps older revisions of a
changed file either way, and we saw no step that removes them, so keep the watch path and the file names stable across computers.

### Weekly and pre-release routine

1. **Weekly (incremental):** read the commit in `OUTPUT_DIR/report.md`, run `git diff --stat <that commit>..HEAD`, map the changed paths to areas,
   and re-read only those areas. Update their notes in place and bump the header commit. Skip the run when nothing changed.
2. **Before every release (full pass on the release commit):** do the weekly steps on the release commit, then re-read every area whose public
   headers, `Package.swift`, podspec, build scripts or example integration changed since the **previous release tag**
   (`git diff --stat <last tag>..HEAD`). Record the tag in `report.md` and `CHANGES.md`. Do it **before the tag is created**, so the skills ship
   with the release.
3. Either run ends with sections 8 to 10 and the checklist.

## 8. Update the skills while reading

The notes are for us; the skills in `SKILLS_DIR` (default `docs/instructions/skills/`) are what agents use. **Update the skills during the run, one
area at a time, not in a batch at the end.** Per area, in this order:

1. Read the area and write or update its note in `OUTPUT_DIR`.
2. For each fact that changes an integrator's view (a public symbol, a setting, a command, a requirement), **verify it** in the code or by
   running the check, then edit the matching skill right away.
3. Add a line to the run's `CHANGES.md` entry: the skill file, what changed, how it was verified.

**Unverified leads stay in the note and never go into a skill.** Keep each change small and local; never rewrite a whole skill. A skill states
the version or commit it was last checked against.

**One owning agent per skill** (several agents editing one file conflict): only the agent that reads the owning area edits that skill. A fact
that belongs to another area's skill goes to `CHANGES.md` as a hand-off line, and the owner of that skill applies it.

If `SKILLS_DIR` is write-protected (the sandbox or a hook can protect it), do not work around it: write the intended edits as a patch file in
`OUTPUT_DIR`, list it in `CHANGES.md`, and ask the owner to apply it from an unrestricted session.

| Changed area (from the run) | Skill to update | Kind |
| --- | --- | --- |
| Core accessibility behaviour: labels, traits, identifiers, the accessibility API | `cyl-accessibility` | integrator |
| Core strings, localization bundles, lookup macros | `cyl-localization` | maintainer |
| Swift-facing API of the core (`NS_SWIFT_NAME`, nullability, `cyl_` methods) | `cyl-swift` | maintainer |
| Podspec, `Package.swift`, deployment target, Xcode project, schemes | `cyl-xcode-compat` | maintainer |
| Dependency pins (CYLTabBarController and others) | `cyl-dependency` | maintainer |
| Build, test or CI commands, simulators, scripts | `cyl-verify`, `cyl-simulator-cleanup` | maintainer |
| Bundled images, animations, resources | `cyl-resources` | maintainer |
| Licenses and package contents | `cyl-license` | maintainer |
| Example screens and demo rules | `cyl-examples`, `cyl-screenshots` | maintainer |
| HarmonyOS port | `cyl-harmonyos` | maintainer |
| Upstream ports | `cyl-upstream` | maintainer |
| Instruction files, comments, commit and task rules | `cyl-instructions`, `cyl-comments`, `cyl-commit`, `cyl-task-start` | maintainer |
| Usage of the library by an app (dependency, data source, tab bar, search bar, placeholder) | `docs/instructions/skills/integrate-collectionviewclassifymenu/SKILL.md` (moved from `docs/skills` on 2026-12-17, listed in `.claude-plugin/plugin.json`) | integrator, in the plugin |

`ios-accessibility`, `accessibility-audit`, `uikit-accessibility-auditor`, `ios-localization`, `swift-concurrency`, `swift-api-design-guidelines-skill`
and `migration-patterns` are installed third-party skills: a run does not edit them. A run is not finished until every changed area has its skill
updated or `CHANGES.md` says why none changed.

## 9. Sync the skills to the mirror and refresh its README

Integrators read the skills from the **mirror repository**, not from this one. The mirror is named after the project plus `-Swift`:
`ChenYilong/CollectionViewClassifyMenu-Swift` (it exists; its default branch is `master`; this account can write to it).

- **Where the skills are:** edited in `docs/instructions/skills/` here, published from the mirror at
  `https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift/tree/<branch or tag>/.agents/skills`. Every link or instruction written for
  integrators points at the mirror, never at this repository.
- **How they get there:** `scripts/sync-spm-mirror.sh <branch>` copies `Package.swift`, `CollectionViewClassifyMenu/`, `LICENSE`, `docs/instructions/skills/` (published there as `.agents/skills/`) and
  `.claude-plugin/` (the last two only when the commit has them) into the mirror, and the release workflow runs it for every release tag.
  It **replaces everything in the mirror except `.git`**: files pushed to the mirror by hand are deleted by the next sync. **Never edit the mirror by hand.**
- **After a run:**
  1. Merge the pull request with the skill edits into `master` first (the script only syncs a branch that is on `origin`).
  2. From the repository root run `bash scripts/sync-spm-mirror.sh master` with the mirror token in the environment (`SPM_MIRROR_TOKEN` or
     `SWIFT_MIRROR_TOKEN`, as in `.github/workflows/release.yml`; never print it). It never forces a push. Outside a release, ask the owner first:
     it writes to a repository that is not this one.
  3. Verify: `gh api repos/ChenYilong/CollectionViewClassifyMenu-Swift/contents/.agents/skills --jq '.[].name'` lists the skills, and the latest mirror
     commit message names the source commit.
  4. Record the mirror commit in `CHANGES.md`.
- **The mirror's README is generated** at every sync from `scripts/spm-mirror-README.md` (`@SHA@` and `@BRANCH@` are filled in). Refresh its
  "Integrate with the agent skills" section as a step of **every run**, from the verified skills, with four rules:
  1. The skill table equals the `skills` of `.claude-plugin/plugin.json` (section 10), each row with one example request taken from the skill's current `SKILL.md`.
  2. The install commands, the tag pin, the update commands, the minimum iOS version and the Swift tools version match `Package.swift` and the podspec as read in this run.
  3. Nothing in it is an unverified lead.
  4. It goes in the same pull request as the skill edits; after the sync, open the mirror's front page and check that the section renders and the commands match section 10.

## 10. Use the skills with `claude plugin` (for integrators)

The mirror is also a Claude Code plugin marketplace: `.claude-plugin/marketplace.json` (name `collectionviewclassifymenu`) lists one plugin,
`collectionviewclassifymenu-skills`, whose `.claude-plugin/plugin.json` lists the **integrator** skills one directory at a time in `skills`:
`cyl-accessibility`, `ios-accessibility`, `accessibility-audit`, `uikit-accessibility-auditor`, `ios-localization`. The other skills in
`docs/instructions/skills/` are maintainer process for this repository (git, CI, sessions, scripts, docs, examples, HarmonyOS, resources, licenses, this
project's Xcode and localization rules, and the installed Swift skills): they still sync to the mirror but the plugin does not load them.
The split is a judgment recorded in `docs/issue-progress.md`; the owner can change it.

**A new integrator skill is not exposed until its path is added to `.claude-plugin/plugin.json`** (and to the table of section 9): do it in the
same pull request that adds the skill. After editing, run `claude plugin validate .`; it must list exactly the intended skills (it also prints
two advisory warnings that can be ignored: `CLAUDE.md` at the plugin root is not loaded, and no plugin icon).

```sh
claude plugin marketplace add ChenYilong/CollectionViewClassifyMenu-Swift#<tag>   # once; without #<tag> it reads the default branch
claude plugin install collectionviewclassifymenu-skills@collectionviewclassifymenu
claude plugin list
claude plugin marketplace update collectionviewclassifymenu
claude plugin update collectionviewclassifymenu-skills@collectionviewclassifymenu
claude plugin uninstall collectionviewclassifymenu-skills@collectionviewclassifymenu
```

In Claude Code the skills appear as `/collectionviewclassifymenu-skills:<skill>`; restart the session after installing. **Without the plugin**,
copy `.agents/skills/` from the same tag of the mirror into your project (all skills, including the maintainer ones).

**Not verified yet:** the first real sync, installing from the mirror, and the `#<tag>` pin form (documented by Claude Code, not run against this
mirror). Record the result in `CHANGES.md` after the first sync.

## Checklist (every run)

- [ ] Preflight (section 0) printed `OK`; on `MISSING` the watch root was added and the worker restarted first.
- [ ] `OUTPUT_DIR` and `SKILLS_DIR` given verbatim to every agent; notes updated in place in `docs/instructions/learn-codebase/notes/` (no date in any name); `CHANGES.md` entry added.
- [ ] Scan hits are fixed or explained; unverified findings are labelled.
- [ ] No `.md` file is over 64 KB; links to split files work.
- [ ] This project's watch root is set, the other entries are kept, the worker was restarted.
- [ ] The ingestion check shows no missing file.
- [ ] Every export file is committed; nothing under `docs/instructions/learn-codebase/` is left untracked.
- [ ] Skills updated while reading for every verified change (section 8), or `CHANGES.md` says why none changed; no unverified lead in a skill.
- [ ] `scripts/spm-mirror-README.md` refreshed from the verified skills (section 9); its table equals `plugin.json` skills; `claude plugin validate .` lists exactly them.
- [ ] Skill pull request merged, then the mirror synced (owner's say-so), the mirror front page opened and checked; mirror commit recorded in `CHANGES.md`.
