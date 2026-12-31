# Tag list: opt-in section paging (item 265)

Status: **TODO** (branch `ChenYilong/design-cvcm-paged-loading`)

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
