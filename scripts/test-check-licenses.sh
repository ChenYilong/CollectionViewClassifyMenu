#!/usr/bin/env bash
# Usage: scripts/test-check-licenses.sh
#
# [EN] Tests scripts/check-licenses.sh on a scratch copy of the tracked files: it passes on the repository, and it fails when
#      the Apache-2.0 text is missing, is not the Apache text, or when the NOTICE stops crediting an upstream project.
# [CN] 在受版本控制文件的临时副本上测试 scripts/check-licenses.sh：仓库本身通过；缺少 Apache-2.0 文本、文本不是 Apache、
#      或 NOTICE 不再署名上游项目时失败。
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
git ls-files -z | tar --null -T - -cf - | tar -xf - -C "$WORK"

APACHE=android/merged/library/src/main/resources/META-INF/classifymenu/LICENSE-APACHE-2.0
NOTICE=android/merged/library/src/main/resources/META-INF/classifymenu/NOTICE
failures=0
expect() { # expect <pass|fail> <name> <script dir>
  if (cd "$3" && bash scripts/check-licenses.sh >/dev/null 2>&1); then got=pass; else got=fail; fi
  if [ "$got" = "$1" ]; then echo "ok: $2"; else echo "FAIL: $2 (expected $1, got $got)"; failures=$((failures + 1)); fi
}

expect pass "the repository passes" "$WORK"
cp "$WORK/$APACHE" "$WORK/apache.bak"
rm "$WORK/$APACHE"
expect fail "a missing Apache text fails" "$WORK"
echo "not a license" > "$WORK/$APACHE"
expect fail "a file that is not the Apache text fails" "$WORK"
cp "$WORK/apache.bak" "$WORK/$APACHE"
cp "$WORK/$NOTICE" "$WORK/notice.bak"
sed 's/android-tagview/removed-upstream/g' "$WORK/notice.bak" > "$WORK/$NOTICE"
expect fail "a NOTICE that drops android-tagview fails" "$WORK"
cp "$WORK/notice.bak" "$WORK/$NOTICE"
expect pass "restored, it passes again" "$WORK"
: "$ROOT"
[ "$failures" -eq 0 ]
