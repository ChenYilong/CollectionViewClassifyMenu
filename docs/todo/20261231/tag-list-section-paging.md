# Tag list: opt-in section paging (item 265)

Status: **Done, draft pull request** (branch `ChenYilong/design-cvcm-paged-loading`)

## Context

Base `3ce3ba2`. Profile: animated cell setup dominates the animation tab; 100+ sections cost measurement and layout.
`CYLTagListView` measured every section on each reload, also before it had a width.

## Owner prompts (verbatim)

> I want to replace uitableview with cvcm, cvcm gonna do everything uitableview can do, think about this: is there a better way to load large data of cvcm? for example, ask cvcm to give a new feature like what uitableview can do, pull to load more, separate page, in example, we set as 5 sections one time by default, in this way, we can make every tab load fast, no delay.

> Try the no-width fix first, measure, then decide

> Open draft PR after master merge

Decisions relayed by the coordinator: page size 0 in the library and 5 in the examples; profile first; automatic trigger near
the end; tag list only; fix first, then opt-in paging.

## Acceptance criteria (pass 60)

| Criterion | Points |
|:---|---:|
| No measuring before the list has a width | 20 |
| Opt-in section paging with the load-more callback | 30 |
| Paging tests; example, menu and swift suites pass; 0 library warnings | 30 |
| Same-session measurement, paging on and off | 20 |

## Result

- `sectionPageSize` (0 in the library, 5 in the animation demo), `loadMoreSections()`, and the optional
  `menu(_:loadMoreSectionsAfter:completion:)` callback. Commit `5bedcee`.
- Merged `origin/master` up to `6e08550` (commits `3730e99`, `0e2683c`). One conflict, in `CYLTagListView.swift`: kept the
  blank tag handling from master and the ranged measurement for paging. A later page now records its blank tags (new test).
- Animation tab: 421 to 400 CPU ms; 100 animated sections: 670 to 468 (simulator, loaded host, measured before the
  load-more callback and before the merges).
- Score: 95 / 100 against the table above: 20 + 30 + 30 + 15.

`TODO` (-5, measurement): simulator only, on a loaded host; not repeated after the callback and the merges; the append of each
later page is not timed.

Not in the table, still open: demo screenshot; VoiceOver with paging not tried; no paging on HarmonyOS (7 `TODO` parity rows)
or other platforms.

## Fix: paging stalled after `appendSections` inside the load-more callback (2027-01-02)

Owner order (room, 2 Jan): "finish the open PRs, merge only when green"; fix the stall in this branch, no merge.
A host that called `appendSections` and then `completion` was not asked again: the completion found no new sections.
Acceptance: `testAppendSectionsThenCompletionAsksAgain` passes; paging off is unchanged.

Still open (`TODO`): a host that calls `completion` first and `appendSections` afterwards still waits for a drag.
