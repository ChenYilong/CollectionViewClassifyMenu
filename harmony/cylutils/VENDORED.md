# cylutils (vendored)

CYLTabBarController's bottom utility module for HarmonyOS NEXT, copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`538de0766e05e833ce191d275f4091f963858d63`](https://github.com/ChenYilong/CYLTabBarController/tree/538de0766e05e833ce191d275f4091f963858d63/CrossPlatform/harmonyos-cyltabbar/cylutils) (tag 1.100.6, copied 2026-12-06; was `543073de`) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylutils` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylbadge`, `cylanimateditem` and the Lottie and Rive engine modules depend on it with `file:../cylutils`; it depends on `file:../cyldeallocblockexecutor`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylutils`) and keep this file.
