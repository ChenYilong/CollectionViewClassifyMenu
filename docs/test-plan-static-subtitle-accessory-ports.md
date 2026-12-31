# Test plan: static ports of the tag subtitle and trailing accessory (branch `ChenYilong/cvcm-subtitle-accessory`, #102)

中文：Android、HarmonyOS、小程序与 H5 的副标题和后沿装饰图代码是静态编写的（2026-12-31）。下表每一项在你手动验证前都是
**未验证**。
English: the Android, HarmonyOS, mini program and H5 code was written without being run (2026-12-31). Every row below is
**UNVERIFIED** until you check it by hand. Consolidated local run results are in "Local run".

Names are the iOS ones: `showsSubtitle`, `subtitleFont`, `subtitleTextColor`, `trailingAccessoryImage`,
`trailingAccessoryColor`. Turn both features on for a list, then check each row.

## Manual checks

| Platform | Check by hand | State |
|:--|:--|:--|
| All | With the defaults, existing pages look as before (icon-only, stacked and badged tags included) | UNVERIFIED |
| Android (device) | A wrapped subtitle is not clipped at large font size; a small `maxItemHeight` shows whole lines or none | UNVERIFIED |
| Android (device) | Right-to-left order is right and an `autoMirrored` chevron flips; normal, selected, disabled and dark tints | UNVERIFIED |
| Android (device) | TalkBack reads "title, subtitle" once and skips the chevron; edit and rename hide it and leave no gap | UNVERIFIED |
| Android (device) | Fast scrolling leaves no stale subtitle or chevron on a reused tag | UNVERIFIED |
| HarmonyOS (device or emulator) | Default subtitle and accessory colours are readable in light and dark | UNVERIFIED |
| HarmonyOS | Right-to-left (system and list only): the chevron flips exactly once, the badge sits correctly | UNVERIFIED |
| HarmonyOS | A wrapped subtitle is not clipped, also under `maxItemHeight`; the screen reader reads "title, subtitle" once | UNVERIFIED |
| Mini Program (WeChat DevTools) | Tags with and without subtitles are the same height, tail fold tag included; a long subtitle wraps inside the tag | UNVERIFIED |
| Mini Program | Chevron centred at the trailing edge, on the left in `direction: 'rtl'`; tinted in selected, disabled and dark | UNVERIFIED |
| Mini Program | Editing or renaming hides the accessory; VoiceOver / TalkBack reads "title, subtitle" and skips the chevron | UNVERIFIED |
| H5 (Safari, WKWebView) | A `<button>` tag with a subtitle lays out correctly; mixed rows, long titles and `default-visible-rows` | UNVERIFIED |
| H5 | VoiceOver reads "title, subtitle" on links and buttons; light, dark, right-to-left, forced colours | UNVERIFIED |

## Known differences from iOS

- Android: no separate Voice Access name (it may read "title, subtitle"); content mirrors only when a subtitle or accessory shows.
- HarmonyOS: a symbol or unsized image draws at 16 vp; only symbols and SVGs are tinted; any accessory image is flipped in right-to-left.
- Mini Program: the accessory draws in the `imageSize` box; only `system:` symbols are tinted; flat tags have no right-to-left.
- H5: one truncated subtitle line, size only (`--cyl-subtitle-font-size`); only the built-in chevron is tinted; a later `dir`
  change on an ancestor does not re-mirror it.

## Local run
