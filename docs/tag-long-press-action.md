# Long-press action and the subtitle callout (CYLTagListView)

One contract for every platform. The list owns the long-press gesture; a **long-press action** owns what it does.
The events (`menuDidLongPressItem`, `tagLongPressHandler`) stay notifications: the built-in actions report them, and they
never change the behavior. Designed by the advisor on 2026-11-25; HarmonyOS is implemented, the other platforms follow.

## Interfaces

| Part | HarmonyOS (done) | Contract |
| --- | --- | --- |
| Action | `CYLTagLongPressAction` | `canBegin(host, indexPath)`, `begin(host, indexPath) -> follows`, optional `end(host, destination, moved)` and `cancel(host)` |
| Host (the list as an action sees it) | `CYLTagLongPressHost` | `subtitleForItem`, `showCallout(text, indexPath)`, `dismissCallout`, `canReorderItem`, `beginReordering`, `endReordering(destination, moved)`, `cancelReordering`, `reportLongPress` |
| Built-in actions | `CYLTagLongPressActions.reorder / report / callout / none`, `handler(closure)`, `first([...])` | `reorder` picks the item up (the data-source move stays in the core); `report` only reports; `callout` shows the subtitle and reports; `none` does nothing; `first` gives the press to the first action whose `canBegin` passes |
| Property | `CYLTagListState.longPressAction` | The default is `first([reorder, report])`: byte for byte the behavior before this API existed |
| Data | `CYLMenuDataSource.menuSubtitleForItem`, `CYLTag.subtitle`, item key `subtitle` | The subtitle is also the item's accessibility hint when the data source gives none |
| Configuration | list key `longPressAction` | `"reorder"`, `"callout"`, `"report"`, `"none"`, or an array (the first that can begin wins). A list without `"none"` and without `"report"` gets `report` appended, so a tag without a subtitle is still reported |

## The callout (same on every platform)

- A small bubble with an arrow pointing at the tag, above it (below when there is no room, or when above it would cover the section header of a first-row tag and there is room below), text up to 3 lines, font 13.
- Dismissed by a tap, a scroll (of the list or of any scroll view that holds it; iOS observes their `contentOffset`), a reload, another long press, or when the list goes away.
- **The release that ends a long press must not tap or select the item.** (On HarmonyOS the release fired a tap after the
  long press, which selected the tag and dismissed the callout: fixed by ignoring the next tap of the item after a
  recognized long press and clearing that on the next touch down.)

## Status

| Platform | State |
| --- | --- |
| HarmonyOS | Done in `harmony/classifymenu` (`bindPopup` with an arrow on the item). Host tests 90/90, ui-test 14/14, seen on the HarmonyOS 6.0.1 x86_64 emulator: `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CollectionViewClassifyMenu/docs/assets/harmonyos-6.0.1-api21-mate70pro-emulator-x86_64-tag-long-press-callout-20261125.jpeg` (raw screenshot, not a labeled sheet; the demo is the "configuration" page, `menu/map-configuration.json`). |
| Android | Done in `android/merged/library`: `CYLTagLongPressAction.kt` (interfaces, built-ins, `CYLTagCalloutBubble` in a `PopupWindow`), `CYLTagListView.longPressAction`, `menuSubtitleForItemAtIndexPath`, `CYLTag.subtitle`, configuration keys `longPressAction` / `subtitle`. Library tests 119, one failure: the known Windows drive-path test (`animationSourceTextSplitsOptionsAsTheEngineDoes`); 5 new in `CYLTagLongPressActionTest`, and the contact-list drag reordering (`CYLTagEditingDragTest`) passes. The popup was not looked at on an emulator. |
| Mini program | Done in `cyl-tag-list`: configuration key / property `longPressAction`, item `subtitle`, event `taglongpress` {section, item, title, subtitle}, a callout (a view with a CSS triangle) hidden by a tap, a fold, a rebuild or another long press, `dismissCallout()`. This list does not reorder, so `"reorder"` does not begin there (the next action takes the press); reordering stays in `cyl-tag-cloud` with its own events. `npm test` 184/184 (6 new in `tag-long-press-action.test.js`). Not seen in DevTools. Update 2026-11-25 (package 0.2.0): `cyl-tag-cloud` is merged into `cyl-tag-list` and removed; flat tags (the `tags` property) are section 0 of the list, their long press goes through the same actions (default `["reorder", "report"]`, `"reorder"` begins where they can move: `allowsReordering` or editing) and the drag runs in the phases `_reorderBegin` / `_reorderChanged` / `_reorderEnd` / `_reorderCancel`; a section list still does not reorder (`tag-list-flat-long-press.test.js`). |
| iOS | Written, not compiled or run (Windows): `CYLTagLongPressAction.swift` (protocols, built-ins, `CYLTagCalloutView` added to the window), `CYLTagListView.longPressAction` with `handleLongPress` going through the action, `menuSubtitleForItem(at:)`, `CYLTag.subtitle`, configuration keys. Tests `CYLTagLongPressActionTests` are at the end of `Example/CYLMenuExampleTests/CYLTagReorderDemoTests.swift` (a file the Xcode project already lists). The Mac session builds it and runs the four iOS suites; the contact-list reordering is `CYLTagReorderDemoTests`. |

## titleMaxLines: how many lines a tag's title may take

Style property `titleMaxLines` (a style key in a configuration: a whole number of 1 or more, or `"unlimited"`). The default is
**1** (one line, a title too wide is truncated); the app chooses any number; **every line is shown with the named constant**
(HarmonyOS `CYLTagTitleMaxLines.unlimited`, Android `CYLTagTitleMaxLines.UNLIMITED`, iOS `CYLTagTitleMaxLines.unlimited`,
mini program `TITLE_MAX_LINES.unlimited`), never a literal such as 0 or 999. A value below 1 is 1. The tag grows taller up to that
many lines. The older boolean `titleWraps` (HarmonyOS, iOS) stays as the short form: true is unlimited, false is 1.

| Platform | State |
| --- | --- |
| HarmonyOS | Done (`CYLMenuStyle.titleMaxLines`, `wrappedTextHeight` / `heightForTitleWidth` take the limit). Host tests 94/94. |
| Android | Done: `CYLMenuStyle.titleMaxLines`, `CYLTagButton.heightForTitleWidth` / `wrappedTextHeight` (a `StaticLayout`), the list measures a wrapping tag at the width it gets, the title label `maxLines`, configuration key. Unit tests check the property, the configuration and that more lines never shrink the height; Robolectric's font metrics are fake (a line has no height), so the real wrapping was **not** looked at on an emulator. |
| Mini program | Done: style key `titleMaxLines`, a wrapping tag's height is a `min-height` and the title is clamped with `-webkit-line-clamp`. Tests 188/188 on the styles; not seen in DevTools. |
| iOS | Written, not compiled: `CYLMenuStyle.titleMaxLines` (`titleWraps` is computed from it), `CYLTagTitleMaxLines.single / unlimited`, the label's `numberOfLines`, the wrapped height cut at the limit, configuration key; tests `CYLTagTitleMaxLinesTests` in `CYLTagReorderDemoTests.swift`. The Mac session builds and runs them. |
