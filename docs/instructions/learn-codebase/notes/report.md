# CollectionViewClassifyMenu: learn-codebase report

- Commit read: `2e537dae` (master, merge of PR #83). Date: 2026-12-16. Mode: full pass, the first run under the stable-notes layout.
- **Unverified.** Nothing was built, run or tested. Every defect or "stale" claim below is a lead until it is checked in the current code. Where a lead was checked by a read-only command this run, it says so.
- The previous snapshot described commit `03707ba2`; git history keeps it. Run log: [CHANGES.md](CHANGES.md). Rules: [../README.md](../README.md).

## Areas

| Area | Notes | api-reference | How deeply it was read |
|:---|:---|:---|:---|
| iOS core (`CollectionViewClassifyMenu/`, `Package.swift`, podspec) | [notes-ios-core-1.md](notes-ios-core-1.md) | `ios-core-library-part1..4.md` | Strings, privacy manifest and small files in full; the large Swift files (tag button, tag list view, menu style, configuration) by diff against `03707ba2` and declaration scan |
| iOS examples and tests | [notes-examples-tests-1.md](notes-examples-tests-1.md) | `ios-examples-tests-examples.md`, `-tests.md` | Example-SPM, Example-Shared and the app delegates in full; many demo screens and most test bodies by outline |
| Android | [notes-android-1.md](notes-android-1.md) | `android-*.md` (declaration lists are pattern-based and may cut members) | Build files, scripts, manifests in full; large library files by declarations and diff |
| HarmonyOS and vendored modules | [notes-harmonyos-1.md](notes-harmonyos-1.md), [-2](notes-harmonyos-2.md), [notes-vendored-1.md](notes-vendored-1.md) | `harmonyos-*.md`, `vendored-*.md` | Library big files by outline; vendored modules skimmed (exports, pins, heads) |
| Mini Program, H5 | [notes-miniprogram-1.md](notes-miniprogram-1.md), [-example-1](notes-miniprogram-example-1.md), [-tests-1](notes-miniprogram-tests-1.md), [notes-h5-1.md](notes-h5-1.md) | `miniprogram-*.md` | Library files by signatures; 12 of 55 test files opened; generated data listed only |
| Flutter, React Native | [notes-flutter-react-native-1.md](notes-flutter-react-native-1.md) | `flutter-react-native-*.md` (hand-written) | Source in full; binaries, lock files and the vendored Yarn bundle not read |
| Build, release, CI, docs, skills | [notes-process-1.md](notes-process-1.md) | `repo-build-ci-*.md` | Workflows, scripts and every `SKILL.md`; `docs/issue-progress.md` and the long feature docs not read |
| Earlier notes, kept | [notes-overview-1.md](notes-overview-1.md), [notes-patterns-1.md](notes-patterns-1.md), [notes-findings-1.md](notes-findings-1.md), [notes-coverage-1.md](notes-coverage-1.md), [notes-reading-1.md](notes-reading-1.md), [notes-ios-memory-1.md](notes-ios-memory-1.md) | | Describe `03707ba2`; not re-read this run. Re-read before trusting; `file-inventory.tsv` is stale for Flutter and React Native |

## Leads that cross areas (all unverified unless marked)

1. **The CYLTabBarController pins disagree.** `Package.swift` and the SwiftPM example packages ask the tab bar mirror `from: "1.100.2"`, `Package.resolved` holds 1.101.1, `Example` and the React Native example ask 1.101.2, the Flutter example pins 1.101.1, both Android examples set `cylAndroidVersion=1.101.1`, the mini program copies are `ca4caa27` (1.101.1), the HarmonyOS pin is 1.101.2+pr847. `AGENTS.md` says every pin moves in one commit. `scripts/cyl-tabbar-latest-commit.sh --check` exits 1 today (it is a warning in CI). Checked this run: the `Package.swift` lines and `Package.resolved` were read.
2. **License and attribution.** `scripts/check-licenses.sh` expects the deleted `android/AndroidTagView` files and exits 1 (checked: exit 1; no workflow runs it). The Android `NOTICE` still credits android-tagview code that is gone. `CYLImageTagGroupView.swift` says its geometry follows TagViewGroup (Apache 2.0) while `THIRD-PARTY-NOTICES.md` names only UICollectionViewLeftAlignedLayout.
3. **Instruction files.** `AGENTS.md` has 203 lines (limit 200; checked); its tag table lacks some rows. `AGENTS.md` and `docs/instructions/harmonyos.md` still say the x86_64 debug guard stays until the owner approves its removal, while a code comment in the vendored `CYLAnimatedItemView.ets` says it was removed on 2026-11-23: an open owner question (the skill now says so).
4. **Integrator skill is outside the plugin** and partly stale: `docs/skills/integrate-collectionviewclassifymenu/SKILL.md` links a deleted `Example/Podfile`, says tab bar 1.101.1 "today", uses `from: "1.0.5"`, and misses the new API listed in [CHANGES.md](CHANGES.md) (hand-off lines). Not edited by this run.
5. **Likely defects, one each:** `flutter/.../RunnerTests.swift` calls a `handle` method the plugin class lacks (cannot compile by reading); `react-native/.../scripts/e2e-android.sh` taps Chinese titles with no locale set; the Flutter and React Native HarmonyOS plugins never send long-press, delete or expand events; `harmony/scripts/screenshots.sh` always installs the default HAP and fails with 9568347 on x86_64; the mini program README says several config keys are ignored that `model.js` reads.
6. **CI gaps.** No workflow builds or tests HarmonyOS; `sync-harmony-vendored.sh --check`, `check-licenses.sh`, `swift-api-check.sh`, `check-screenshots.py` and `sync-core-images.py --check` run in no workflow; nothing watches H5.
7. **Docs drift.** `docs/release.md` Versions table ends at 1.0.2; `docs/Publishing-Platforms.md` says 1.0.2/1.0.1; `docs/instructions/dependencies.md` still describes Podfile commit pins; `docs/harmony-verification.md` ends at 2026-11-16; the example app still shows "pod 'CYLAnimatedItem/...'" strings under SwiftPM.

Full lists with file and line are in each area's notes (`Open leads`).

## Skills

Sixteen skills were edited this run, each only for facts the owning agent read in the code or checked with a read-only command; see [CHANGES.md](CHANGES.md) for each edit, its evidence and the hand-offs that were not applied. The coordinator re-checked: the core has no `.h` or `.m` files, the three core `.strings` files have 31 keys each, the dependency lines of `Package.swift` and the `Package.resolved` revision, `check-licenses.sh` exits 1, `AGENTS.md` has 203 lines. One agent edit was reworded because it rested on a code comment, not a recorded owner decision (HarmonyOS guard).
