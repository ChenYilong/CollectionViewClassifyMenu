#!/bin/sh
# Usage: scripts/spm-build.sh [simulator name or UDID]
#
# [EN] Checks the Swift Package Manager integration on iOS: builds the root Package.swift (the library) for the iOS
#      Simulator, then builds Example-SPM (an app that adds CYLTabBarController and CollectionViewClassifyMenu through
#      SwiftPM only, no CocoaPods) and runs its tests on a simulator. Prints the CYLTabBarController revision SwiftPM
#      resolved, and after each step the size of the cloned-packages folder (`repositories/` and `checkouts/`, `du -sk`,
#      cold cache: a new folder per step). The script fails when the library step's `repositories/` is larger than
#      REPOSITORIES_LIMIT_KB (60000 KB = 60 MB): that is what a consumer of this library downloads once, about 43 MB
#      today (the CYLTabBarController-Swift source mirror 2.7 MB + CYLDeallocBlockExecutor 40 MB). Going over it means a
#      heavy dependency came back (the full CYLTabBarController repository is about 291 MB, a Lottie / Rive package
#      too), which is the problem docs/swift-package-manager.md exists to prevent. Logs: build/spm-library.log,
#      build/spm-example.log.
# [CN] 检查 iOS 上的 Swift Package Manager 集成：为 iOS 模拟器编译根目录 Package.swift（本库），再编译 Example-SPM
#      （只通过 SwiftPM、不用 CocoaPods 接入 CYLTabBarController 和 CollectionViewClassifyMenu 的 App）并在模拟器上运行其
#      测试。输出 SwiftPM 解析到的 CYLTabBarController 版本，并在每一步之后输出 cloned-packages 目录
#      （`repositories/` 与 `checkouts/`，`du -sk`，冷缓存：每一步一个新目录）的大小。库这一步的 `repositories/` 大于
#      REPOSITORIES_LIMIT_KB（60000 KB = 60 MB）时脚本失败：这是只使用本库的使用方一次下载的量，目前约 43 MB
#      （CYLTabBarController-Swift 源码镜像 2.7 MB + CYLDeallocBlockExecutor 40 MB）。超过说明某个重依赖回来了
#      （完整的 CYLTabBarController 仓库约 291 MB，Lottie / Rive 包同理），这正是 docs/swift-package-manager.md 要避免的问题。
#      日志：build/spm-library.log、build/spm-example.log。
set -eu
REPOSITORIES_LIMIT_KB=60000
cd "$(dirname "$0")/.."
ROOT="$PWD"
mkdir -p build
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

# Usage: report <name> <status>
report() {
  # [EN] SwiftPM writes Package.resolved next to the package or inside the Xcode project, not in the derived data;
  #      the consumer folder comes first because it exists only during the last step.
  # [CN] SwiftPM 把 Package.resolved 写在包旁边或 Xcode 工程内部，而不是 derived data 中；
  #      使用方目录排在最前，因为它只在最后一步存在。
  RESOLVED=$(find "$WORK/consumer" "$WORK/package" "$ROOT/Example-SPM" "$ROOT/Example/CYLMenuExampleDependencies" "$WORK/$1-dd" "$WORK/$1-packages" -name Package.resolved 2>/dev/null | head -n 1)
  if [ -n "$RESOLVED" ]; then
    echo "$1: resolved CYLTabBarController-Swift $(grep -i -A8 'cyltabbarcontroller-swift.git' "$RESOLVED" | grep -m1 '"revision"' | tr -d ' ",' | cut -d: -f2)"
  else
    echo "$1: no Package.resolved found"
  fi
  # [EN] Sizes of the step's cloned-packages folder, in KB (a missing folder counts as 0).
  # [CN] 本步 cloned-packages 目录的大小（KB，目录不存在按 0 计）。
  REPOSITORIES_KB=$(du -sk "$WORK/$1-packages/repositories" 2>/dev/null | cut -f1 || true)
  CHECKOUTS_KB=$(du -sk "$WORK/$1-packages/checkouts" 2>/dev/null | cut -f1 || true)
  REPOSITORIES_KB=${REPOSITORIES_KB:-0}
  CHECKOUTS_KB=${CHECKOUTS_KB:-0}
  echo "$1: repositories/ ${REPOSITORIES_KB} KB, checkouts/ ${CHECKOUTS_KB} KB"
  if [ "$2" -ne 0 ]; then
    echo "$1: xcodebuild failed ($2)"
    grep -nE "(error|fatal error):|Test Case .* failed" "$ROOT/build/spm-$1.log" | sort -u | head -n 60 || true
    tail -n 40 "$ROOT/build/spm-$1.log"
    exit "$2"
  fi
  echo "$1: succeeded, $(grep -cE ': warning: ' "$ROOT/build/spm-$1.log" || true) warning lines"
  # [EN] The library and Example-SPM (its tab bar comes through CYLSPMExampleDependencies with `traits: []`) share the
  #      limit; the consumer step also downloads this repository itself, so it is printed only.
  # [CN] 库与 Example-SPM（其 TabBar 经 CYLSPMExampleDependencies 以 `traits: []` 引入）使用同一上限；consumer 步骤还会下载
  #      本仓库本身，因此只输出不断言。
  if { [ "$1" = library ] || [ "$1" = example ]; } && [ "$REPOSITORIES_KB" -gt "$REPOSITORIES_LIMIT_KB" ]; then
    echo "$1: repositories/ is ${REPOSITORIES_KB} KB, above the limit of ${REPOSITORIES_LIMIT_KB} KB"
    du -sk "$WORK/$1-packages/repositories"/*
    exit 1
  fi
}

# [EN] Usage: run_step <name> <directory> <xcodebuild arguments...>. Runs xcodebuild in <directory>, log in build/spm-<name>.log,
#      status in STATUS. CYLTabBarController-Swift 1.100.1 declares no dependencies for its CYLAnimatedItemSwift target, which
#      imports CYLUtilsKit (and through it the CYLUtilsObjC module): when xcodebuild compiles it first, it stops with "Unable to
#      resolve module dependency: 'CYLUtilsObjC'", and the next run of the same sources passes (a package race, not an error of
#      this repository: the same commit passes on master). Only that error is built once more, from the same derived data;
#      every other failure fails at once. The first log stays in build/spm-<name>.first.log.
# [CN] 用法：run_step <名称> <目录> <xcodebuild 参数…>。在 <目录> 运行 xcodebuild，日志在 build/spm-<名称>.log，退出码在 STATUS。
#      CYLTabBarController-Swift 1.100.1 没有为其 CYLAnimatedItemSwift target 声明依赖，而它会导入 CYLUtilsKit（并经它导入
#      CYLUtilsObjC 模块）：xcodebuild 先编译它时会以 "Unable to resolve module dependency: 'CYLUtilsObjC'" 停止，同样的源码
#      再编译一次即通过（这是该包的竞态，不是本仓库的错误：同一提交在 master 上通过）。只有这一个错误会再编译一次（沿用
#      同一 derived data），其他任何失败立即失败。第一次的日志保存在 build/spm-<名称>.first.log。
run_step() {
  STEP_NAME=$1
  STEP_DIR=$2
  shift 2
  STEP_ATTEMPT=1
  while :; do
    set +e
    (cd "$STEP_DIR" && xcodebuild "$@") > "build/spm-$STEP_NAME.log" 2>&1
    STATUS=$?
    set -e
    if [ "$STATUS" -ne 0 ] && [ "$STEP_ATTEMPT" -eq 1 ] \
      && grep -qi "unable to resolve module dependency: 'CYLUtilsObjC'" "build/spm-$STEP_NAME.log"; then
      echo "$STEP_NAME: CYLAnimatedItemSwift was compiled before CYLUtilsObjC (a race of CYLTabBarController-Swift), building once more"
      cp "build/spm-$STEP_NAME.log" "build/spm-$STEP_NAME.first.log"
      STEP_ATTEMPT=2
      continue
    fi
    break
  done
}

# [EN] The repository root also holds the demo app's CollectionViewClassifyMenu.xcodeproj (CocoaPods), which xcodebuild
#      would open instead of Package.swift; build the package from a copy that holds only Package.swift and its sources.
# [CN] 仓库根目录还有演示 App 的 CollectionViewClassifyMenu.xcodeproj（CocoaPods），xcodebuild 会优先打开它而非 Package.swift；
#      因此从只含 Package.swift 及其源码的副本编译本包。
mkdir -p "$WORK/package"
cp Package.swift "$WORK/package/"
cp -R CollectionViewClassifyMenu "$WORK/package/"
run_step library "$WORK/package" build \
  -scheme CollectionViewClassifyMenu \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$WORK/library-dd" \
  -clonedSourcePackagesDirPath "$WORK/library-packages" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO
report library "$STATUS"

DEVICE_ID=$(scripts/simulator-id.sh "${1:-}")
run_step example Example-SPM test \
  -project CYLSPMExample.xcodeproj \
  -scheme CYLSPMExample \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$WORK/example-dd" \
  -clonedSourcePackagesDirPath "$WORK/example-packages" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO
report example "$STATUS"
grep -E "Executed [0-9]+ tests?" build/spm-example.log | tail -n 1 || true

# [EN] Example/CYLMenuExampleDependencies (the Example app's SwiftPM dependencies, prepared for its move from CocoaPods) builds
#      for the iOS Simulator, and CYLSearchViewController-Swift's dependency on the mirror CollectionViewClassifyMenu-Swift is
#      replaced by this checkout through `.example-packages/CollectionViewClassifyMenu-Swift` (a symbolic link to the repository
#      root): the step fails when SwiftPM cloned the remote mirror anyway. Log: build/spm-override.log.
# [CN] Example/CYLMenuExampleDependencies（Example App 的 SwiftPM 依赖，为其迁出 CocoaPods 而准备）为 iOS 模拟器编译，且
#      CYLSearchViewController-Swift 对镜像 CollectionViewClassifyMenu-Swift 的依赖被本 checkout 替换（经
#      `.example-packages/CollectionViewClassifyMenu-Swift`，指向仓库根目录的符号链接）：SwiftPM 仍克隆了远程镜像时本步失败。
#      日志：build/spm-override.log。
run_step override Example/CYLMenuExampleDependencies build \
  -scheme CYLMenuExampleKit \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$WORK/override-dd" \
  -clonedSourcePackagesDirPath "$WORK/override-packages" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO
report override "$STATUS"
if [ -n "$(find "$WORK/override-packages/checkouts" -mindepth 1 -maxdepth 1 -iname 'collectionviewclassifymenu-swift' 2>/dev/null)" ]; then
  echo "override: SwiftPM cloned the remote CollectionViewClassifyMenu-Swift; the local package did not replace it"
  ls "$WORK/override-packages/checkouts"
  exit 1
fi
echo "override: CollectionViewClassifyMenu comes from this checkout (no remote mirror clone)"

# [EN] A remote-URL consumer: a fresh package that depends on this repository by URL and revision, as an app developer
#      would add it, builds for the iOS Simulator. The revision must be pushed: CI passes the pushed commit in
#      CYL_SPM_CONSUMER_REVISION (a pull request's head, not its merge commit); locally it defaults to HEAD, and
#      CYL_SPM_CONSUMER_REVISION=skip skips the step (an unpushed HEAD). Log: build/spm-consumer.log.
# [CN] 远程 URL 使用方：一个新包按 URL 与版本依赖本仓库（与 App 开发者接入方式相同），为 iOS 模拟器编译。该版本必须已推送：
#      CI 通过 CYL_SPM_CONSUMER_REVISION 传入已推送的提交（拉取请求的 head，而非合并提交）；本地默认 HEAD，
#      CYL_SPM_CONSUMER_REVISION=skip 跳过本步（HEAD 未推送时）。日志：build/spm-consumer.log。
CONSUMER_URL=${CYL_SPM_CONSUMER_URL:-https://github.com/ChenYilong/CollectionViewClassifyMenu.git}
CONSUMER_REVISION=${CYL_SPM_CONSUMER_REVISION:-$(git rev-parse HEAD)}
if [ "$CONSUMER_REVISION" = skip ]; then
  echo "consumer: skipped"
  exit 0
fi
mkdir -p "$WORK/consumer/Sources/CYLSPMConsumer"
cat > "$WORK/consumer/Package.swift" <<EOF
// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "CYLSPMConsumer",
    platforms: [.iOS(.v15)],
    products: [.library(name: "CYLSPMConsumer", targets: ["CYLSPMConsumer"])],
    dependencies: [
        .package(url: "$CONSUMER_URL", revision: "$CONSUMER_REVISION")
    ],
    targets: [
        .target(name: "CYLSPMConsumer", dependencies: [
            .product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu")
        ])
    ],
    swiftLanguageModes: [.v5]
)
EOF
cat > "$WORK/consumer/Sources/CYLSPMConsumer/CYLSPMConsumer.swift" <<'EOF'
import UIKit
import CollectionViewClassifyMenu

/** A filter panel and a localized core string, read through the package. */
@MainActor public func cylSPMConsumerMakeFilterPanel() -> UIViewController {
    _ = CYLMenuLocalizedString("CYLFilterConfirm")
    return CYLFilterBaseController()
}
EOF
echo "consumer: $CONSUMER_URL at $CONSUMER_REVISION"
run_step consumer "$WORK/consumer" build \
  -scheme CYLSPMConsumer \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$WORK/consumer-dd" \
  -clonedSourcePackagesDirPath "$WORK/consumer-packages" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO
report consumer "$STATUS"
