---
name: cyl-resources
description: Keep the core images identical on every platform - copy the iOS core's icons byte for byte into the core resource folder of Android, HarmonyOS and the Mini Program, check them with scripts/sync-core-images.py, and keep template tinting working. Use when adding, changing or comparing an image or icon, or when an icon looks different on one platform.
---

# Resource files

Full rules: `docs/instructions/resources.md` (tag `resources`).

## When an image is added, changed or looks different

1. Find what iOS really shows. Search the iOS core for `CYLMenuResources.image(named:)` and `systemName:`. A system
   symbol is not a file of ours and is never copied.
2. Compare before editing: `python3 scripts/sync-core-images.py --check`. It lists each missing or different copy.
3. New core image: put the files in `CollectionViewClassifyMenu/Resources/CYLClassifyMenuImages.bundle` (an iOS change,
   made by a macOS session) and add the name to `CORE_IMAGES` in the script.
4. Sync: `python3 scripts/sync-core-images.py`. Do not copy or export by hand.
5. Check the loader and the tint on each platform:
   - Android: `CYLMenuResources.imageNamed` reads the bundle; template images need `setTint` or a tinted `ImageView`.
   - HarmonyOS: register the name in `core/CYLMenuResources.ets`; `fillColor` tints SVG only, a PNG needs
     `colorFilter` (`cylIconColorFilter`), which takes a hex color only: test the real default colors, which are theme
     resources, not just a hex value. Tint only the core's template images, never an app's own picture.
   - Mini Program: components cannot use a local file in WXSS; the script writes the data URIs to
     `miniprogram_dist/cyl-images/core-images.js`. Tint with a CSS mask over the style color.
   - Flutter and React Native: nothing to copy.
6. Run `python3 scripts/sync-core-images.py --check` again and read its exit code directly.
7. Build and test the changed platforms, and screenshot each icon whose look changed (`cyl-screenshots`).

## Launch artwork

The launch art of the non-iOS examples is synced and checked by the same script (`LAUNCH_ART`, `LAUNCH_ART_HARMONY`, `LAUNCH_COPIES`):
source `Example-Shared/LaunchArt/launch-art-square.png` (HarmonyOS: `launch-art-square-476.png`); rule in `docs/launch-screen.md`.

Checked against commit `2e537dae`: `python3 scripts/sync-core-images.py --check` printed `53 / 53 copies match the iOS core` (exit 0).
The script has ten `CORE_IMAGES`; the iOS sources are `CollectionViewClassifyMenu/Resources/CYLClassifyMenuImages.bundle` and the asset
catalog `Class/Other/Symtem/Images.xcassets`; the copies are `android/merged/library/src/main/resources/CYLClassifyMenuImages.bundle`,
`harmony/classifymenu/src/main/resources/base/media` and the mini program's `miniprogram_dist/cyl-images`.

## Do not

- Do not keep a core image only in an example app.
- Do not replace an iOS image file with a drawn look-alike.
- Do not copy app icons, launch images or demo-only images into a core library.
