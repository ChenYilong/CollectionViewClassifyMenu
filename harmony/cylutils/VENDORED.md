# cylutils (vendored)

CYLTabBarController's bottom utility module for HarmonyOS NEXT, copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`e46479509771b006e291576fafeb70288a8ba521`](https://github.com/ChenYilong/CYLTabBarController/tree/e46479509771b006e291576fafeb70288a8ba521/CrossPlatform/harmonyos-cyltabbar/cylutils) (2026-11-29, first vendored; repinned 2026-11-30) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylutils` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylbadge`, `cylanimateditem` and the Lottie and Rive engine modules depend on it with `file:../cylutils`; it depends on `file:../cyldeallocblockexecutor`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylutils`) and keep this file.
