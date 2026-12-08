# Request for CYLTabBarController: animated icon content mode on HarmonyOS and the mini program

Status: drafted 2026-12-09 on `perf/issue-9-scroll-fps` (CollectionViewClassifyMenu PR #74), **not sent**. The owner forwards it.
Context: `docs/issue-progress.md`, DONE entry "animated icon display mode follows tabBarItemAnimationViewContentMode() on
Android too". iOS (`04135ed`) and Android (`0aa280c`) tags already follow the API. HarmonyOS and the mini program can't yet.

## Prompt for the CYLTabBarController session

Please add the animated icon content mode API to the HarmonyOS and WeChat mini program tab bars, the same as on iOS and Android:

1. HarmonyOS (`CrossPlatform/harmonyos-cyltabbar`):
   - `tabBarItemAnimationViewContentMode(): ImageFit` on the tab bar controller, default `ImageFit.Contain`;
   - `CYLAnimatedItemView` takes the mode from a settable source or property instead of the fixed `ImageFit.Contain`.
2. Mini program (the `cyl-animated-item` / tab bar packages):
   - `tabBarItemAnimationViewContentMode()` on the tab bar, default `aspectFit`;
   - `cyl-animated-item` takes the mode as a property instead of the fixed `aspectFit`.
3. With the default implementation, nothing changes on screen.
4. Release it under a tag (main repo and `-Swift` mirror). CollectionViewClassifyMenu then re-syncs its vendored copy
   (`scripts/sync-harmony-vendored.sh`) and moves every tab bar pin together.

Reference implementations: iOS `-[CYLTabBarController tabBarItemAnimationViewContentMode]`; Android
`CYLTabBarController.tabBarItemAnimationViewContentMode()` (`open fun`, default `ImageView.ScaleType.FIT_CENTER`).
