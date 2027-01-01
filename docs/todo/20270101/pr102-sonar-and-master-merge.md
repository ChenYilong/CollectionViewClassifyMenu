# PR 102: SonarCloud issues and the merge of master (2027-01-01)

Request (owner, for PR 102): fix the open SonarCloud issues and resolve the merge conflicts with master.

## Result

- Merge commit `e71ddee5` (master `db01ee04`, PR #105). Git merged it without a conflict; GitHub showed the pull request as
  dirty because the two branches have two merge bases (`55729b69`, `42e359e7`).
- SonarCloud listed 23 open issues on `93d8e455`. The merge brings master's fixes for 11 of them (`cyl-tag-list.js` two,
  `CYLTagListView.kt` one, `CYLTagHeldFrameTest.kt` eight). The other 12 are fixed in the commit that adds this file; the
  re-analysis still listed three of them (two optional chains, one complexity), fixed in the commit after it.
- Owner's decision (item 308): `model.js` `tagLayout` keeps its 8 arguments, so the one-argument change was reverted and
  its parameter-count issue (`javascript:S107`, `AaLKzKsA2qctiXXuwJm4`) stays open. The merge fixed 10 issues, not 11;
  the other 13 were fixed on this branch, 12 of them still fixed after the revert.

## Checks

- `xcodebuild build-for-testing`, generic iOS Simulator: menu, example and swift succeeded.
- `:library:compileDebugKotlin` and `:library:compileDebugUnitTestKotlin` succeeded.
- Mini Program: `node --check`, a local cognitive-complexity and parameter-count lint, and a scratch comparison of
  `tagLayout`, `tagButtonView` and `styleFromConfiguration` output before and after: identical.
- `scripts/check-localization.py` on a clean export: 0 problems.
- Not run: unit and UI tests, a simulator, the `.gitignore` sync.
