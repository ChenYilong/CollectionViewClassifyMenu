# cyltabbar (vendored)

CYLTabBarController for HarmonyOS NEXT, copied unmodified: the example's root tab bar
([examples.md](../../docs/instructions/examples.md), "Liquid Glass first"). Only the example depends on it;
`@cyl/classifymenu` does not.

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`543073dea530c583786193a054b4fef2c52d991b`](https://github.com/ChenYilong/CYLTabBarController/tree/543073dea530c583786193a054b4fef2c52d991b/CrossPlatform/harmonyos-cyltabbar/cyltabbar) (added 2026-12-01; was `e700ee14`, `09e923ae`, `e4647950`; repinned 2026-12-02 twice) |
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
