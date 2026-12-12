# CYLDeallocBlockExecutor (Android): a callback that captures its owner keeps it alive (draft, not sent)

Found 2026-12-09 by the Windows CollectionViewClassifyMenu session (issue #9, PR #74). The owner decides whether and when this
goes to the CYLDeallocBlockExecutor repository.

- What was seen: `LifecycleRegistry` keeps its registries in a static `HashMap` (`registries`). It holds each registry's owner
  weakly (`WeakReference<Any>`) and drops registries whose owner is gone, but it holds the callbacks (`Entry.callback`)
  strongly. CollectionViewClassifyMenu's `CYLTagScrollPause` registered callbacks on `LifecycleRegistry.of(scrollView)` that
  captured the pauser, which holds the scroll view. So the static map kept the scroll view, its list, cells and animations
  alive for good.
- Fixed in CollectionViewClassifyMenu: the callbacks reach the pauser through a `WeakReference`.
- Core: no bug in the weak-owner design. Suggested for the core (core 1.4.0, `LifecycleRegistry.kt`):
  - document on `addLifecycleCallback`, `addCustomCallback` and `addDeallocCallback` that the callback must not capture the
    owner (or anything that holds it) strongly, the same rule as `weakSelf` in the iOS blocks;
  - optionally, an overload that passes the owner into the callback, so callers do not need to capture it.
