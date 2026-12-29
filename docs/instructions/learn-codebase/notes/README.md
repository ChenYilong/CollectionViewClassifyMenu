# CollectionViewClassifyMenu: learn-codebase notes

One stable set of notes, updated in place (rules: [../README.md](../README.md)). Entry point: [report.md](report.md). Run log: [CHANGES.md](CHANGES.md).
Commit read by the newest run: `2e537dae` (2026-12-16). A note that still names `03707ba2` was not re-read in that run. Nothing was built or run: every note is unverified, defect entries are leads, and the source wins where they differ.

本目录是 CollectionViewClassifyMenu 的代码库阅读笔记（英文），原地更新、不按日期分文件夹。入口见 `report.md`，运行记录见 `CHANGES.md`。内容未经构建或运行验证，缺陷条目是待复核的候选项，使用前请对照当前源码。

## Location / 位置
This folder is `docs/learn-codebase/notes/` (moved from the claude-mem deliverables folder on
2026-11-29). claude-mem can ingest it as project `CollectionViewClassifyMenu` through its
`CLAUDE_MEM_MEMORY_WATCH_ROOTS` setting (a per-machine setting, not part of the repository). It reads only `.md` files of
at most 64 KB, so larger API reference files are split into `-partN.md` files, and `file-inventory.tsv` is not ingested.
claude-mem 通过本机设置 `CLAUDE_MEM_MEMORY_WATCH_ROOTS` 收录本目录；只读取不超过 64 KB 的 `.md` 文件，因此较大的文件已拆分，`file-inventory.tsv` 不会被收录。

## Start here
| File | Content |
|---|---|
| report.md | entry point: commit read, state of each area, cross-area leads |
| CHANGES.md | append-only run log: areas, skill edits with evidence, hand-offs, mirror commits |
| notes-overview-1.md | layout, working rules, dependency pins, CI and scripts (03707ba2) |
| notes-ios-core-1.md | iOS architecture and invariants |
| notes-android-1.md | Android library, ports, example |
| notes-harmonyos-1.md | HarmonyOS library, example, build |
| notes-miniprogram-1.md, notes-miniprogram-example-1.md, notes-miniprogram-tests-1.md | mini program package, example, tests and CI |
| notes-h5-1.md | the H5 / web tag list |
| notes-harmonyos-2.md | HarmonyOS example, tests, scripts, leads |
| notes-process-1.md | build, release, CI, scripts, docs and skills |
| notes-flutter-react-native-1.md | wrappers and their examples |
| notes-examples-tests-1.md | examples, test style, test gaps |
| notes-patterns-1.md | rules that hold across platforms |
| notes-findings-1.md | candidate bugs with evidence and confidence (1-13, then V1-V8) |
| notes-coverage-1.md | what was and was not read |
| notes-vendored-1.md | the copied CYLTabBarController and CYLDeallocBlockExecutor modules |
| api-reference/ | script-generated declarations and source comments, per platform and layer |
| file-inventory.tsv | 853 source files: path, lines, area, kind, types, header comment |
| notes-reading-1.md, notes-ios-memory-1.md | raw reading notes (shorthand, some lines superseded by notes-findings-1.md) and the 11-27 iOS core notes (03707ba2) |

file-inventory.tsv has a read_mode column (derived by path rules and updated after pass 2, not logged per file; see notes-coverage-1.md).
api-reference/vendored-*.md cover the copied modules.

## How reliable
- Notes rewritten on 2026-12-16 (`2e537dae`): the large source files were read by diff and declaration scan, not line by line; each note says what it did not read. Coordinator re-checks are listed in report.md.
- Notes still naming `03707ba2`: written from the 2026-11-29 reading; not every sentence was re-checked against the source.
- api-reference and the inventory: made by pattern matching. Comments are verbatim; some declarations may be missing or
  cut at the first line; the "kind" column is guessed from paths.
