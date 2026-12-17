#!/usr/bin/env bash
# Usage: scripts/test-check-licenses.sh
#
# [EN] Shows that scripts/check-licenses.sh passes on this tree and fails (exit 1) when a licence it guards is broken: each case
#      copies the tracked files into a scratch folder, breaks one thing and expects exit 1.
# [CN] 证明 scripts/check-licenses.sh 在当前代码上通过，并在它守护的许可证被破坏时失败（退出码 1）：每个用例把受跟踪文件复制到临时目录，
#      破坏一处，期望退出码 1。
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
failures=0

bash scripts/check-licenses.sh >/dev/null || { echo "FAIL: check-licenses.sh fails on the tree"; exit 1; }
echo "ok: passes on the tree"

NOTICE_DIR=android/merged/library/src/main/resources/META-INF/classifymenu
expect_failure() {
  local name="$1" change="$2" copy="$WORK/$1"
  mkdir -p "$copy"
  git -C "$ROOT" ls-files -z | (cd "$ROOT" && xargs -0 cp --parents -t "$copy" 2>/dev/null) || true
  (cd "$copy" && eval "$change")
  if (cd "$copy" && bash scripts/check-licenses.sh >/dev/null 2>&1); then
    echo "FAIL: $name: check-licenses.sh passed"
    failures=$((failures + 1))
  else
    echo "ok: $name: exit 1"
  fi
}
expect_failure apache-missing "rm $NOTICE_DIR/LICENSE-APACHE-2.0"
expect_failure apache-not-apache "echo placeholder > $NOTICE_DIR/LICENSE-APACHE-2.0"
expect_failure notice-drops-credit "sed -i 's/android-tagview/removed/' $NOTICE_DIR/NOTICE"
expect_failure tagviewgroup-not-recorded "sed -i 's/TagViewGroup/Removed/g' CollectionViewClassifyMenu/Resources/License/THIRD-PARTY-NOTICES.md"
expect_failure mit-differs "echo changed >> flutter/cyl_tag_list/LICENSE"

[[ "$failures" -eq 0 ]] || exit 1
echo "OK: check-licenses.sh fails when it should"
