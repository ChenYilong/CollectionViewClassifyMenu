#!/usr/bin/env bash
# [EN] check-old-names.sh on a scratch repository: an old dependency name fails, a comment and an upstream path pass.
# [CN] 在临时仓库中测试 check-old-names.sh：旧依赖名失败，注释与上游目录路径通过。
set -euo pipefail
SCRIPT="$(cd "$(dirname "$0")" && pwd)/check-old-names.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/scripts"
cp "$SCRIPT" "$WORK/scripts/"
git -C "$WORK" init -q

printf '%s\n' '// was react-native-cyltabbar' '{ "a": "link:CrossPlatform/react-native-cyltabbar" }' > "$WORK/package.json"
git -C "$WORK" add -A
bash "$WORK/scripts/check-old-names.sh" >/dev/null || { echo "FAIL: a comment or a path was reported" >&2; exit 1; }

printf '%s\n' 'dependencies:' '  flutter_cyltabbar: ^1.0.0' > "$WORK/pubspec.yaml"
git -C "$WORK" add -A
if bash "$WORK/scripts/check-old-names.sh" >/dev/null 2>&1; then echo "FAIL: an old name passed" >&2; exit 1; fi
git -C "$WORK" rm -qf pubspec.yaml
for line in "pod 'flutter_cyltabbar'" "s.dependency 'react-native-cyltabbar'" "implementation project(':react-native-cyltabbar')" "implementation project(':cyltabbarcontroller-animateditem')"; do
  printf '%s\n' "$line" > "$WORK/Podfile"
  git -C "$WORK" add -A
  if bash "$WORK/scripts/check-old-names.sh" >/dev/null 2>&1; then echo "FAIL: a single-quoted old name passed: $line" >&2; exit 1; fi
done
echo "OK"
