# Example demo rules: Liquid Glass and the gradient

Moved word for word from [docs/instructions/examples.md](examples.md) on 2026-12-27, to keep that file at 200 lines or fewer.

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
- **Light mode has a light backdrop, dark mode a dark one** (owner, 2026-11-30, [Q19](../issue-progress.md#owner-quotes-moved-from-the-instruction-files); in English: "light
  base by day, dark base in dark mode"). Without the difference an example cannot show how the components' own light
  and dark colours sit on the background. The backdrop follows the system's appearance and changes with it.
- **Colours**, a diagonal gradient from top left to bottom right, as in the owner's reference image of 2026-11-30
  (sampled from it and matched to tints of the two iTerm2 colours below):

  | Mode | Top left | Bottom right |
  |:---|:---|:---|
  | Light | `#A6FFE7` (`#00FFBC` at 35% over white) | `#B8B9CA` (`#00033F` at 28% over white) |
  | Dark | `#00033F` | `#005B6B` (`#00FFBC` at 35% over `#00033F`) |

- **Source colours:** the two main custom colours of the profile that the iTerm2 process running on the owner's Mac
  uses, read on 2026-11-30 (sRGB): `#00033F` (iTerm2 "Background Color") and `#00FFBC`
  (iTerm2 "Foreground Color"). Define each mode's pair once per example, as named constants.
- **The components keep their own colours.** The example sets no tag fill, title colour, fold control colour or card
  colour to suit the backdrop: the library's light and dark defaults are what is being tested. The switch sets only
  the tag list's `backgroundStyle`, `sectionBackgroundStyle` and a clear list background, and the tab bar's style.
  Where a default is not readable on either backdrop, record it as a gap of the component.
- Reading iTerm2 preferences is outside this repository: it needs the owner's authorization each time (`[repo-scope]`),
  reads only colour entries, and commits only hex values and key names (no profile name, no other preference). A
  Windows session does not read them itself: it forwards the task to a macOS session
  ([windows.md](windows.md#forward-the-iterm2-colour-reading-to-a-macos-session)).
- The example's own text on the backdrop follows the system's appearance too (dark text in light mode, light text in
  dark mode), so it needs no panel behind it.
- The status bar follows the appearance as well: dark text on the light backdrop, light text on the dark one. A page
  without a navigation bar, or with a transparent one, may need to say so itself.

### A page under CYLTabBar is full screen

A page that runs under the tab bar never insets its bottom: its scrolling view reaches the bottom edge of the screen,
draws and scrolls under the bar, and its last row can be scrolled above the bar.

- **Flutter:** with `Scaffold.extendBody`, use `SafeArea(bottom: false)` and give a native list what the bar covers:
  `bottomOverlayInset: MediaQuery.paddingOf(context).bottom`. A bottom `SafeArea` cancels `extendBody`. A Flutter
  `ListView` without its own `padding` handles it itself.
- **A native list under a bar its platform does not know** (Flutter's): the library's `bottomOverlayInset` (iOS and
  Android), never a spacer, a padding around the platform view or a fixed number.
- **Native iOS:** UIKit's tab bar controller insets by itself. A view put behind the page must not become the first
  subview unless the page names its scroll view with `setContentScrollView`.
- **Every example keeps a geometry test** of this. A screenshot cannot show it: the backdrop fills the band under a
  cut-off page, so it looks like part of the design. State on 2026-12-01:

  | Example | Geometry test |
  |:---|:---|
  | Flutter (iOS, Android) | `integration_test/tag_list_test.dart` and `classify_menu_test.dart`: the lists end at the bottom of the screen. Run on iOS and, on 2026-12-01 at `7d18e922`, on an Android emulator (API 37, x86_64): 2 / 2; scrolled to the end, the last row is above the bar in Liquid Glass and flat (light mode only) |
  | React Native (iOS) | UI test: at the end of the tag page the last tag is above the tab bar. The places list: TODO (macOS). The pages still use a fixed bottom padding of 120; TODO: the wrapper takes `bottomOverlayInset` (macOS) |
  | Native iOS | TODO (macOS) |
  | HarmonyOS (native) | `ohosTest/ets/test/FullScreen.test.ets`, Liquid Glass: the scrolling views of four tab pages end at the screen's bottom; the plus page's last table row scrolls above the bar. 2026-12-01: passes (x86_64 emulator). The flat `cyltabbar` bar sits below the pages, so with the switch off they are not full screen: TODO (the component) |
  | Android (native) | `src/androidTest/.../FullScreenTest.kt` (turn the three animation scales off first). 2026-12-01: **FAILS**: scrolling views end above the black system navigation bar (the theme opts out of edge-to-edge), and Classify and Filter cannot scroll their last rows above the tab bar. TODO (below) |
  | Flutter (HarmonyOS), React Native (Android, OpenHarmony), Mini Program | TODO (Windows) |

### The wave animation

- The gradient **moves with a wave effect**; a still gradient does not meet the rule.
- Reference shape, the same on every platform: the base is the diagonal gradient of the current mode (above). Over it,
  in the lower part of the screen (behind the tab bar), two translucent waves travel horizontally in opposite
  directions, one cycle in 8 s and 12 s, and loop without a visible seam. The waves keep each mode's character: light
  over the light page, dark over the dark page. Colour `#00FFBC` in both modes; opacity 0.25 and 0.4 in light mode,
  0.12 and 0.2 in dark mode. With 0.25 and 0.4 in dark mode the wave band was the brightest part of the dark screen
  (`#00C0A8` at the bottom, against `#00677A` in the owner's reference image; measured on iOS, 2026-11-30).
- The animation runs on the platform's compositor where one exists (for example Core Animation, the native driver of
  React Native) and does not relayout the page.
- It is **still** (first frame) when the system asks to reduce motion, and in screenshot and automated UI test runs
  (an endless animation stalls idle waits, for example Flutter's `pumpAndSettle`, and makes screenshots differ).
  It stops in the background and resumes in the foreground.
- Evidence: two or more frames taken at different times, since one screenshot cannot show motion.
