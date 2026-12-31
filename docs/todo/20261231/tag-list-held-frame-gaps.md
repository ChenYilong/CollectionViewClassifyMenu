# TODO (branch feat/tag-list-held-frame-gaps): write the remaining tag list code statically, then test it once

Stacked on PR #107 (which stacks on PR #105). iOS and the vendored item views are not changed.

## Context

PR #105 keeps a tag icon's frame on Android, HarmonyOS and the Mini Program; PR #107 verified it on emulators and listed
what is left. This branch writes what can be written in this repository without a device.

## Prompt (verbatim)

> Write the code statically and test it all at once when the test conditions are met. Deliver a suitable session in one go
> for the testing task. There is no need to wait for CI results or for other sessions to be processed. Prioritise code
> writing; leave testing and CI until the end for a consolidated
> dry-run of the release script for
> processing. Please ask the advisor to define the criteria for meeting test conditions, and ask Sonnet to carry out the
> code writing and testing tasks. Moving forward: what can be done is to write the code for these platforms statically as
> well, but mark it all as ‘unverified’. Once the static code is written, I will verify it manually.

## When testing starts (all must hold)

1. Every gap below is written in code, or recorded as needing a change upstream.
2. Everything is committed on one branch and the tree is clean.
3. The record marks each device-only behaviour "UNVERIFIED (static, not run on a device)".
4. The test batch is one list: each item runnable here, or named with the reason it is not.

## Scope

| Gap | Where | State |
|:---|:---|:---|
| React Native HarmonyOS: the list sat in an outer `Scroll`, so it made every tag view and saw no scroll (no pause, no deferral) | `react-native/.../harmony/CylTagListRNView.ets`, `CYLTagListView.ets` | written, UNVERIFIED |
| Flutter HarmonyOS: the same | `flutter/cyl_tag_list_ohos`, `CYLTagListView.ets` | written, UNVERIFIED |
| Flutter HarmonyOS: no animation engine registered | `flutter/cyl_tag_list_ohos` (GIF, SVGA, Lottie) | written, UNVERIFIED |
| Flutter HarmonyOS: Rive and PAG engines | host app | not registered: their native libraries are arm64-only, so a plugin dependency would stop x86_64 installs |

## Needs a change in CYLTabBarController (request text, not written here)

- HarmonyOS `CYLAnimatedItemPlayer`: add "play from a progress" (today `play()` starts at 0), so a rebuilt icon plays on
  from its saved frame.
- Android `CYLAnimatedItemPlayer`: a readable and settable position for Rive, SVGA and GIF (they report 0); HarmonyOS:
  the same for Rive.
- Mini Program `cyl-animated-item`: a current frame and "go to frame" on the PAG, SVGA, Rive and GIF engines (only Lottie
  has them).

## Left to verify by hand

- React Native and Flutter on HarmonyOS: scroll a long animated list (tags pause, only the views near the screen exist),
  the content height still reaches the host (React Native `onContentHeightChange`, Flutter `sizesToContent`).
- Flutter on HarmonyOS: GIF, SVGA and Lottie tags animate.
- PAG and Rive playback on an arm64 emulator or device.
