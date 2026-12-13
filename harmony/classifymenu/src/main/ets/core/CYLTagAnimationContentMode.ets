/**
 * The display mode (image fit) of a tag's animated icon, CVCM's counterpart of CYLTabBarController's open
 * `tabBarItemAnimationViewContentMode()` (owner, 2026-12-09, issue #9 follow-up; iOS CYLTagButton+AnimationContentMode.swift,
 * Android CYLTagAnimationContentMode.kt). The same order on every platform:
 * 1. the tag's style value `CYLMenuStyle.animationContentMode` (configuration key `animationContentMode`);
 * 2. else the tag's host's `tagItemAnimationViewContentMode()` (`CYLTagListState`, `CYLClassifyMenuViewController`,
 *    `CYLMultipleFilterController`; a subclass may override it);
 * 3. else the tab bar controller's `tabBarItemAnimationViewContentMode()`: HarmonyOS's `cyltabbar` has no such API yet
 *    (docs/todo/20261209/tabbar-animation-content-mode-harmony-miniprogram.md), so this step is skipped;
 * 4. else `ImageFit.Contain` (aspect fit).
 *
 * No visible effect yet: CYLTabBarController's `CYLAnimatedItemView` (vendored, not edited here) draws every animation with
 * a fixed `ImageFit.Contain`. The value is resolved and kept, so the icons follow it once the component takes a mode.
 */
export interface CYLTagAnimationContentModeProviding {
  /** The image fit of the animated icons of the tags inside. */
  tagItemAnimationViewContentMode(): ImageFit;
}

export class CYLTagAnimationContentMode {
  /** The default implementation's value: aspect fit (iOS `.scaleAspectFit`, Android `FIT_CENTER`). */
  static readonly defaultMode: ImageFit = ImageFit.Contain;

  /**
   * The configuration names, as iOS and Android: "aspectFit", "aspectFill", "scaleToFill" (compared lower-cased; names only),
   * the modes every engine draws.
   */
  static named(name: string): ImageFit | undefined {
    switch (name.toLowerCase()) {
      case 'aspectfit':
        return ImageFit.Contain;
      case 'aspectfill':
        return ImageFit.Cover;
      case 'scaletofill':
        return ImageFit.Fill;
      default:
        return undefined;
    }
  }

  /** The default implementation of a host: its injected value, else the tab bar's (none on HarmonyOS yet), else aspect fit. */
  static defaultFor(injected: ImageFit | undefined): ImageFit {
    return injected ?? CYLTagAnimationContentMode.defaultMode;
  }
}
