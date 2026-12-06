# cyltabbar (vendored)

CYLTabBarController for HarmonyOS NEXT, copied unmodified: the example's root tab bar
([examples.md](../../docs/instructions/examples.md), "Liquid Glass first"). Only the example depends on it;
`@cyl/classifymenu` does not.

| Field | Value |
|:---|:---|
| Source repository | <https://github.com/ChenYilong/CYLTabBarController> |
| Commit | [`538de0766e05e833ce191d275f4091f963858d63`](https://github.com/ChenYilong/CYLTabBarController/tree/538de0766e05e833ce191d275f4091f963858d63/CrossPlatform/harmonyos-cyltabbar/cyltabbar) (tag 1.100.6, copied 2026-12-06; was `543073de`) |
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
