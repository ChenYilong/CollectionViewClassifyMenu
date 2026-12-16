---
name: cyl-xcode-compat
description: Xcode project format and deployment compatibility for CollectionViewClassifyMenu.
---

# Xcode compatibility

When modifying the project or deployment target, keep the app and podspec at
iOS 15.0 or later. Preserve `objectVersion = 46` and
`compatibilityVersion = "Xcode 3.2"` for Xcode compatibility. Keep schemes in
`xcshareddata/xcschemes` and do not commit personal `xcuserdata`.

Build the shared scheme for a generic iOS Simulator with signing disabled. Do
not copy target identifiers, signing settings or optional dependencies from
CYLTabBarController: this repository has its own app target and source tree.

## Current values (checked against commit 2e537dae)

- Deployment target: iOS 15.0 in `CollectionViewClassifyMenu.podspec` (`s.platform = :ios, '15.0'`), in `Package.swift`
  (`.iOS(.v15)`) and in every `IPHONEOS_DEPLOYMENT_TARGET` of `CollectionViewClassifyMenu.xcodeproj`.
- Podspec: version `1.0.6`, `swift_version = '5.9'`, `static_framework = true`; dependencies `CYLAnimatedItem`,
  `CYLAnimatedItem/Engine` and `CYLDeallocBlockExecutor >= 1.4.0`; the flag `CYL_ANIMATION_ENGINE_AVAILABLE` is set in
  `SWIFT_ACTIVE_COMPILATION_CONDITIONS`. The sources are Swift only (`CollectionViewClassifyMenu/Class/**/*.swift`); the demo
  app's files are excluded by name.
- `Package.swift`: `swift-tools-version: 6.1` (needed for `traits: []` on the CYLTabBarController-Swift mirror),
  `swiftLanguageModes: [.v5]`; products: one library, `CollectionViewClassifyMenu`; the same demo files are excluded.
- Xcode project: `objectVersion = 46`, `compatibilityVersion = "Xcode 3.2"`, `SWIFT_VERSION = 5.0`; the demo app's module is
  `CYLClassifyMenuDemo`. Shared schemes in `xcshareddata/xcschemes`: `CYLClassifyMenuDemo` and
  `CollectionViewClassifyMenuTests`.
