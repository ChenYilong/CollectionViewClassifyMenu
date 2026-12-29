# Resource files

Tag: `resources`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[resources] Resource files`; read this file when a task adds, changes or looks up an image or another resource file.
Skill: `docs/instructions/skills/cyl-resources/SKILL.md`.


## Same images on every platform (added 2026-11-30)

- **The iOS core is the source of every core image.** The other platforms use byte-for-byte copies of the iOS files.
  Never redraw, re-export or replace one of them with a look-alike (a vector path, a CSS shape, a system icon of the
  platform) when iOS ships the image as a file.
- **Where the copies live: the resource folder of each platform's core library**, never only in an example app.

  | Platform | Core resource folder | File names |
  |:---|:---|:---|
  | iOS (source) | `CollectionViewClassifyMenu/Resources/CYLClassifyMenuImages.bundle`, then the asset catalog `Class/Other/Symtem/Images.xcassets` | as in iOS |
  | Android | `android/merged/library/src/main/resources/CYLClassifyMenuImages.bundle` | every scale, as in iOS |
  | HarmonyOS | `harmony/classifymenu/src/main/resources/base/media` | the largest scale, without the `@` suffix (`base/media` names cannot contain it) |
  | Mini Program | `CrossPlatform/wechat-miniprogram/packages/cyl-tag-list-miniprogram/miniprogram_dist/cyl-images` | the largest scale, without the suffix |
  | Flutter, React Native | none of their own: they use the native cores | no copies |

- **Which images are core images:** the names the iOS core looks up with `CYLMenuResources.image(named:)` in files the
  library ships. App icons, launch images and images only a demo uses are not core images. The list is `CORE_IMAGES` in
  `scripts/sync-core-images.py`; add a new core image there.
- **Sync and check with the script**, never by hand: `python3 scripts/sync-core-images.py` copies from iOS,
  `python3 scripts/sync-core-images.py --check` exits 1 when a copy is missing or differs. Read its exit code directly,
  not through a pipe. Run the check before every commit that touches a resource file.
- **Template images stay template.** An image whose asset has `template-rendering-intent` (`cyl_fold_chevron`,
  `cyl_more`, `cyl_tag_plus`) must be tinted by every platform with the same style color as on iOS. A PNG is not tinted by
  the means that tint a vector (HarmonyOS `fillColor` tints SVG only), so change the drawing code with the file.
- **Documented exceptions** (listed in the script, with the reason; add one only with a reason):
  HarmonyOS `cyl_fold_chevron` stays an SVG. The default tint is a theme resource (`$r('sys.color.font_primary')`),
  which `fillColor` applies to an SVG, while `cylIconColorFilter` leaves a PNG unchanged for it (the file's black, also
  in dark mode). Replace the SVG with the iOS file only with drawing code that tints a bitmap with a resource color,
  checked on a device in light and dark mode. `cyl_more` and `cyl_trash` have the same limit today: their PNG takes a
  hex color only.
- **System symbols are not copied.** SF Symbols may not be exported to other platforms. Where iOS draws a system symbol
  and keeps a project image as its fallback (`cyl_trash`, `cyl_more`), the other platforms show the project image.
- After a change, build and test each platform that reads the images, and screenshot every icon whose look changes.
- **Launch artwork** ([docs/launch-screen.md](../launch-screen.md)): every non-iOS example shows
  `Example-Shared/LaunchArt/launch-art-square.png` centred on `#FEE4C0` while it starts, in light and dark, and never a blank page.
  HarmonyOS shows the start icon at its own pixel size, so its copies come from `launch-art-square-476.png`, the same
  artwork scaled to 476 px.
  Its copies (`launch_art_square.png` in each example app) are listed in `LAUNCH_COPIES` of the same script, which
  syncs and checks them. Check a cold start by recording it: no frame between the launcher and the first screen may be
  one flat colour.


## Image resources: folder bundles (added 2026-11-19)

Moved from `dependencies.md` on 2026-11-30; the owner's prompt, translated to English: "make sure new image resource
files in the core repository are all managed as folders; on iOS, for example, image files are kept in `.bundle` folders".

- **New images of the core live as files in a folder bundle**, never in an asset catalog. On iOS that folder is
  `CollectionViewClassifyMenu/Resources/CYLClassifyMenuImages.bundle` (PNG files at @1x, @2x, @3x, e.g. `cyl_trash`),
  as CYLTabBarController's `CYLAnimatedItem.bundle`: the podspec copies it into `CYLClassifyMenuResources.bundle`,
  `Package.swift` copies it with `.copy`, and `CYLMenuResources.image(named:)` reads it first (`imagesBundle`).
  Other platforms keep their images in a resource folder of the same kind.


## Related rules in other tags

- Animation files: [Bundled animation files](dependencies.md#bundled-animation-files).
- A package's license ships in its resource folder:
  [License in every published package](dependencies.md#license-in-every-published-package).
- Strings and localization bundles: [i18n.md](i18n.md).
- Images used by documents: [Documentation assets](docs.md#documentation-assets).
