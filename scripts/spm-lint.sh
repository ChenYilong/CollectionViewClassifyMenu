#!/bin/sh
# Usage: scripts/spm-lint.sh
#
# [EN] The Swift Package Manager counterpart of `pod lib lint` (CI keeps no CocoaPods command: docs/instructions/examples.md).
#      `pod lib lint` checked that the spec is valid, that its files exist and that the library builds for the device and the
#      simulator; this script checks the same for Package.swift, from a copy that holds only the package (the demo app's
#      CollectionViewClassifyMenu.xcodeproj in the repository root would otherwise be opened instead):
#        1. the manifest parses (`swift package dump-package`), names the product CollectionViewClassifyMenu and iOS 15;
#        2. every resource and excluded path it names exists, and the license is among the resources;
#        3. it resolves (`swift package resolve`, the CYLTabBarController-Swift mirror by version);
#        4. it builds for `generic/platform=iOS` (device) and `generic/platform=iOS Simulator` with explicit modules
#           (SWIFT_ENABLE_EXPLICIT_MODULES=YES): a module imported without a declared dependency fails here instead of building by
#           chance in one build order (the CYLUtilsObjC race of CYLTabBarController-Swift 1.100.1 was such an undeclared import).
#      Logs: build/spm-lint-*.log.
# [CN] `pod lib lint` 在 Swift Package Manager 下的对应物（CI 不保留任何 CocoaPods 命令：docs/instructions/examples.md）。
#      `pod lib lint` 检查 spec 有效、文件存在、库能为真机与模拟器编译；本脚本对 Package.swift 检查同样的内容，使用只含本包的副本
#      （否则会打开仓库根目录中演示 App 的 CollectionViewClassifyMenu.xcodeproj）：
#        1. manifest 能解析（`swift package dump-package`），product 为 CollectionViewClassifyMenu，平台 iOS 15；
#        2. 它列出的每个资源与 exclude 路径都存在，许可证在资源中；
#        3. 能解析依赖（`swift package resolve`，按版本依赖 CYLTabBarController-Swift 镜像）；
#        4. 以显式模块（SWIFT_ENABLE_EXPLICIT_MODULES=YES）为 `generic/platform=iOS`（真机）与 `generic/platform=iOS Simulator` 编译：
#           未声明依赖就导入的模块在这里失败，而不是在某种编译顺序下碰巧通过（CYLTabBarController-Swift 1.100.1 的 CYLUtilsObjC 竞态
#           就是这样的未声明导入）。
#      日志：build/spm-lint-*.log。
set -eu
cd "$(dirname "$0")/.."
ROOT="$PWD"
mkdir -p build
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-lint.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$WORK/package"
cp Package.swift "$WORK/package/"
cp -R CollectionViewClassifyMenu "$WORK/package/"
cd "$WORK/package"

echo "1. manifest"
swift package dump-package > "$ROOT/build/spm-lint-manifest.json"
python3 - "$ROOT/build/spm-lint-manifest.json" <<'PY'
import json, os, sys
m = json.load(open(sys.argv[1]))
errors = []
products = [p["name"] for p in m.get("products", [])]
if "CollectionViewClassifyMenu" not in products:
    errors.append(f"no product CollectionViewClassifyMenu (products: {products})")
ios = [p.get("version") for p in m.get("platforms", []) if p.get("platformName") == "ios"]
if ios != ["15.0"]:
    errors.append(f"iOS platform is {ios}, expected 15.0")
license_found = False
for t in m.get("targets", []):
    base = t.get("path") or os.path.join("Sources", t["name"])
    for r in t.get("resources", []):
        path = os.path.join(base, r["path"])
        if not os.path.exists(path):
            errors.append(f"{t['name']}: resource {r['path']} does not exist")
        if "License" in r["path"] or "LICENSE" in r["path"]:
            license_found = license_found or os.path.exists(path)
    for e in t.get("exclude", []):
        if not os.path.exists(os.path.join(base, e)):
            errors.append(f"{t['name']}: excluded path {e} does not exist")
# [EN] The podspec's `s.swift_version = '5.9'`: the package keeps the Swift 5 language mode.
# [CN] 对应 podspec 的 `s.swift_version = '5.9'`：包保持 Swift 5 语言模式。
modes = m.get("swiftLanguageModes") or m.get("swiftLanguageVersions") or []
if not modes or "5" not in json.dumps(modes):
    errors.append(f"swiftLanguageModes is {modes}, expected [.v5]")
if not license_found:
    errors.append("the license is not among the resources (AGENTS.md: license in every published package)")
for e in errors:
    print("error:", e)
if errors:
    sys.exit(1)
print("manifest ok: product, iOS 15.0, Swift 5 mode, resources, excludes, license")
PY

echo "2. resolve"
swift package resolve > "$ROOT/build/spm-lint-resolve.log" 2>&1 || { tail -n 40 "$ROOT/build/spm-lint-resolve.log"; exit 1; }
grep -i -A6 'cyltabbarcontroller-swift' Package.resolved | grep -E '"(version|revision)"' | tr -d ' ",' || true

for destination in "generic/platform=iOS" "generic/platform=iOS Simulator"; do
  name=$(printf '%s' "$destination" | sed 's/.*=//; s/ /-/g')
  echo "3. build for $destination (explicit modules)"
  if ! xcodebuild build \
      -scheme CollectionViewClassifyMenu \
      -destination "$destination" \
      -derivedDataPath "$WORK/dd" \
      CODE_SIGNING_ALLOWED=NO \
      SWIFT_ENABLE_EXPLICIT_MODULES=YES \
      COMPILER_INDEX_STORE_ENABLE=NO > "$ROOT/build/spm-lint-$name.log" 2>&1; then
    grep -nE "(error|fatal error):" "$ROOT/build/spm-lint-$name.log" | sort -u | head -n 60 || true
    tail -n 40 "$ROOT/build/spm-lint-$name.log"
    exit 1
  fi
  echo "   ok, $(grep -cE ': warning: ' "$ROOT/build/spm-lint-$name.log" || true) warning lines"
done
echo "SwiftPM lint passed"
