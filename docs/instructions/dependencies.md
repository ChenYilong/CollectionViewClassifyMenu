# Dependencies, licenses and resources

Tag: `dependencies`. The full rules of this tag. [AGENTS.md](../../AGENTS.md) keeps the short form under the heading
`[dependencies] Dependencies, licenses and resources`; read this file when a task touches the tag. Moved from AGENTS.md word for word on 2026-11-22, when
AGENTS.md was limited to 200 lines; section names are unchanged, so a reference such as AGENTS.md "CYLTabBarController reference and dependency" now
means the section of that name here.


## CYLTabBarController reference and dependency

- Every mention of CYLTabBarController (its code, APIs, podspec, initialization,
  animation engine, CI, demos, rules) means its newest commit over every branch,
  found by commit timestamp; it may be on a branch other than `master` or
  `main` (so far `feat/cross-platform-components`), and it is never a CocoaPods
  release.
- **Superseded for the iOS examples (2026-12-03):** they use SwiftPM and the mirror `CYLTabBarController-Swift` by version
  ([examples.md](examples.md#ios-examples-and-ci-use-swift-package-manager-not-cocoapods)); the Podfile rules below apply only to
  the React Native example and to the podspec.
- **State on 2026-12-17 (1.101.2):** the pins are CYLTabBarController's newest release tag, 1.101.2 (mirror `CYLTabBarController-Swift`
  revision `2a7b3d3`): `Package.resolved`, the README's CocoaPods line and the Flutter example's hosted package
  `cyl_tab_bar_controller: 1.101.2` (pub.dev). Three claims, each with its check:
  - The only Podfile left is the React Native example's: `git ls-files '*Podfile'`.
  - The Android pins (`android/merged/library/build.gradle.kts` and the two `cylAndroidVersion` lines) stay at 1.101.1 until
    `cyl-animated-item` 1.101.2 is on Maven Central. Checked 2026-12-17: <https://repo1.maven.org/maven2/io/github/chenyilong/cyl-animated-item/maven-metadata.xml>
    lists 1.101.1 as the latest. **TODO (owner of the move: the Windows session):** when that file lists 1.101.2, change those three
    lines in one commit and delete their lines in `scripts/cyl-tabbar-latest-commit.allow`; until then `--check` prints a `note:` for
    them and exits 0.
  - `harmony/cyltabbar.pin` (`1.101.2+pr847`) is by design: copied HarmonyOS sources keep their recorded commit until copied again.
    It is the fourth line of the allow-list.
  `scripts/cyl-tabbar-latest-commit.sh --check` reads `scripts/cyl-tabbar-latest-commit.allow` (path, then the reason): a drift in a
  listed file is a `note:` (exit 0), any other drift is a `warning:` (exit 1), so a real drift turns it red.
- Before every build, find the newest release tag with `scripts/cyl-tabbar-latest-commit.sh` (`--check` lists every pin that
  differs). When it changed, update every pin and anything copied from CYLTabBarController in the same commit, after checking
  what changed in between.
- A pull request branch that is already merged into the newest branch does not
  count, even when it gets a newer commit afterwards (owner's decision,
  2026-11-17): pin the newest branch's tip, and move once that newer commit is
  merged there. CollectionViewClassifyMenu and CYLSearchViewController pin the
  same commit.
- Note (2026-11-17): from `e7ec145` to the next pin the pins stayed at `fbd05d5`
  (CYLTabBarController PR #814) because the newest branch lacked it; the owner
  merged #814 into `feat/cross-platform-components` (PR #788, `9a54e26`), so the
  pins follow the newest commit of that branch again.
- Search bars in the examples are CYLSearchViewController's `CYLSearchBarView`
  (the sibling `../CYLSearchViewController` repository, unreleased, no API
  compatibility to keep). Change it there as the examples need, commit and
  push on a feature branch, then pin that commit as `CYL_SEARCH` in
  `Example/Podfile` (`:git` + `:commit`, so CI can fetch it). Do not use a
  local `:path` in a committed Podfile: CI does not have the sibling folder.
- If this project is CYLTabBarController itself, depend on it locally instead:
  `pod 'CYLTabBarController', :path => '<relative path to the folder that holds
  CYLTabBarController.podspec>'`. Every other project uses the commit.
- Default integration in the examples (unless a request says otherwise):
  this project integrates CYLTabBarController by default, and every
  CYLTabBarController at the example level is the version **with a
  PlusButton that has a `plusChildViewController`** (the plus button selects
  a page of its own), **created from a local configuration file** in the
  example's bundle: `CYLTabBarController(configurationFile:)` /
  `+tabBarControllerWithConfigurationFile:error:`, with the tabs in
  `CYLTabBarControllerTabBarItemsAttributes`, the plus button in
  `CYLTabBarControllerPlusButton` (its page through
  `CYLTabBarItemPageIdentifier`), pages registered in
  `CYLTabBarPageRegistry`, and a `CYLTabBarControllerContext` of its own per
  tab bar. Build a tab bar in code, or leave out the plus button, only when a
  request asks for it. Details: `docs/instructions/skills/cyl-dependency/`.
- Raised plus button: whenever an example integrates a PlusButton to demonstrate it, always prefer the raised
  ("bulging") plus button effect. Raised means the top of the plus button extends beyond the top edge of the tab
  bar. In a configuration file, raise it with `CYLPlusButtonCenterYOffset` (a negative offset) or
  `CYLPlusButtonCenterYMultiplier`; in code, with `+constantOfPlusButtonCenterYOffsetForTabBarHeight:` /
  `+multiplierOfTabBarHeight:` of `CYLPlusButtonSubclassing`. A flat plus button needs a request. Details:
  `docs/instructions/skills/cyl-dependency/`.
- The core library depends on the shared animated icon + title component only:
  `CYLTagButton` subclasses `CYLAnimatedItemView`, from the pod and module
  `CYLAnimatedItem` (`CYLAnimatedItem.podspec` in CYLTabBarController's
  repository, no dependency on CYLTabBarController; podspec
  `s.dependency 'CYLAnimatedItem'`, Swift `import CYLAnimatedItem`; Swift package
  `.product(name: "CYLTabBarController")`, which still compiles the component
  into that module; Android `io.github.chenyilong:cyl-animated-item`,
  package `com.cyl.animateditem`, built from the pinned commit through
  `substitute(...).using(project(":cylanimateditem"))`; guide:
  <https://github.com/ChenYilong/CYLTabBarController/blob/feat/cross-platform-components/docs/Animated-Item.md>).
  It never depends on an animation engine or library: only the examples add the
  engine subspecs (`CYLAnimatedItem/<Type>`: `LottieSwift`, `LottieObjectiveC`,
  `PAG`, `PAGEnterprise`, `Rive`, `SVGA`, `GIF`) and the Android animation
  libraries (Lottie, libpag, rive-android, SVGAPlayer); without them tags show
  their static images. The display priority, the failure fallbacks, the
  placeholder and the URL loading are the base class's: never reimplement them
  in a subclass. The configuration parser (`CYLTabBarConfigurationParser`) is
  still found at runtime. Since `CYLAnimatedItem` is not on the CocoaPods trunk
  yet, every Podfile names it by `:git` + `:commit` (`CYL_ANIMATED_ITEM`, the
  same commit as `CYL_TAB_BAR`; a Podfile that uses CYLTabBarController names it
  too, because CYLTabBarController's CYLUtils depends on `CYLAnimatedItem/Core`),
  for the example Podfiles that remain until mirror 1.100.3. The library itself is linted with SwiftPM
  (`scripts/spm-lint.sh`, the `pod lib lint` replacement), which resolves the mirror from `Package.swift`.
- Details: `docs/instructions/skills/cyl-dependency/`.


## License in every published package

- **Every package published to an external registry contains its license declaration.** This covers, without
  being limited to, CocoaPods, Swift Package Manager, Gradle / Maven, npm, pub.dev, ohpm and the mini program npm
  packages, on every platform. The license file ships with the package, and the package manifest names it.
- **The license goes into the package's built-in resource container**: when the package already has one, put the
  license file in it; when it has none, create one. On iOS the core's resource bundle
  (`CYLClassifyMenuResources.bundle`) contains `LICENSE`. The same rule applies to every platform: an Android
  library's Java resources (`META-INF/<artifact>/LICENSE`, inside the AAR), an npm package's root (listed in
  `files`), a pub.dev package's root, an ohpm HAR's module root and its `resources/rawfile`, a mini program npm
  package's root and its component folder `miniprogram_dist` (copied into `miniprogram_npm` when DevTools builds npm),
  as CYLTabBarController's `docs/License-Notices.md` does.
- The manifest declares the same license: podspec `s.license` (with `:file`), `Package.swift` resources, Maven POM
  `licenses`, `package.json` / `oh-package.json5` `license`, the pub.dev package's `LICENSE`.
- Ported or copied third-party code keeps its upstream license and notice next to it (for example the Apache-2.0
  ports in `android/`); a package that contains it ships those notices too.
- A package without its license file, or with a placeholder ("TODO: Add your license here"), is not ready to publish.
- The license of this repository's own code is MIT (`LICENSE`, decided 2026-11-17). Check:
  `bash scripts/check-licenses.sh`. Details and the per-platform locations: `docs/instructions/skills/cyl-license/`.


## Bundled animation files

- Keep copied animation files (Lottie, PAG, Rive, GIF) unmodified, with their source, commit, path and
  license in the README next to them. One exception, as in CYLTableViewPlaceHolder
  ([PR #22](https://github.com/ChenYilong/CYLTableViewPlaceHolder/pull/22)): a background fill baked into a
  file (a Rive artboard fill, a "BG" shape) that draws a square behind an icon may be made transparent by
  setting its alpha to 0, and nothing else, when the license allows modification, or when the maintainer
  decides so for a file without a license (`house.riv`, 2026-11-12). Record the change and both SHA-256
  values in that README (`Animations/Rive/README.md`: `truck.riv`, `house.riv`).


## Image and other resource files

Moved to [resources.md](resources.md) (tag `resources`) on 2026-11-30.


## Upstream projects (translations and ports)

- **Upstream projects used for translation.** When a document of this project links to a GitHub repository of
  another project, and that repository is the source of a translation or port (for example the projects ported to
  Kotlin in `android/`), do not translate only its default branch:
  1. **Pull requests.** Visit the upstream's open pull requests and bring them in. If the translation has not started,
     merge the open pull requests into the source first; if it is already done, translate each open pull request's
     change and merge it into our port.
  2. **Issues.** List the upstream's open issues in a table in the related document in `docs/` (create one when none
     fits): column 1 the issue link, column 2 its description, column 3 the fix status (`TODO` by default). Find each
     issue's counterpart in our code and try to fix it.
  3. **Score.** 100 means every listed issue is resolved. Give a score after each fixed issue and continue until 100.
  4. **Order.** For a translation not started yet: merge the open pull requests, fix issues until the score reaches
     60, translate, then fix the remaining issues up to 100. For a finished translation: translate and merge the open
     pull requests, then fix the issues on the translated code up to 100.
  5. The same rule applies to every platform (iOS, Android, Flutter, React Native, HarmonyOS, Mini Program).
  Details: `docs/instructions/skills/cyl-upstream/`. The same rule is in the vault's root `instructions.md` (section 17).

## Depend on the slim `-Swift` mirrors

Owner's rule, 2026-12-09. Verbatim: "修复同步脚本：使用镜像 瘦身spm替换cocoapods … 你应当在编写example过程中，以及core依赖的子组件中，
依赖镜像而非直接使用库本身。在本项目中 镜像库的格式为 库名-Swift". Background: CYLTabBarController issue #826 (a SwiftPM
download of the whole repository was 703 MB; through the mirror `CYLTabBarController-Swift` it is about 2.8 MB without
engines), and a sync script that spent more than ten minutes cloning the whole CYLTabBarController repository.

- **Mirrors** (owner's public repositories whose name ends in `-Swift`; list them with
  `gh api "users/ChenYilong/repos?per_page=100" --jq '.[].name | select(endswith("-Swift"))'`): `CYLTabBarController-Swift`,
  `CYLDeallocBlockExecutor-Swift`, `CYLSearchViewController-Swift`, `CYLTableViewPlaceHolder-Swift`,
  `CollectionViewClassifyMenu-Swift`. A mirror holds `Package.swift`, the library's sources, LICENSE and README; its tags
  are the main repository's release tags.
- **Where the rule applies:** the core's `Package.swift`, every example (iOS native, Flutter, React Native) and every
  script that fetches a library. Use the mirror by version (`from:` or the same release tag), with traits for the
  engines that are needed. On Flutter use the pub.dev package (`cyl_tab_bar_controller`, whose iOS side depends on
  `CYLTabBarController-Swift`) instead of a git dependency on the main repository.
- **Never** clone the whole main repository of a library for a build: no CocoaPods `:git` pods of it, no pub `git:`
  dependency on it, no `git clone` without a filter.
- **Files that are not in a mirror** (HarmonyOS, mini program and Android modules under `CrossPlatform/` or
  `Example-Android/`) are fetched from the main repository at the pinned commit with a partial, sparse fetch of only
  the needed folder (`git fetch --depth 1 --filter=blob:none`, `sparse-checkout`), never a full clone.
- **Exception:** the React Native example's iOS Podfile still installs CYLTabBarController pods from the main
  repository, because React Native has no SwiftPM path for this repository's pod yet (examples.md, "Flutter and React
  Native"). Moving it to the mirror is a TODO (docs/issue-progress.md, 2026-12-09).
- **Android scroll reports from CYLDeallocBlockExecutor:** `AndroidBinding.observeScrolling(owner, view, idleDelayMillis)`
  is in the `cyl-dealloc-block-executor-android` artifact (not the core jar), since 1.4.0; it counts code scrolls too.
  `CYLTagScrollPause.kt` keeps its own finger-only reporter (CYLDeallocBlockExecutor session, 2026-12-09).
