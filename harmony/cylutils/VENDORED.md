# cylutils (vendored)

CYLTabBarController's bottom utility module for HarmonyOS NEXT, copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`b10d47028f4a5e19f3ba60a362534cfe3fa86a4b`](https://github.com/ChenYilong/CYLTabBarController/tree/b10d47028f4a5e19f3ba60a362534cfe3fa86a4b/CrossPlatform/harmonyos-cyltabbar/cylutils) (tag 1.101.2, copied 2026-12-08 by `scripts/sync-harmony-vendored.sh`; was `ca4caa27` (1.101.1), before that `538de076` (1.100.6)) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylutils` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylbadge`, `cylanimateditem` and the Lottie and Rive engine modules depend on it with `file:../cylutils`; it depends on `file:../cyldeallocblockexecutor`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylutils`) and keep this file.
