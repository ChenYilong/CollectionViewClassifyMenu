# cylbadge (vendored)

CYLTabBarController's animated badge for HarmonyOS NEXT (`CYLBadge`), copied unmodified while it is not
published to ohpm (as `../cylanimateditem`, see its `VENDORED.md`).

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`b10d47028f4a5e19f3ba60a362534cfe3fa86a4b`](https://github.com/ChenYilong/CYLTabBarController/tree/b10d47028f4a5e19f3ba60a362534cfe3fa86a4b/CrossPlatform/harmonyos-cyltabbar/cylbadge) (tag 1.101.2, copied 2026-12-08 by `scripts/sync-harmony-vendored.sh`; was `ca4caa27` (1.101.1), before that `538de076` (1.100.6)) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cylbadge` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE) |
| Changes | None. Only this file was added. |

Registered in `harmony/build-profile.json5`. `cylanimateditem` depends on it with `file:../cylbadge`; it depends on `file:../cylutils`.
Update it with the other vendored modules: copy the folder from the new commit
(`git archive <sha> CrossPlatform/harmonyos-cyltabbar/cylbadge`) and keep this file.
