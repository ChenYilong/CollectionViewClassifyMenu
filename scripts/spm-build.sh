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
  # [EN] SwiftPM writes Package.resolved next to the package or inside the Xcode project, not in the derived data.
  # [CN] SwiftPM 把 Package.resolved 写在包旁边或 Xcode 工程内部，而不是 derived data 中。
  RESOLVED=$(find "$WORK/package" "$ROOT/Example-SPM" "$WORK/$1-dd" "$WORK/$1-packages" -name Package.resolved 2>/dev/null | head -n 1)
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
  if [ "$1" = library ] && [ "$REPOSITORIES_KB" -gt "$REPOSITORIES_LIMIT_KB" ]; then
    echo "library: repositories/ is ${REPOSITORIES_KB} KB, above the limit of ${REPOSITORIES_LIMIT_KB} KB"
    du -sk "$WORK/library-packages/repositories"/*
    exit 1
  fi
}

# [EN] The repository root also holds the demo app's CollectionViewClassifyMenu.xcodeproj (CocoaPods), which xcodebuild
#      would open instead of Package.swift; build the package from a copy that holds only Package.swift and its sources.
# [CN] 仓库根目录还有演示 App 的 CollectionViewClassifyMenu.xcodeproj（CocoaPods），xcodebuild 会优先打开它而非 Package.swift；
#      因此从只含 Package.swift 及其源码的副本编译本包。
mkdir -p "$WORK/package"
cp Package.swift "$WORK/package/"
cp -R CollectionViewClassifyMenu "$WORK/package/"
set +e
(cd "$WORK/package" && xcodebuild build \
  -scheme CollectionViewClassifyMenu \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$WORK/library-dd" \
  -clonedSourcePackagesDirPath "$WORK/library-packages" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO) > build/spm-library.log 2>&1
STATUS=$?
set -e
report library "$STATUS"

DEVICE_ID=$(scripts/simulator-id.sh "${1:-}")
set +e
(cd Example-SPM && xcodebuild test \
  -project CYLSPMExample.xcodeproj \
  -scheme CYLSPMExample \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$WORK/example-dd" \
  -clonedSourcePackagesDirPath "$WORK/example-packages" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO) > build/spm-example.log 2>&1
STATUS=$?
set -e
report example "$STATUS"
grep -E "Executed [0-9]+ tests?" build/spm-example.log | tail -n 1 || true
