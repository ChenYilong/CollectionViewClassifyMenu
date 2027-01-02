# 发布 / Release

| 中文 | English |
|:---|:---|
| CollectionViewClassifyMenu 的版本如何发布，以及集成方如何依赖。2026-12-02 为首个版本 `1.0.0` 添加（所有者要求：“合并到master 打tag，复制cyltabbar里的脚本改造为本仓库的发布脚本，发布新版本。并通知集成方以版本方式依赖”）。 | How a version of CollectionViewClassifyMenu is released, and how integrators depend on it. Added 2026-12-02 for the first release, `1.0.0` (owner's request: "merge into master, tag it, copy the script from cyltabbar and adapt it into this repository's release script, release the new version. And tell integrators to depend on it by version"). |

## 步骤 / Steps

| 中文 | English |
|:---|:---|
| 优先 Swift Package Manager（2026-12-04，所有者要求：“修改本仓库发布脚本，请完成iOS 由cocoapods迁移spm后，继续flutter的类似发布脚本spm迁移。”）。 | Swift Package Manager first (2026-12-04, owner's request: "change this repository's release script; after moving iOS from CocoaPods to SPM, continue with the similar SPM migration of the Flutter release script."). |
| 0. **选择不低于 CYLTabBarController 的版本号**（所有者规则，2026-12-16）：[master 上的 CYLTabBarController.podspec](https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3) 第 3 行的 `s.version` 是所有平台的下限（tag 的版本即各平台的版本）。用 `bash scripts/check-version-floor.sh <x.y.z>` 检查；`bump`、`release.sh`、`release.yml` 与 `publish-platforms.yml` 也会运行它，读不到下限时停止发布（docs/instructions/ci-cd.md，"A release is never below CYLTabBarController's version"）。本项目处于 1.0.x 时，下一个版本因此是 1.101.2 或更高。 | 0. **Choose a version that is not below CYLTabBarController's** (owner's rule, 2026-12-16): `s.version` in line 3 of [CYLTabBarController.podspec on master](https://github.com/ChenYilong/CYLTabBarController/blob/master/CYLTabBarController.podspec#L3) is the floor, on every platform (the tag's version is the version of all of them). `bash scripts/check-version-floor.sh <x.y.z>` checks it; `bump`, `release.sh`, `release.yml` and `publish-platforms.yml` run it too, and an unreadable floor stops the release (docs/instructions/ci-cd.md, "A release is never below CYLTabBarController's version"). While this project is at 1.0.x, the next release is therefore 1.101.2 or higher. |
| 1. 在一个向 `master` 开着拉取请求的分支上：运行 `scripts/release-version.sh bump <x.y.z>`（见 "Where the version lives"），把该版本的说明加入 `flutter/cyl_tag_list/CHANGELOG.md`，提交，等 CI 通过（`shellcheck` job 会在拉取请求上运行发布脚本）。 | 1. On a branch with an open pull request to `master`: `scripts/release-version.sh bump <x.y.z>` (see "Where the version lives"), add the version's notes to `flutter/cyl_tag_list/CHANGELOG.md`, commit, let CI pass (the `shellcheck` job runs the release scripts on the pull request). |
| 2. 合并拉取请求（merge commit）。 | 2. Merge the pull request (merge commit). |
| 3. 运行 `scripts/release.sh <x.y.z>`（先执行下面说明的 dry run）：检查合并提交中的版本号，先同步源码镜像 `CollectionViewClassifyMenu-Swift`（master 与同名 tag），再给 `origin/master` 打 tag、推送 tag，检查**两个仓库**都有该 tag（`scripts/check-release-tags.sh <x.y.z>`；缺一个则发布未完成），并针对镜像的 tag 打包 Flutter 插件（`build/flutter-release/cyl_tag_list-<x.y.z>.tar.gz`）。手动推送 tag 也可以：其余由下面的 workflow 完成。Dry run：`scripts/release.sh <x.y.z> --dry-run` 检查版本下限、合并提交中的版本号以及 origin 是否已有该 tag；不同步、不打 tag、不推送。它不能在 Windows 上运行（`tar` 无法在 `.example-packages` 中创建符号链接）。 | 3. `scripts/release.sh <x.y.z>` (run the dry run of the note below first): checks the versions in the merge commit, first syncs the source mirror `CollectionViewClassifyMenu-Swift` (master and the same tag), then tags `origin/master`, pushes the tag, checks that **both repositories** have it (`scripts/check-release-tags.sh <x.y.z>`; a release is not done without it) and packs the Flutter plugin against that mirror tag (`build/flutter-release/cyl_tag_list-<x.y.z>.tar.gz`). Pushing the tag by hand also works: the workflow below does the rest. Dry run: `scripts/release.sh <x.y.z> --dry-run` checks the floor, the versions in the merge commit and whether origin has the tag; nothing is synced, tagged or pushed. It does not run on Windows (`tar` cannot create the symlink in `.example-packages`). |
| 4. 打 tag 后运行 `.github/workflows/release.yml`（改编自 CYLTabBarController）： | 4. `.github/workflows/release.yml` (adapted from CYLTabBarController's) runs on the tag: |
| ↳ `scripts/release-version.sh check <tag>`：所有文件写的都是 tag 的版本号； | ↳ `scripts/release-version.sh check <tag>`: every file names the tag's version; |
| ↳ 创建 GitHub Release，并自动生成说明； | ↳ creates the GitHub Release with generated notes; |
| ↳ `spm-mirror` job：把镜像的 `master` 同步到 tag 对应的提交，并打上相同版本的 tag（`scripts/sync-spm-mirror.sh`，重复运行无操作）。需要仓库密钥 `SPM_MIRROR_TOKEN`（或 `SWIFT_MIRROR_TOKEN`），即对镜像有 `contents: write` 权限的 token（workflow 自带的 token 不能推送到另一个仓库）；没有它时该 job 失败并给出手动执行的命令； | ↳ `spm-mirror` job: syncs the mirror's `master` to the tag's commit and tags it with the same version (`scripts/sync-spm-mirror.sh`, a re-run is a no-op). Needs the repository secret `SPM_MIRROR_TOKEN` (or `SWIFT_MIRROR_TOKEN`), a token with `contents: write` on the mirror (the workflow's own token cannot push to another repository); without it the job fails with the command to run by hand; |
| ↳ `flutter-package` job（在镜像之后）：`scripts/flutter-release.sh <tag>` 构建插件包，运行 `flutter pub publish --dry-run` 并把压缩包附到 Release；只有仓库变量 `PUB_DEV_ENABLED` 为 `true` 时才执行 `flutter pub publish`； | ↳ `flutter-package` job (after the mirror): `scripts/flutter-release.sh <tag>` builds the plugin package, runs `flutter pub publish --dry-run` and attaches the tarball to the Release; `flutter pub publish` only when the repository variable `PUB_DEV_ENABLED` is `true`; |
| ↳ 没有 CocoaPods job：CI 不保留任何 CocoaPods 命令（所有者，2026-12-04），且 trunk 已只读（见下文）：git tag 就是发布。podspec 为现有用户保留，他们引用 tag（`:git` + `:tag`）。 | ↳ no CocoaPods job: CI keeps no CocoaPods command (owner, 2026-12-04), and the trunk is read-only (below): the git tag is the release. The podspec stays for existing users, who reference the tag (`:git` + `:tag`). |

## 版本号写在哪里 / Where the version lives

| 中文 | English |
|:---|:---|
| `scripts/release-version.sh get \| check <v> \| bump <v>` 读写所有这些位置；`check` 列出每个不一致的文件。 | `scripts/release-version.sh get \| check <v> \| bump <v>` reads and writes all of them; `check` names each file that differs. |

| 文件 | 字段 | 读取方 |
|:--|:--|:--|
| `CollectionViewClassifyMenu.podspec` | `s.version`（`get` 的基准） | 现有的 CocoaPods 用户（`:tag =>`） |
| `README.md` | SwiftPM 行 `CollectionViewClassifyMenu-Swift.git", from: "<v>"`（README 不展示 Podfile） | 集成方 |
| `flutter/cyl_tag_list/pubspec.yaml` | `version:` | Flutter (pub) |
| `flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu.podspec` | `s.version` | 仍使用 CocoaPods 的 Flutter 应用 |

| File | Field | Read by |
|:--|:--|:--|
| `CollectionViewClassifyMenu.podspec` | `s.version` (the reference for `get`) | existing CocoaPods users (`:tag =>`) |
| `README.md` | the SwiftPM line `CollectionViewClassifyMenu-Swift.git", from: "<v>"` (README shows no Podfile) | integrators |
| `flutter/cyl_tag_list/pubspec.yaml` | `version:` | Flutter (pub) |
| `flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu.podspec` | `s.version` | Flutter apps that still use CocoaPods |

| 中文 | English |
|:---|:---|
| SwiftPM 本身没有版本字段：版本就是本仓库和镜像上的 tag。 | SwiftPM itself has no version field: a version is the tag, on this repository and on the mirror. |

## Flutter 插件 / Flutter plugin

| 中文 | English |
|:---|:---|
| Flutter 一侧相当于 SwiftPM 镜像。在本仓库内，插件的 Swift 包（`flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu/Package.swift`）通过本地路径（`path: "../../../.."`）引用核心库，因此示例针对当前源码构建，对本仓库的 `git:` 依赖（配 `path: flutter/cyl_tag_list`）继续可用。单独发布的包（pub.dev、Release 压缩包）周围没有仓库，所以 `scripts/flutter-release.sh` 会： | The Flutter counterpart of the SwiftPM mirror. Inside this repository the plugin's Swift package (`flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu/Package.swift`) reaches the core by a local path (`path: "../../../.."`), so the example builds against the current sources, and a `git:` dependency on this repository (with `path: flutter/cyl_tag_list`) keeps working. A package published on its own (pub.dev, the Release tarball) has no repository around it, so `scripts/flutter-release.sh`: |
| 1. 取 tag 处插件的受版本控制文件（`git archive`）并检查版本号； | 1. takes the plugin's tracked files at the tag (`git archive`) and checks the versions; |
| 2. 把该依赖改写为 `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", exact: "<v>")`，并把 product 的 package 改为 `CollectionViewClassifyMenu-Swift`（`exact:`：插件与核心库一起发布）； | 2. rewrites that dependency to `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", exact: "<v>")` and the product's package to `CollectionViewClassifyMenu-Swift` (`exact:`: the plugin and the core are released together); |
| 3. 在以下情况失败：仍有 Swift 包路径指向插件之外（只允许 Flutter 生成的 `../FlutterFramework`）、`pubspec.yaml` 有 path 依赖或 `publish_to: none`、插件没有 `LICENSE`； | 3. fails when a Swift package path still leaves the plugin (only `../FlutterFramework`, which Flutter generates, may), when `pubspec.yaml` has a path dependency or `publish_to: none`, or when the plugin has no `LICENSE`; |
| 4. 检查镜像是否有该 tag（用 `--no-remote` 时跳过，如拉取请求检查），装有 Flutter 时运行 `flutter pub publish --dry-run`； | 4. checks that the mirror has the tag (skipped with `--no-remote`, as in the pull-request check) and runs `flutter pub publish --dry-run` when Flutter is installed; |
| 5. 打包为 `<out>/cyl_tag_list-<v>.tar.gz`，并在旁边保留解包副本（pub.dev 从该文件夹发布）。 | 5. packs `<out>/cyl_tag_list-<v>.tar.gz` and leaves an unpacked copy next to it (the folder pub.dev publishes from). |
| 插件从 1.0.2 起采用库的版本号（此前为 `0.0.1`）。自 2026-12-06 起示例应用用 Swift Package Manager 构建（`enable-swift-package-manager: true`，没有 Podfile）；插件的 manifest 解析 Flutter 的符号链接以找到仓库，`flutter-release.sh` 从发布包中删除这些行。 | The plugin takes the library's version from 1.0.2 on (it was `0.0.1`). Since 2026-12-06 the example app builds with Swift Package Manager (`enable-swift-package-manager: true`, no Podfile); the plugin's manifest resolves Flutter's symbolic link to find the repository, and `flutter-release.sh` removes those lines from the release package. |
| TODO（所有者）：pub.dev 发布需要用所有者账号在 pub.dev 创建包 `cyl_tag_list`，为 `ChenYilong/CollectionViewClassifyMenu` 启用自动发布（tag 模式 `{{version}}`），再设置仓库变量 `PUB_DEV_ENABLED=true`。已发布插件的 Android 部分使用 Maven 上的 `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0`；首次发布到 pub.dev 前确认它已发布。此处未验证：`flutter pub publish --dry-run`（该 Linux 会话没有 Flutter；release workflow 会运行它）。 | TODO (owner): pub.dev publishing needs the package `cyl_tag_list` created on pub.dev by the owner's account, automated publishing enabled for `ChenYilong/CollectionViewClassifyMenu` with the tag pattern `{{version}}`, then the repository variable `PUB_DEV_ENABLED=true`. The Android part of the published plugin uses `io.github.chenyilong:cyl-collection-view-classify-menu:0.1.0` from Maven; check that it is published before the first pub.dev release. Not verified here: `flutter pub publish --dry-run` (no Flutter in this Linux session; the release workflow runs it). |

## 为什么没有 CocoaPods trunk 步骤 / Why there is no CocoaPods trunk step

| 中文 | English |
|:---|:---|
| CocoaPods trunk 自 2026-12-02 起只读，不接受新版本（CYLTabBarController 会话于 2026-12-04 报告），因此 `pod trunk push` 无论手动还是在 CI 中都会失败（原 `scripts/pod-lint.sh` 及其 `push` 命令已删除）。在此之前 podspec 本来也无法推送：它依赖 `CYLAnimatedItem`，而 CYLAnimatedItem、CYLBadge 和 CYLUtils 从未上过 trunk（2026-12-02 检查）。发布就是 git tag：SwiftPM 用户使用镜像的 tag，CocoaPods 用户使用下面的 `:git` + `:tag` 行。 | The CocoaPods trunk is read-only since 2026-12-02 and accepts no new versions (reported by the CYLTabBarController session, 2026-12-04), so `pod trunk push` fails (the former `scripts/pod-lint.sh` with its `push` command is removed), by hand as well as in CI. Before that, the podspec could not be pushed anyway: it depends on `CYLAnimatedItem`, and CYLAnimatedItem, CYLBadge and CYLUtils were never on the trunk (checked 2026-12-02). A release is the git tag: SwiftPM users take the mirror's tag, CocoaPods users the `:git` + `:tag` line below. |

## 集成方如何按版本依赖 / How integrators depend on a version

| 包管理器 | 写法 | 原因 |
|:--|:--|:--|
| CocoaPods | `pod 'CollectionViewClassifyMenu', :git => 'https://github.com/ChenYilong/CollectionViewClassifyMenu.git', :tag => '1.0.2'`，并从 CYLTabBarController 取该版本 Podfile 指定提交（1.0.0 为 `543073de`）的 CYLAnimatedItem、CYLBadge 和 CYLUtils，以及 `pod 'CYLDeallocBlockExecutor', '~> 1.4'` | 尚未上 trunk（见上文）。 |
| SwiftPM | `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", from: "1.0.2")` | 镜像只含源码（tag `1.0.1` = master `6894ec44`，`scripts/sync-spm-mirror.sh`）：冷启动解析约 8 MB。从 1.0.1 起 `from:` 可用（tab bar 镜像上为 `from: "1.100.1"`）；1.0.0 按 revision 引用 tab bar 镜像，SwiftPM 不允许按版本解析的包这样做。 |

| Package manager | Line | Why |
|:--|:--|:--|
| CocoaPods | `pod 'CollectionViewClassifyMenu', :git => 'https://github.com/ChenYilong/CollectionViewClassifyMenu.git', :tag => '1.0.2'`, plus CYLAnimatedItem, CYLBadge and CYLUtils from CYLTabBarController at the commit that version's Podfile names (`543073de` for 1.0.0) and `pod 'CYLDeallocBlockExecutor', '~> 1.4'` | Not on the trunk yet (above). |
| SwiftPM | `.package(url: "https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git", from: "1.0.2")` | The mirror holds the sources only (tag `1.0.1` = master `6894ec44`, `scripts/sync-spm-mirror.sh`): a cold resolve is about 8 MB. `from:` works since 1.0.1 (`from: "1.100.1"` on the tab bar mirror); 1.0.0 named the tab bar mirror by revision, which SwiftPM refuses in a version-resolved package. |

| 中文 | English |
|:---|:---|
| CocoaPods 无法使用 `'~> 1.0'`：trunk 不接受新版本。 | `'~> 1.0'` for CocoaPods is not possible: the trunk takes no new versions. |

## 版本 / Versions

| 版本 | 提交 | CYLTabBarController | SwiftPM 镜像 | CYLDeallocBlockExecutor |
|:--|:--|:--|:--|:--|
| 1.0.0 | `639a2cca`（PR #32 的合并提交） | `543073de` | `CYLTabBarController-Swift` `65c6160c`（修订版本 revision） | `~> 1.4` (1.4.0) |
| 1.0.1 | `6894ec44`（PR #45 的合并提交） | pods：`543073de`；SwiftPM：镜像 `1.100.1`（`d5c62923`） | `CYLTabBarController-Swift` `from: "1.100.1"` | `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"`（经由 tab bar 镜像） |
| 1.0.2 | `52264971`（PR #60 的合并提交） | pods：`543073de`；SwiftPM：镜像 `from: "1.100.1"`（解析为 1.100.2） | `CYLTabBarController-Swift` `from: "1.100.1"` | `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"`（经由 tab bar 镜像） |
| 1.0.3 | `f4b82051`（PR #62 的合并提交） | SwiftPM：镜像 `from: "1.100.2"`（pods：podspec 写的是不带版本的 `s.dependency 'CYLAnimatedItem'`；用 `git show <tag>:CollectionViewClassifyMenu.podspec` 检查） | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0（`993449020c4b`，经 tab bar 镜像解析；`git show <tag>:Package.resolved`） |
| 1.0.4 | `610c3289`（PR #63 的合并提交） | SwiftPM：镜像 `from: "1.100.2"`（pods：podspec 写的是不带版本的 `s.dependency 'CYLAnimatedItem'`；用 `git show <tag>:CollectionViewClassifyMenu.podspec` 检查） | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0（`993449020c4b`，经 tab bar 镜像解析；`git show <tag>:Package.resolved`） |
| 1.0.5 | `1f7751ad`（PR #66 的合并提交） | SwiftPM：镜像 `from: "1.100.2"`（pods：podspec 写的是不带版本的 `s.dependency 'CYLAnimatedItem'`；用 `git show <tag>:CollectionViewClassifyMenu.podspec` 检查） | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0（`993449020c4b`，经 tab bar 镜像解析；`git show <tag>:Package.resolved`） |

| Version | Commit | CYLTabBarController | SwiftPM mirror | CYLDeallocBlockExecutor |
|:--|:--|:--|:--|:--|
| 1.0.0 | `639a2cca` (merge commit of PR #32) | `543073de` | `CYLTabBarController-Swift` `65c6160c` (revision) | `~> 1.4` (1.4.0) |
| 1.0.1 | `6894ec44` (merge commit of PR #45) | pods: `543073de`; SwiftPM: mirror `1.100.1` (`d5c62923`) | `CYLTabBarController-Swift` `from: "1.100.1"` | `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"` (through the tab bar mirror) |
| 1.0.2 | `52264971` (merge commit of PR #60) | pods: `543073de`; SwiftPM: mirror `from: "1.100.1"` (resolves 1.100.2) | `CYLTabBarController-Swift` `from: "1.100.1"` | `CYLDeallocBlockExecutor-Swift` `from: "1.4.0"` (through the tab bar mirror) |
| 1.0.3 | `f4b82051` (merge commit of PR #62) | SwiftPM: mirror `from: "1.100.2"` (pods: the podspec says `s.dependency 'CYLAnimatedItem'` with no version; checked with `git show <tag>:CollectionViewClassifyMenu.podspec`) | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0 (`993449020c4b`, resolved through the tab bar mirror; `git show <tag>:Package.resolved`) |
| 1.0.4 | `610c3289` (merge commit of PR #63) | SwiftPM: mirror `from: "1.100.2"` (pods: the podspec says `s.dependency 'CYLAnimatedItem'` with no version; checked with `git show <tag>:CollectionViewClassifyMenu.podspec`) | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0 (`993449020c4b`, resolved through the tab bar mirror; `git show <tag>:Package.resolved`) |
| 1.0.5 | `1f7751ad` (merge commit of PR #66) | SwiftPM: mirror `from: "1.100.2"` (pods: the podspec says `s.dependency 'CYLAnimatedItem'` with no version; checked with `git show <tag>:CollectionViewClassifyMenu.podspec`) | `CYLTabBarController-Swift` `from: "1.100.2"` | `CYLDeallocBlockExecutor` 1.4.0 (`993449020c4b`, resolved through the tab bar mirror; `git show <tag>:Package.resolved`) |
