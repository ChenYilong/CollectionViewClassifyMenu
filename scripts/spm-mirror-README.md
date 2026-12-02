# CollectionViewClassifyMenu for Swift Package Manager (source mirror)

This repository is a **source mirror** of [ChenYilong/CollectionViewClassifyMenu](https://github.com/ChenYilong/CollectionViewClassifyMenu),
made for Swift Package Manager (SwiftPM). It holds only `Package.swift`, the library in `CollectionViewClassifyMenu/` and the `LICENSE`,
so adding it to a project downloads a few megabytes, not the whole repository. Do not edit it: every file is replaced when the mirror is
synced (`scripts/sync-spm-mirror.sh` in the source repository). Issues and pull requests belong to the source repository.

This copy: branch `@BRANCH@`, source commit `@SHA@`.

```swift
dependencies: [
    .package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", revision: "<a tag or commit of this mirror>"),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift"),
    ]),
]
```

Use `revision:` (a tag name works), not `from:`: this package depends on the CYLTabBarController-Swift mirror by revision, and SwiftPM
refuses a version-resolved package with revision-based dependencies. iOS 15 or later; Swift tools 6.1 (Xcode 16.3) or later.
