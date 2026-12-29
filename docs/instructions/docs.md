# Documentation

Tag: `docs`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[docs] Documentation`; read this file when a task touches the tag. Moved from AGENTS.md word for word on 2026-11-22, when
AGENTS.md was limited to 200 lines; section names are unchanged, so a reference such as AGENTS.md "Documentation assets" now
means the section of that name here.


## Documentation assets

- **Images and other attachments (screenshots, recordings, diagrams) never go into this repository** (owner's rule,
  2026-12-02: a Swift Package Manager clone downloads the whole repository, history included, so images made it
  large). They live in the image repository <https://github.com/ChenYilong/ChenYilong>, in a folder named after this
  repository, then `docs/assets/`:
  `https://github.com/ChenYilong/ChenYilong/tree/master/CollectionViewClassifyMenu/docs/assets`.
  The rule is the same for every repository: CYLTabBarController's go to `ChenYilong/ChenYilong/CYLTabBarController/docs/assets`.
- To find and load one, use the local clone first (`../ChenYilong/CollectionViewClassifyMenu/docs/assets/`), then a
  `git pull` of it, then the network: [assets.md](assets.md).
- To add one: clone the image repository (`git clone --depth 1 https://github.com/ChenYilong/ChenYilong`), put the file
  under `CollectionViewClassifyMenu/docs/assets/` (subfolders allowed), commit and push it there, then link its raw URL
  from `README.md` or `docs/`:
  `![…](https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/<file>)`.
- `.gitignore` ignores images under `docs/` and the root `assets/`, and `scripts/check-screenshots.py` (run by
  `scripts/check-branch-pr.sh` before a commit) fails on one. Images an app or a library loads at run time (app icons,
  core images, animation files, the launch artwork in `Example-Shared/LaunchArt/`) stay in this repository.
- Name files in English, lowercase with hyphens, after what they show
  (`swift-tag-editor.png`, `scenario1-taobao-review-filter.gif`).
- README screenshots of the examples come from a CI run of the current commit
  (the run's `example-screenshots` artifact, see "CI/CD and Example screenshots"); put them into the image
  repository and replace them when the screens change.


## Documentation: bilingual Chinese–English (added 2026-11-20)

- `README.md` and the documents in `docs/` are bilingual, in the format of CYLTabBarController's standard, copied to
  `docs/Bilingual-Documentation.md` (the list of converted documents is there): headings `中文 / English`, body text as
  a two-column table `| 中文 | English |` (one row per paragraph or list item), multi-column tables given twice (Chinese,
  then English). Code blocks, inline code, link targets and screenshots are shared and never translated.
- When you add or change a converted document, write both languages. Check it with
  `python3 scripts/bilingual-docs.py check <file> --against origin/master`. To convert a document: `extract`, translate
  the passages, `assemble` (the script keeps code, table structure, images and links).
- Stays English: this file, every `instructions.md`, `docs/instructions/skills/` and third-party files. Generated documents
  (`docs/android-api.md`, `docs/android-ios-api.md`, `docs/harmony.md`) get their bilingual headings and intros from
  the generator scripts; the tables stay code names (`<!-- bilingual:keep -->`).
