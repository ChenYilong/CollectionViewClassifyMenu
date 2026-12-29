# learn-codebase export: run frequency, skills, plugin, checklist

Moved word for word from [docs/instructions/learn-codebase/README.md](learn-codebase/README.md) on 2026-12-27, to keep that file at 200 lines or fewer.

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
- **How they get there:** `scripts/sync-spm-mirror.sh <branch>` copies `Package.swift`, `CollectionViewClassifyMenu/`, `LICENSE`, `docs/instructions/skills/` (published there as `.agents/skills/`; the integrator continuation also at `docs/instructions/skills/`, where its `SKILL.md` links it),
  `docs/instructions/skills/` and `.claude-plugin/` (the last three only when the commit has them) into the mirror, and the release workflow runs it for every release tag.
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
