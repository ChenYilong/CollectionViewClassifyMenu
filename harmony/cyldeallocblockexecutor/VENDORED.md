# [CN]外部副本：CYLDeallocBlockExecutor（HarmonyOS, ArkTS）
# [EN]Vendored copy: CYLDeallocBlockExecutor (HarmonyOS, ArkTS)

| 中文 | English |
|:---|:---|
| 本目录是库 CYLDeallocBlockExecutor 的副本，不要直接修改；用 `scripts/sync-harmony-vendored.sh` 更新（取自 CYLTabBarController 固定版本中的副本），`--check` 检查是否与固定提交一致。 | This folder is a copy of the library CYLDeallocBlockExecutor. Do not edit it here; update it with `scripts/sync-harmony-vendored.sh` (taken from the copy in the pinned CYLTabBarController release); `--check` fails when it differs from the pinned commit. |
| 原因：ohpm 与 npm 不能安装 git 依赖，库尚未发布。 | Why: ohpm and npm cannot install a git dependency and the library is not published yet. |
| TODO：库发布后改用 ohpm / npm 包（需要所有者同意）。 | TODO: replace this copy with the ohpm / npm package after the library is published (the owner's OK is needed). |

- Library: https://github.com/ChenYilong/CYLDeallocBlockExecutor (folder `HarmonyOS/cyldeallocblockexecutor`)
- Taken from: CYLTabBarController tag `1.101.2`, commit `b10d47028f4a5e19f3ba60a362534cfe3fa86a4b`,
  `CrossPlatform/harmonyos-cyltabbar/cyldeallocblockexecutor` (`harmony/cyltabbar.pin`; since 2026-12-08), so the whole HarmonyOS
  chain has one pin and `cylutils` gets the executor it was built with. That copy is CYLDeallocBlockExecutor `7c636dde` (tag `1.4.0`)
  under the package name `cyl-dealloc-block-executor` (renamed in CYLDeallocBlockExecutor 1.5.2); CYLDeallocBlockExecutor 1.5.2
  (`bcb07a61`) also has newer code (screen-focus events), which comes here when CYLTabBarController vendors it.
- Before 2026-12-08: copied from CYLDeallocBlockExecutor itself, commit `7c636dde` (was `1131f555`, before that `4276a6da`).
