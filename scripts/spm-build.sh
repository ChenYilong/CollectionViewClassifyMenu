#!/bin/sh
# Usage: scripts/spm-build.sh
#
# [EN] Builds the Swift Package Manager integration for the iOS Simulator: the root Package.swift (the library) and
#      Example-SPM (a package that depends on it by path and uses its public API). Prints the CYLTabBarController
#      revision SwiftPM resolved. Logs: build/spm-library.log, build/spm-example.log.
# [CN] 为 iOS 模拟器编译 Swift Package Manager 集成：根目录 Package.swift（本库）和 Example-SPM（以路径依赖本库并使用其
#      公开 API 的包），并输出 SwiftPM 解析到的 CYLTabBarController 版本。日志：build/spm-library.log、build/spm-example.log。
set -eu
cd "$(dirname "$0")/.."
ROOT="$PWD"
mkdir -p build
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

spm_build() {
  NAME=$1 DIR=$2 SCHEME=$3
  set +e
  (cd "$DIR" && xcodebuild build \
    -scheme "$SCHEME" \
    -destination 'generic/platform=iOS Simulator' \
    -derivedDataPath "$WORK/$NAME-dd" \
    -clonedSourcePackagesDirPath "$WORK/$NAME-packages" \
    CODE_SIGNING_ALLOWED=NO \
    COMPILER_INDEX_STORE_ENABLE=NO) > "$ROOT/build/spm-$NAME.log" 2>&1
  STATUS=$?
  set -e
  RESOLVED=$(find "$WORK/$NAME-packages" "$DIR" -name Package.resolved 2>/dev/null | head -n 1)
  if [ -n "$RESOLVED" ]; then
    echo "$NAME: resolved CYLTabBarController $(grep -A6 -i '"cyltabbarcontroller"' "$RESOLVED" | grep -m1 '"revision"' | tr -d ' ",' | cut -d: -f2)"
  fi
  if [ "$STATUS" -ne 0 ]; then
    echo "$NAME: xcodebuild failed ($STATUS)"
    grep -nE "(error|fatal error):" "$ROOT/build/spm-$NAME.log" | sort -u | head -n 60 || true
    tail -n 40 "$ROOT/build/spm-$NAME.log"
    exit "$STATUS"
  fi
  echo "$NAME: build succeeded, $(grep -cE ': warning: ' "$ROOT/build/spm-$NAME.log" || true) warning lines"
}

spm_build library "$ROOT" CollectionViewClassifyMenu
spm_build example "$ROOT/Example-SPM" CYLSPMExample
