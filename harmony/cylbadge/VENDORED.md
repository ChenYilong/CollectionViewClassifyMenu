# cylbadge (vendored)

CYLTabBarController's animated badge for HarmonyOS NEXT (`CYLBadge`), copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`543073dea530c583786193a054b4fef2c52d991b`](https://github.com/ChenYilong/CYLTabBarController/tree/543073dea530c583786193a054b4fef2c52d991b/CrossPlatform/harmonyos-cyltabbar/cylbadge) (2026-11-29, first vendored; repinned 2026-11-30; was `e700ee14`, `09e923ae`, `e4647950`; repinned 2026-12-02 twice) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylbadge` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylanimateditem` depends on it with `file:../cylbadge`; it depends on `file:../cylutils`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylbadge`) and keep this file.
