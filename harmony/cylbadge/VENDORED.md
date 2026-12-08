# cylbadge (vendored)

CYLTabBarController's animated badge for HarmonyOS NEXT (`CYLBadge`), copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`ca4caa27e03347702916fb1f684b21394d123c52`](https://github.com/ChenYilong/CYLTabBarController/tree/ca4caa27e03347702916fb1f684b21394d123c52/CrossPlatform/harmonyos-cyltabbar/cylbadge) (tag 1.101.1, copied 2026-12-08 by `scripts/sync-harmony-vendored.sh`; was `538de076` (1.100.6)) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylbadge` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylanimateditem` depends on it with `file:../cylbadge`; it depends on `file:../cylutils`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylbadge`) and keep this file.
