#!/bin/sh
# Usage: scripts/swift-api-check.sh [--baseline]
#
# Checks that the Swift migration of the core (docs/Swift-Migration.md) keeps the Swift API that callers see:
# builds the CollectionViewClassifyMenu package (Swift Package Manager, clean derived data), dumps its Swift API with
# swift-api-digester and compares it with scripts/swift-api-baseline.json (the API of the Objective-C core), then checks that
# every Objective-C name of the baseline is in the generated CollectionViewClassifyMenu-Swift.h.
#   --baseline   writes the dump as the new baseline instead of comparing.
# Prints the API breakages (removed or renamed declarations, changed types) and exits 1 when there are any.
set -eu
cd "$(dirname "$0")/.."
ROOT="$PWD"
MODE="${1:-check}"
WORK=$(mktemp -d "${TMPDIR:-/tmp}/cyl-swift-api.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
LOG="$ROOT/build/swift-api-check.log"
mkdir -p build

# [EN] The core is all Swift and the Example uses Swift Package Manager (2026-12-09): the package itself is built, and only the
#      declarations written in Swift are dumped. [CN] 核心已全部为 Swift，Example 使用 SwiftPM（2026-12-09）：直接编译本包，只导出 Swift 声明。
xcodebuild build -scheme CollectionViewClassifyMenu -destination "generic/platform=iOS Simulator" -configuration Debug \
  -derivedDataPath "$WORK/dd" ${CYL_SPM_PACKAGES:+-clonedSourcePackagesDirPath "$CYL_SPM_PACKAGES"} CODE_SIGNING_ALLOWED=NO > "$LOG" 2>&1 || {
  echo "error: the package did not build; see $LOG" >&2
  grep -E "error:" "$LOG" | sort -u | head -n 40 >&2
  exit 2
}
PRODUCTS="$WORK/dd/Build/Products/Debug-iphonesimulator"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
SWIFT_HEADER=$(find "$WORK/dd/Build/Intermediates.noindex" -name "CollectionViewClassifyMenu-Swift.h" | head -n 1)
FRAMEWORK="$WORK/header"
mkdir -p "$FRAMEWORK/Headers"
if [ -z "$SWIFT_HEADER" ]; then
    echo "error: CollectionViewClassifyMenu-Swift.h was not generated; the Objective-C name check cannot run." >&2
    exit 2
fi
cp "$SWIFT_HEADER" "$FRAMEWORK/Headers/"
printf '{"ABIRoot":{"kind":"Root","name":"TopLevel","printedName":"TopLevel","children":[]}}' > "$WORK/objc.json"
mkdir -p "$WORK/swift"
# [EN] The C/Objective-C modules of the dependencies (for example CYLUtilsObjC): their generated module maps and the include
#      folders of the cloned packages. [CN] 依赖中的 C/Objective-C 模块（如 CYLUtilsObjC）：生成的 module map 与克隆包的 include 目录。
CLANG_FLAGS=$(find "$WORK/dd/Build/Intermediates.noindex/GeneratedModuleMaps-iphonesimulator" -name "*.modulemap" 2>/dev/null \
  | sed 's|^|-Xcc -fmodule-map-file=|' | tr '\n' ' ')
INCLUDES=$(find "${CYL_SPM_PACKAGES:-$WORK/dd/SourcePackages}/checkouts" -type d -name include -not -path "*/.build/*" 2>/dev/null \
  | sed 's|^|-Xcc -I|' | tr '\n' ' ')
# shellcheck disable=SC2086
xcrun swift-api-digester -dump-sdk -swift-only -module CollectionViewClassifyMenu -target arm64-apple-ios15.0-simulator \
  -sdk "$SDK" -I "$PRODUCTS" -F "$PRODUCTS" -I "$PRODUCTS/include" $CLANG_FLAGS $INCLUDES -module-cache-path "$WORK/mc-swift" -avoid-tool-args -o "$WORK/swift.json"
python3 - "$WORK" <<'PY'
import json, os, sys
work = sys.argv[1]
merged = json.load(open(os.path.join(work, "objc.json")))
swift_path = os.path.join(work, "swift.json")
if os.path.exists(swift_path):
    seen = {(c.get("kind"), c.get("printedName")) for c in merged["ABIRoot"]["children"]}
    for child in json.load(open(swift_path))["ABIRoot"]["children"]:
        if child.get("kind") == "Import" and (child.get("kind"), child.get("printedName")) in seen:
            continue
        merged["ABIRoot"]["children"].append(child)
json.dump(merged, open(os.path.join(work, "current.json"), "w"), indent=2)
PY

if [ "$MODE" = "--baseline" ]; then
  cp "$WORK/current.json" scripts/swift-api-baseline.json
  echo "Baseline written: scripts/swift-api-baseline.json"
  exit 0
fi
xcrun swift-api-digester -diagnose-sdk -input-paths scripts/swift-api-baseline.json -input-paths "$WORK/current.json" \
  -o "$ROOT/build/swift-api-breakage.txt" 2>&1 | tail -n 5 || true
# Not API changes, but differences between a dump of Objective-C and of Swift: Clang's builtin type aliases
# (__Int8x8_t…), conformances a Swift dump does not list because they are inherited from UIKit / Foundation (changes
# to the project's own CYL protocols stay), the @preconcurrency that Swift adds to UIKit subclasses, and Objective-C
# names a Swift-only dump does not record (checked below against the generated -Swift.h instead), and the module of
# CYLAnimatedItemView (the pod's CYLAnimatedItem, the SwiftPM mirror's CYLAnimatedItemViews re-exported by the CYLAnimatedItem product).
# Of the umbrella header only the framework's two version variables are dropped (a SwiftPM build has none); any other
# line that names the header is reported (PR #74 review: the filter used to drop every such line).
grep -vE 'TypeAlias __|has removed conformance to (NS|UI|CA|CVar|Custom|Equatable|Hashable|Sendable|Copyable|Escapable|CL|CM)|is now with @preconcurrency|has ObjC name change from .* to $|^\(CollectionViewClassifyMenu-umbrella\.h\): Var CollectionViewClassifyMenuVersion(String|Number) has been removed$|super class from CYLAnimatedItem\.CYLAnimatedItemView to CYLAnimatedItemViews\.CYLAnimatedItemView' \
  build/swift-api-breakage.txt > "$WORK/breakage.txt" || true
cp "$WORK/breakage.txt" build/swift-api-breakage.txt
# The Objective-C names: every class, protocol and selector of a migrated Swift type must be in the -Swift.h.
if [ -f "$FRAMEWORK/Headers/CollectionViewClassifyMenu-Swift.h" ]; then
  python3 - "$WORK/swift.json" "$FRAMEWORK/Headers/CollectionViewClassifyMenu-Swift.h" scripts/swift-api-baseline.json \
    >> build/swift-api-breakage.txt <<'PY'
import json, re, sys
swift_dump, header_path, baseline_path = sys.argv[1:4]
header = open(header_path).read()
swift_types = {c.get("name") for c in json.load(open(swift_dump))["ABIRoot"]["children"]
               if c.get("declKind") in ("Class", "Protocol")}
swift_exts = {c.get("name") for c in json.load(open(swift_dump))["ABIRoot"]["children"] if c.get("declKind") == "Extension"}
def selector_present(sel):
    parts = [p for p in sel.split(":") if p]
    if ":" not in sel:
        return re.search(r"\b%s\b" % re.escape(sel), header) is not None
    return all(re.search(r"\b%s:" % re.escape(p), header) for p in parts)
for node in json.load(open(baseline_path))["ABIRoot"]["children"]:
    name, kind = node.get("name"), node.get("declKind")
    if not ((kind in ("Class", "Protocol") and name in swift_types) or (kind == "Extension" and name in swift_exts)):
        continue
    # UIKit classes (UIButton, UIImage) the dumps list are not ours: they are never in our -Swift.h.
    if kind != "Extension" and not name.startswith("CYL"):
        continue
    if kind != "Extension" and node.get("objc_name") and not re.search(r'SWIFT_(CLASS|PROTOCOL)(_NAMED)?\("[^"]*%s' % re.escape(node["objc_name"]), header) \
            and ("@interface %s" % node["objc_name"]) not in header and ("@protocol %s" % node["objc_name"]) not in header:
        print("(%s): %s %s has ObjC name change: %s missing in -Swift.h" % (name, kind, name, node["objc_name"]))
    for child in node.get("children") or []:
        sel = child.get("objc_name")
        inherited_init = child.get("declKind") == "Constructor" and "Override" in (child.get("declAttributes") or [])
        if sel and not inherited_init and child.get("declKind") in ("Func", "Var", "Constructor") \
                and not selector_present(sel):
            print("(%s): %s %s.%s has ObjC name change: selector %s missing in -Swift.h"
                  % (name, child.get("declKind"), name, child.get("printedName"), sel))
PY
fi
cat build/swift-api-breakage.txt
if grep -qE '^[^/].*(has been removed|has been renamed|has return type change|has parameter .* type change|has declared type change|is now|has generic signature change|no longer|ObjC name change: )' build/swift-api-breakage.txt; then
  echo "Swift API changed: see build/swift-api-breakage.txt" >&2
  exit 1
fi
echo "Swift API unchanged."
