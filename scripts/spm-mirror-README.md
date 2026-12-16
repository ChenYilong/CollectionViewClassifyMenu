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

The skills in `.agents/skills/` of this tag tell your coding agent how to use the library's accessibility API and how to audit and
localize the screens you build with it. Use the same tag for the library and the skills.

1. **Install the skills (Claude Code):**

   ```sh
   claude plugin marketplace add ChenYilong/CollectionViewClassifyMenu-Swift#<a tag of this mirror>
   claude plugin install collectionviewclassifymenu-skills@collectionviewclassifymenu
   ```

   Restart the session. Other agents: copy `.agents/skills/` from the same tag into your project (it also holds the source
   repository's maintainer skills, which you can ignore).
2. **Add the package** with the Swift snippet above (`exact:` set to the same tag), and set the app's deployment target to iOS 15 or later.
3. **Ask the agent**, naming the skill (Claude Code shows them as `/collectionviewclassifymenu-skills:<skill>`):

   | Task | Skill | Example request |
   | --- | --- | --- |
   | Labels, traits and identifiers the tag list provides, and what the host adds | `cyl-accessibility` | "Use cyl-accessibility: which accessibility label and identifier does a tag cell have, and what must my data source add?" |
   | Build or fix accessible UIKit screens | `ios-accessibility` | "Use ios-accessibility to make my tag screen work with VoiceOver and Dynamic Type." |
   | Audit before a release | `accessibility-audit` | "Run accessibility-audit on my app before I release." |
   | Audit UIKit screens for concrete issues | `uikit-accessibility-auditor` | "Use uikit-accessibility-auditor on the view controller that hosts the tag list." |
   | Localize the texts around the tag list | `ios-localization` | "Use ios-localization to localize the strings of my tag screen." |
4. **Update:** when you move to a new tag of the library, move the skills with it: `claude plugin marketplace update collectionviewclassifymenu`, then `claude plugin update collectionviewclassifymenu-skills@collectionviewclassifymenu`.

The skills are guidance for an agent, written from reading the source (`docs/learn-codebase/` in the source repository); check what an agent does against the headers and the source repository's README.
