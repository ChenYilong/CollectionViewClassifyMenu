#!/bin/sh
# Usage: scripts/cyl-tabbar-latest-commit.sh [--check]
#
# [EN] Prints the newest release tag of CYLTabBarController: "<tag> <commit>". This project depends on that release
#      (owner, 2026-12-06): `:tag` in the CocoaPods Podfiles and the Flutter `ref:`, the tag's commit where a commit is
#      needed. --check exits 1 when a Podfile or the Flutter example names another release.
# [CN] 输出 CYLTabBarController 最新的版本 tag："<tag> <commit>"。本项目依赖该版本（owner，2026-12-06）：CocoaPods 的 Podfile 用
#      `:tag`，Flutter 用 `ref:`，需要提交号的地方用该 tag 的提交。--check：Podfile 或 Flutter 示例不是该版本时退出码为 1。
set -eu
REPO="${CYL_TAB_BAR_REPO:-https://github.com/ChenYilong/CYLTabBarController.git}"
cd "$(dirname "$0")/.."
ROOT="$PWD"
REFS=$(git -c http.version=HTTP/1.1 ls-remote --tags "$REPO")
TAG=$(printf '%s\n' "$REFS" | sed -n 's#.*refs/tags/\([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$#\1#p' |
  sort -t. -k1,1n -k2,2n -k3,3n | tail -1)
# [EN] An annotated tag lists its commit as "<tag>^{}". [CN] 附注 tag 的提交在 "<tag>^{}" 一行。
SHA=$(printf '%s\n' "$REFS" | awk -v t="refs/tags/$TAG" '$2 == t "^{}" { c = $1 } $2 == t { o = $1 } END { print c ? c : o }')
echo "$TAG $SHA"

if [ "${1:-}" = "--check" ]; then
  STATUS=0
  for PODFILE in "$ROOT"/Example/Podfile "$ROOT"/flutter/cyl_tag_list/example/ios/Podfile; do
    [ -f "$PODFILE" ] || continue
    if ! grep -q ":tag => '$TAG'" "$PODFILE"; then
      echo "warning: ${PODFILE#"$ROOT"/} does not use CYLTabBarController $TAG"
      STATUS=1
    fi
  done
  # The React Native iOS example uses Swift Package Manager (its Podfile is a marker with no pods): the tab bar mirror's
  # version is in its traits package.
  RN_TRAITS="$ROOT/react-native/react-native-cyl-tag-list/example/ios/CYLTabBarTraits/Package.swift"
  if [ -f "$RN_TRAITS" ] && ! grep -q "from: \"$TAG\"" "$RN_TRAITS"; then
    echo "warning: ${RN_TRAITS#"$ROOT"/} does not use CYLTabBarController-Swift $TAG"
    STATUS=1
  fi
  PUBSPEC="$ROOT/flutter/cyl_tag_list/example/pubspec.yaml"
  if [ -f "$PUBSPEC" ] && ! grep -q "ref: '$TAG'" "$PUBSPEC"; then
    echo "warning: ${PUBSPEC#"$ROOT"/} does not use cyl_tab_bar_controller $TAG"
    STATUS=1
  fi
  # The Android Maven version of the tab bar modules is the same release.
  grep -q "cyl-animated-item:$TAG\")" "$ROOT/android/merged/library/build.gradle.kts" || {
    echo "warning: android/merged/library/build.gradle.kts does not use cyl-animated-item $TAG"
    STATUS=1
  }
  grep -q "^cylAndroidVersion=$TAG\$" "$ROOT/react-native/react-native-cyl-tag-list/example/android/gradle.properties" || {
    echo "warning: react-native/react-native-cyl-tag-list/example/android/gradle.properties does not use $TAG"
    STATUS=1
  }
  grep -q "^cylAndroidVersion=$TAG\$" "$ROOT/flutter/cyl_tag_list/example/android/gradle.properties" || {
    echo "warning: flutter/cyl_tag_list/example/android/gradle.properties does not use $TAG"
    STATUS=1
  }
  # The HarmonyOS modules are copied from the same release (scripts/sync-harmony-vendored.sh).
  grep -q "^$TAG $SHA\$" "$ROOT/harmony/cyltabbar.pin" || {
    echo "warning: harmony/cyltabbar.pin does not pin $TAG $SHA"
    STATUS=1
  }
  exit "$STATUS"
fi
