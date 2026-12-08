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

## Also for the tab bar (Android, measured by the Windows session on PR #74, 2026-12-09)

5. `CYLAnimatedItemView.updateIcon` → `ImageView.setImageDrawable` asks for a layout every time an animation finishes loading:
   17 of 19 layout requests during ×50 fast flings. Please skip the request when the drawable's size has not changed.
6. Engine native memory grows on every pass over the animated screens (before CVCM's view reuse: 415 → 582 MB over ×10; with it:
   149 → 348 MB over three ×50 passes, pass 3 at 16–31 fps). Likely cause: each `CYLAnimatedItemView` decodes its own copy, plus
   the `CYLAnimatedItemResources.id` lookups. Please share decoded animations by URL and release them with the view.

## Also: an open content-mode method on CYLAnimatedItemView (every platform, 2026-12-09)

7. `CYLAnimatedItemView.reloadAnimation()` passes a fixed fit to its source (iOS `.scaleAspectFit`, CYLAnimatedItemView.swift
   about line 2390; Android `FIT_CENTER`, CYLAnimatedItemView.kt about line 1541). Please add an open method, the same shape as
   the controller's, e.g. `open func animationViewContentMode() -> UIView.ContentMode` (Android
   `open fun animationViewContentMode(): ImageView.ScaleType`; default aspect fit / FIT_CENTER), and pass its value instead.
   - iOS: `animationSource` is a Swift-only member, so CVCM reaches it only under Swift Package Manager. With an `@objc open`
     method, CocoaPods builds (the React Native iOS example) follow CVCM's mode too.
   - HarmonyOS and the mini program get the same method, which unblocks items 1 and 2 for CVCM.
   - CVCM then overrides that one method in `CYLTagButton` instead of wrapping the factory.

8. Android `CYLRiveTabBarItemAnimationView` keeps re-posting its loop runnable after it leaves the window; the queued messages
   kept removed CVCM tag lists alive (Windows session, 2026-12-09). CVCM works around it by stopping tag animations on detach.
   Please stop the loop in `onDetachedFromWindow`.
