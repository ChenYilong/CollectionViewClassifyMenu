#!/bin/sh
# Usage: scripts/spm-build.sh [simulator name or UDID]
#
# [EN] Checks the Swift Package Manager integration on iOS: builds the root Package.swift (the library) for the iOS
#      Simulator, then builds Example-SPM (an app that adds CYLTabBarController and CollectionViewClassifyMenu through
#      SwiftPM only, no CocoaPods) and runs its tests on a simulator. Prints the CYLTabBarController revision SwiftPM
#      resolved. Logs: build/spm-library.log, build/spm-example.log.
# [CN] 检查 iOS 上的 Swift Package Manager 集成：为 iOS 模拟器编译根目录 Package.swift（本库），再编译 Example-SPM
#      （只通过 SwiftPM、不用 CocoaPods 接入 CYLTabBarController 和 CollectionViewClassifyMenu 的 App）并在模拟器上运行其
#      测试。输出 SwiftPM 解析到的 CYLTabBarController 版本。日志：build/spm-library.log、build/spm-example.log。
set -eu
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
    echo "$1: resolved CYLTabBarController $(grep -i -A8 'cyltabbarcontroller.git' "$RESOLVED" | grep -m1 '"revision"' | tr -d ' ",' | cut -d: -f2)"
  else
    echo "$1: no Package.resolved found"
  fi
  if [ "$2" -ne 0 ]; then
    echo "$1: xcodebuild failed ($2)"
    grep -nE "(error|fatal error):|Test Case .* failed" "$ROOT/build/spm-$1.log" | sort -u | head -n 60 || true
    tail -n 40 "$ROOT/build/spm-$1.log"
    exit "$2"
  fi
  echo "$1: succeeded, $(grep -cE ': warning: ' "$ROOT/build/spm-$1.log" || true) warning lines"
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
