# Example demo rules

Tag: `examples`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[examples] Example demo rules`; read this file when a task touches the tag. Moved from AGENTS.md word for word on 2026-11-22, when
AGENTS.md was limited to 200 lines; section names are unchanged, so a reference such as AGENTS.md "Example demo rules" now
means the section of that name here.


## Example demo rules

- **Animation playback controls.** Every example screen that shows animations (Lottie, PAG, Rive, GIF, symbol
  effects), on every platform (iOS, Android, React Native, Flutter, Mini Program, HarmonyOS), offers three controls
  that combine and act in real time: **Play all** (restart every animation from progress 0, once), a **speed slider**
  and a **loop switch**. Change the core library (and CYLTabBarController's animation engine) when an engine lacks
  the speed or loop API; never work around it in the example. Details, status per platform and the TODO:
  `docs/example-demo-rules.md`. The same rule, with the library-side notes, is in CYLTabBarController's
  `docs/Tab-Icon-Animation-Quick-Start.md` ("Playback controls in the animation examples").


## Sectioned lists in demos use the tag list

- **Rule (owner's request, 2026-11-25).** When an example (demo) screen needs a list with section groups, such as a
  table view with sections, a list with section headers or an inset-grouped list, build it with
  CollectionViewClassifyMenu's tag list (`CYLTagListView`, `CYLTagListState` on HarmonyOS) instead of the platform's own
  grouped list. Use the tag list's section style:
  - One tag list; one section per group; the section title is the section header.
  - A tag shows only the **main title and the icon**. The secondary line (detail, subtitle) is not drawn in the tag.
  - **Colourful page, library plate.** The page behind the list is colourful (a gradient or an image, set in one shared place per example). The library draws the plate itself, one Liquid Glass card per section (sectionStyle insetGrouped, the default, with sectionBackgroundStyle = liquidGlass); the example draws no plate.
  - **Headers and icon colours.** Long headers use headerMaxLines 2 (a named constant); icon colours are static colours passed through the item style (menuStyleForItem + setIconColor), template images, never .alwaysOriginal.
  - **The tail fold control is itself a Liquid Glass tag**, icon only (the same tag background style as the other tags).
  - **Fold with the tail control, icon only.** Sections that have more rows than `defaultVisibleRows` fold with the core's **tail**
    fold control: the last tag of the section is the expand / collapse button and shows only the chevron icon, no More / Less text
    (`foldControl` position `tail`, content `icon`; JSON `"foldControl": {"position": "tail", "content": "icon"}`). Never use the
    header trailing More / Less control in an example.
  - Other positions and contents (`footer`, `headerTrailing`, `title`, `iconAndTitle`) stay available in the core; only the fold-styles demo screen
    (`CYLFoldStylesViewController`) shows them, because that screen exists to demo every variant. (Replaces the earlier rule "More / Less, header trailing", 2026-11-25.)
  - A tap on a tag does exactly what a tap on the replaced cell did (open the screen, select the row). The tag does not
    stay selected unless the cell did.
  - A **long press** on a tag shows the secondary line in a small floating callout with an arrow, through the tag list's
    long-press action API: data source `menuSubtitleForItem` (item key `subtitle`, `CYLTag.subtitle`) and
    `longPressAction` `"callout"` / `CYLTagLongPressActions.callout` (contract:
    [docs/tag-long-press-action.md](../tag-long-press-action.md)). Do not draw a popup in the example.
  - A title that does not fit one line wraps through the style's `titleMaxLines` (default 1; any number; every line
    shown with the named constant `CYLTagTitleMaxLinesUnlimited`, never a literal such as 0 or 999). The tag list leaves
    the number to the app; an example picks its own (the placeholder example uses 3).
  - If the tag list lacks an API the example needs, add it to CollectionViewClassifyMenu first (core first, every
    platform, documented), then use it from the example.
- **After such a change, re-test the contact-list long-press reordering.** Reordering is the tag list's built-in
  `reorder` long-press action; it must behave exactly as before (host tests, ui-test and a look on the emulator).
- Where the example lives in another repository, that repository vendors the library at a pinned commit (see
  [dependencies.md](dependencies.md)); update the pin instead of copying the code by hand.

## Search bars

- A search bar never covers any view, at any time: not the view controller's view, not a sibling, not a background
  view, not a bar item, in every state (scrolling, editing, Cancel shown) and at every Dynamic Type size. A screen
  whose navigation bar holds the search bar removes `.top` from `edgesForExtendedLayout`; a `CYLSearchBarView` is
  laid out against the safe area beside the content, and a colored area behind the status bar ends where the bar
  begins. `CYLSearchBarPlacementTests` checks every screen with a search bar through `CYLViewOverlapInspecting`;
  add a test there for each new one.


## Tab bars

- Tab bars are always at the bottom of the screen, including tab bars nested in
  a screen (such as scenario 2's category tabs); never move a tab bar to the top.
- A screen pushed from a tab sets `hidesBottomBarWhenPushed = YES`, so the
  parent tab bar is hidden after the push.
- Do not set a tab's root view controller `title`; set `navigationItem.title`,
  otherwise it replaces the tab item's title.
- Every example uses CYLTabBarController's tab bar (on each platform, its CYLTabBarController component), never a
  system tab bar. Owner, 2026-11-30: "截图二的example应使用ctltabbar 禁止使用系统tabbar" ("the example in screenshot two
  must use CYLTabBarController's tab bar; system tab bars are forbidden"). **No exception** (owner,
  2026-11-30: "不允许例外"). CYLTabBarController has a HarmonyOS implementation: the HarmonyOS build of the Flutter
  example calls that HarmonyOS core directly (see
  [HarmonyOS: the Flutter example calls the HarmonyOS tab bar core](harmonyos.md#harmonyos-the-flutter-example-calls-the-harmonyos-tab-bar-core)).
  While it still shows Material's bar, the pull request that carries this rule (#32) does not merge.

## Liquid Glass first, and an animated gradient behind the tab bar

Owner's rule, 2026-11-30. It applies to every example on every platform (iOS, Android, React Native, Flutter, Mini
Program, HarmonyOS).

### Styles and the switch

- The **tag list** uses the Liquid Glass style first (`backgroundStyle` = `liquidGlass`).
- **CYLTabBar** uses its Liquid Glass style first (`CYLTabBarStyleType.liquidGlass`, `styleType: 'liquidGlass'`).
- The example has **one switch** that changes both between Liquid Glass and flat (`flat` tag list background,
  `flatDesign` tab bar). It starts **on**: Liquid Glass is shown first. Its label is localized (source key `液态玻璃`:
  "Liquid Glass", zh-Hant "液態玻璃"). There is no second label for the off state.
- Where the system cannot draw Liquid Glass, the core library's own fallback is used; the example does not imitate
  glass. A flat tag keeps a visible fill or border.

### The backdrop behind CYLTabBar

- The view behind CYLTabBar (the tab's page, to the bottom edge of the screen) has a **gradient**. It is set in one
  shared place per example; pages, lists and bar containers above it are transparent where the backdrop must show.
- **Colours:** the two main custom colours of the profile that the iTerm2 process running on the owner's Mac uses.
  Values read on 2026-11-30 (sRGB, the same in light and dark appearance): start `#00033F` (iTerm2 "Background
  Color"), end `#00FFBC` (iTerm2 "Foreground Color"). Define them once per example, as named constants.
- Reading iTerm2 preferences is outside this repository: it needs the owner's authorization each time (`[repo-scope]`),
  reads only colour entries, and commits only hex values and key names (no profile name, no other preference). A
  Windows session does not read them itself: it forwards the task to a macOS session
  ([windows.md](windows.md#forward-the-iterm2-colour-reading-to-a-macos-session)).
- Text drawn directly on the backdrop stays readable in light and dark: use a light text colour on the dark part, or put
  the text on a glass or opaque panel. The two colours do not change for contrast.

### The wave animation

- The gradient **moves with a wave effect**; a still gradient does not meet the rule.
- Reference shape, the same on every platform: the base is a vertical linear gradient from `#00033F` (top) to
  `#00FFBC` (bottom). Above it, in the lower part of the screen (behind the tab bar), two translucent waves in
  `#00FFBC` (opacity about 0.25 and 0.4) travel horizontally in opposite directions, one cycle in 8 s and 12 s, and
  loop without a visible seam.
- The animation runs on the platform's compositor where one exists (for example Core Animation, the native driver of
  React Native) and does not relayout the page.
- It is **still** (first frame) when the system asks to reduce motion, and in screenshot and automated UI test runs
  (an endless animation stalls idle waits, for example Flutter's `pumpAndSettle`, and makes screenshots differ).
  It stops in the background and resumes in the foreground.
- Evidence: two or more frames taken at different times, since one screenshot cannot show motion.

### Status per example

Update the row when a platform changes.

| Example | Glass first | Switch | Gradient | Wave |
|:---|:---|:---|:---|:---|
| Flutter (Android) | DONE | DONE | DONE | TODO |
| Flutter (iOS) | Dart code in, TODO verify (macOS) | Dart code in, TODO verify (macOS) | Dart code in, TODO verify (macOS) | TODO |
| Flutter (HarmonyOS) | TODO | TODO | TODO | TODO; also the `cyltabbar` core tab bar |
| iOS (native, macOS) | TODO | TODO | TODO | TODO |
| React Native (JavaScript: macOS; Android check: Windows) | TODO | TODO | TODO | TODO |
| Android (native) | TODO | TODO | TODO | TODO |
| HarmonyOS (native) | TODO | TODO | TODO | TODO |
| Mini program | TODO | TODO | TODO | TODO |

Flutter (Android), API 37 emulator, 2026-11-30: both looks and the switch back, light and dark. Gaps in
CYLTabBarController: its glass bar does not blur Flutter content, and in dark mode the example's unselected tab icons
are nearly invisible.

