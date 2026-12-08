# cyltabbar (vendored)

CYLTabBarController for HarmonyOS NEXT, copied unmodified: the example's root tab bar
([examples.md](../../docs/instructions/examples.md), "Liquid Glass first"). Only the example depends on it;
`@cyl/classifymenu` does not.

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`b10d47028f4a5e19f3ba60a362534cfe3fa86a4b`](https://github.com/ChenYilong/CYLTabBarController/tree/b10d47028f4a5e19f3ba60a362534cfe3fa86a4b/CrossPlatform/harmonyos-cyltabbar/cyltabbar) (tag 1.101.2, copied 2026-12-08 by `scripts/sync-harmony-vendored.sh`; was `ca4caa27` (1.101.1), before that `538de076` (1.100.6)) |
| Source path | `CrossPlatform/harmonyos-cyltabbar/cyltabbar` |
| License | MIT, CYLTabBarController's own: [`LICENSE`](LICENSE), kept as it ships upstream |
| Changes | None. Added: this file, and the `oh-package-lock.json5` that `ohpm install` writes. |

## How it is used

- `harmony/build-profile.json5` registers it as the module `cyltabbar`; `harmony/entry/oh-package.json5` depends on
  it with `"cyltabbar": "file:../cyltabbar"`. Its own dependencies are the other vendored modules next to it.

## Updating

Move it with the other vendored modules, to the same commit: copy the folder from that commit (`git archive <sha>
CrossPlatform/harmonyos-cyltabbar/cyltabbar`), keep this file, and update the commit above. Do not edit the copied
files: change them in CYLTabBarController and copy again.
