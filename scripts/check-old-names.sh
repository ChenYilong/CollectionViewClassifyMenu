#!/usr/bin/env bash
# [EN] Fails when a dependency manifest names an old package name of CYLTabBarController's modules (renamed in 1.101.x):
#      flutter_cyltabbar, react-native-cyltabbar (as a dependency key), cyltabbarcontroller-animateditem. Comment lines are
#      skipped; upstream folder paths such as CrossPlatform/react-native-cyltabbar are not dependency names.
# [CN] 依赖清单里出现 CYLTabBarController 模块的旧包名时失败。忽略注释行；上游目录路径不算依赖名。
set -euo pipefail
cd "$(dirname "$0")/.."
OLD='(flutter_cyltabbar["'\'':]|["'\'']:?react-native-cyltabbar["'\'']|:cyltabbarcontroller-animateditem[:"'\''])'
hits=$(git ls-files -- '*package.json' '*pubspec.yaml' '*.gradle' '*.gradle.kts' '*Podfile' '*Package.swift' '*.podspec' \
  | while IFS= read -r file; do
      grep -nE "$OLD" "$file" | grep -vE '^[0-9]+:[[:space:]]*(//|#|\*)' | sed "s|^|$file:|" || true
    done)
if [[ -n "$hits" ]]; then
  echo "error: old package names in dependency manifests:" >&2
  echo "$hits" >&2
  exit 1
fi
echo "OK: no old package names in dependency manifests."
