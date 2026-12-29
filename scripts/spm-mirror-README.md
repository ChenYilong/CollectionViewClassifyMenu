# CollectionViewClassifyMenu for Swift Package Manager (source mirror)

This repository is a **source mirror** of [ChenYilong/CollectionViewClassifyMenu](https://github.com/ChenYilong/CollectionViewClassifyMenu),
made for Swift Package Manager (SwiftPM). It holds `Package.swift`, the library in `CollectionViewClassifyMenu/`, the `LICENSE` and the agent skills (`.agents/skills/`, `.claude-plugin/`),
so adding it to a project downloads a few megabytes, not the whole repository. Do not edit it: every file is replaced when the mirror is
synced (`scripts/sync-spm-mirror.sh` in the source repository). Issues and pull requests belong to the source repository.

This copy: branch `@BRANCH@`, source commit `@SHA@`.

```swift
dependencies: [
    .package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", exact: "<a tag of this mirror>"),
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift"),
    ]),
]
```

For a release, use `exact:` with a tag of this mirror, so the library and the skills below stay at the same version (`revision:` with a
commit also works). iOS 15 or later; Swift tools 6.1 (Xcode 16.3) or later (`Package.swift`).

## Integrate with the agent skills

The skills in `.agents/skills/` of a tag tell your coding agent how to use the library's accessibility API and how to audit and
localize the screens you build with it. **Use the same tag for the library and the skills.** The steps below take about ten minutes.

### 0. What you need

- An iOS app (UIKit) with a deployment target of **iOS 15.0 or later**, built with **Xcode 16.3 or later** (this package's Swift tools version is 6.1).
- For the plugin route: Claude Code. Other agents can read the skills as plain files (step 2).

### 1. Pick a tag and add the package

1. Open the tags of this repository and pick one, for example the newest. Write it down: it is `<tag>` below.
2. In Xcode: *File > Add Package Dependencies...*, enter `https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git`,
   set the dependency rule to **Exact Version** with `<tag>`, and add the product **CollectionViewClassifyMenu** to your app target.
   Or in a `Package.swift` use the snippet above.
3. SwiftPM also fetches the two packages this one depends on: `CYLTabBarController-Swift` (`from: "1.100.2"`, `traits: []`, so no animation
   engine package is downloaded) and `CYLDeallocBlockExecutor-Swift` (`from: "1.4.0"`). With `traits: []` the library alone shows
   animated tags as still images; an app that wants Lottie, Rive, PAG or SVGA playback adds those engine packages itself (see the source
   repository's `docs/swift-package-manager.md`).

### 2. Install the skills

```sh
claude plugin marketplace add ChenYilong/CollectionViewClassifyMenu-Swift#<tag>
claude plugin install collectionviewclassifymenu-skills@collectionviewclassifymenu
claude plugin list
```

Restart the Claude Code session. The skills appear as `/collectionviewclassifymenu-skills:<skill>`. Without Claude Code, copy `.agents/skills/` from the same
tag into your project (it also holds the source repository's maintainer skills, which you can ignore).

### 3. Show a first tag list

This is the smallest working screen (it is the repository's `Example-SPM` app, shortened):

```swift
import UIKit
import CollectionViewClassifyMenu

final class TagsViewController: UIViewController {
    // The list holds its data source weakly: keep a strong reference, as this property does.
    let dataSource = CYLTagDataSource(tags: ["Swift", "SwiftUI", "UIKit", "Xcode"]
        .enumerated().map { CYLTag(identifier: $0.offset, title: $0.element) })
    private lazy var tagListView = CYLTagListView(foldControl: nil, title: "Popular tags")

    override func viewDidLoad() {
        super.viewDidLoad()
        tagListView.menuDataSource = dataSource
        tagListView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tagListView)
        NSLayoutConstraint.activate([
            tagListView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            tagListView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            tagListView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            tagListView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
        tagListView.reloadMenuData()
    }
}
```

Build and run. If the list is empty, the data source was released: store it in a property of a long-lived object.
When you select items by code with `CYLMultipleFilterController.setSelectedIndexPaths`, validate the index paths first: an index outside the
menu, or an exclusive item selected together with another item of its section, raises an `NSInvalidArgumentException` that Swift cannot catch.

### 4. Ask your agent, naming the skill

| Task | Skill | Example request |
| --- | --- | --- |
| Labels, traits and identifiers the tag list provides, and what your data source adds | `cyl-accessibility` | "Use cyl-accessibility: which accessibility label and identifier does a tag cell have, and what must my data source add?" |
| Build or fix accessible UIKit screens | `ios-accessibility` | "Use ios-accessibility to make my tag screen work with VoiceOver and Dynamic Type." |
| Audit before a release | `accessibility-audit` | "Run accessibility-audit on my app before I release." |
| Audit UIKit screens for concrete issues | `uikit-accessibility-auditor` | "Use uikit-accessibility-auditor on the view controller that hosts the tag list." |
| Localize the texts around the tag list | `ios-localization` | "Use ios-localization to localize the strings of my tag screen." |

Check what the agent writes against the library's headers and the source repository's README; the skills are guidance, written from reading the source (`docs/instructions/learn-codebase/` in the source repository).

### 5. Update

When you move to a new tag of the library, move the skills with it: set the new `exact:` tag in your package, then
`claude plugin marketplace update collectionviewclassifymenu` and `claude plugin update collectionviewclassifymenu-skills@collectionviewclassifymenu`.
To remove them: `claude plugin uninstall collectionviewclassifymenu-skills@collectionviewclassifymenu`.

### If something fails

- *The package does not resolve or build on an older Xcode*: this package needs Swift tools 6.1 (Xcode 16.3 or later), as `Package.swift` states.
- *The plugin is not found*: `#<tag>` must name a tag or branch that exists on this mirror, and `claude plugin marketplace add` must run before `install`.
