# cylutils (vendored)

CYLTabBarController's bottom utility module for HarmonyOS NEXT, copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`543073dea530c583786193a054b4fef2c52d991b`](https://github.com/ChenYilong/CYLTabBarController/tree/543073dea530c583786193a054b4fef2c52d991b/CrossPlatform/harmonyos-cyltabbar/cylutils) (2026-11-29, first vendored; repinned 2026-11-30; was `e700ee14`, `09e923ae`, `e4647950`; repinned 2026-12-02 twice) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylutils` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylbadge`, `cylanimateditem` and the Lottie and Rive engine modules depend on it with `file:../cylutils`; it depends on `file:../cyldeallocblockexecutor`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylutils`) and keep this file.
