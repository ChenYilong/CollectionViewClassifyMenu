# PR 110: static platform code, one test batch at the end (2026-12-31, Windows session)

- TODO (branch `perf/ai-discovered-fix`): finish the non-iOS platforms of PR 110 (database copy off the main thread),
  write the code first and test it once at the end.
- Prompt (verbatim): "静态编写代码，等符合测试条件时一次性测试。一次性交付合适session进行测试任务。无须等待ci结果，无须等待其他session处理。代码编写优先，测试 CI放最后统一
dry-run the release script for
处理。请advisor制定测试条件满足的标准，并请sonnet执行代码编写与测试任务。继续:能做的是把这些平台的代码也静态写出来,但全是标记未验证 静态编写代码完成我手动验证"
- Decided by the advisor, basis: the owner's PR 110 comment ("not only on 鸿蒙os but also other platforms") and the
  same prompt's earlier handling in `docs/issue-progress.md` ("Static code for platforms this machine cannot run",
  2026-12-04): "these platforms" are PR 110's non-iOS platforms. iOS stays with the macOS session.
- Decided by the advisor, basis: the line "dry-run the release script for" names no target and no release is part of
  this task, so nothing is run.
- Acceptance: 100 = every row of the gate table run or listed for manual checking; pass 60.

## Test-ready gates (set by the advisor)

| Batch | Ready when | Runs | Result |
|:---|:---|:---|:---|
| Android | test written | `gradle :example:testDebugUnitTest` | 3 passed, 1 skipped on Windows (replacing a differing file) |
| HarmonyOS | emulator online | `harmony/scripts/build.sh`, `harmony/scripts/ui-test.sh` | build passed; UI tests 7 passed, 13 errors: `styleActionsApplyAndReset` timed out at 120 s and 12 later tests failed on the busy driver. The database tests ran before it and passed, after an uninstall |
| React Native HarmonyOS host | its OpenHarmony packages installed | `assembleHap` of `harmony-example` | not run: packages not installed |

Flutter, the React Native JS side, the mini program and H5 need no code.

## Manual checks for the owner (UNVERIFIED)

1. Android: clear the app data, open 查询筛选, then the Classify and Filter tabs: places are listed, also after a relaunch.
2. HarmonyOS: clear the app data, open 查询筛选 and the database review scenario quickly one after the other: both
   load, and saved selections survive a relaunch (concurrent first load).
3. React Native HarmonyOS host: clear the app data: the Classify page lists places (`Index.ets`'s `await` has never been
   compiled).
4. Android, on a system other than Windows: `gradle :example:testDebugUnitTest` runs all 4 cases.
