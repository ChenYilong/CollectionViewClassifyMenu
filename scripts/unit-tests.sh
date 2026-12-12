#!/bin/sh
# Usage: scripts/unit-tests.sh <suite> [simulator name]     suite: menu | example | swift
#
# [EN] Runs the unit tests of one project on an iOS simulator (macOS with Xcode):
#      menu    → CollectionViewClassifyMenu.xcodeproj (Swift Package Manager), scheme CollectionViewClassifyMenuTests
#      example → Example/CYLMenuExample.xcodeproj (Swift Package Manager), scheme CYLMenuExample
#      swift   → Example-Swift/CYLTagEditorExample.xcodeproj (Swift Package Manager), scheme CYLTagEditorExample
#      Prints every test case and the failures; the full log is build/unit-tests-<suite>.log. Exits with xcodebuild's status.
#      Screenshots the tests record (CYLScreenshotCapturing) are written to build/test-screenshots/<suite>/.
# [CN] 在 iOS 模拟器上运行一个工程的单元测试（需要装有 Xcode 的 macOS；三个工程都用 SwiftPM）。输出每个测试用例与失败原因；
#      完整日志为 build/unit-tests-<suite>.log。退出码为 xcodebuild 的结果。测试记录的截图写入 build/test-screenshots/<suite>/。
set -eu
SUITE="${1:?usage: $0 <menu|example|swift> [simulator name]}"
cd "$(dirname "$0")/.."
ROOT="$PWD"
case "$SUITE" in
  # [EN] All three use Swift Package Manager (-project; the Example since 2026-12-09, docs/instructions/examples.md).
  # [CN] 三个工程都使用 SwiftPM（-project；Example 自 2026-12-09 起，见 docs/instructions/examples.md）。
  menu) DIR=.; CONTAINER=project; FILE=CollectionViewClassifyMenu.xcodeproj; SCHEME=CollectionViewClassifyMenuTests ;;
  example) DIR=Example; CONTAINER=project; FILE=CYLMenuExample.xcodeproj; SCHEME=CYLMenuExample ;;
  swift) DIR=Example-Swift; CONTAINER=project; FILE=CYLTagEditorExample.xcodeproj; SCHEME=CYLTagEditorExample ;;
  *) echo "error: unknown suite $SUITE" >&2; exit 2 ;;
esac
mkdir -p build
LOG="$ROOT/build/unit-tests-$SUITE.log"
DEVICE_ID=$(scripts/simulator-id.sh "${2:-}")
echo "Simulator: $DEVICE_ID"
xcodebuild -version

# [EN] The Example's .pag files are downloaded (pinned, SHA-256 checked), not committed. [CN] Example 的 .pag 文件为下载所得（固定版本、校验 SHA-256），不提交。
if [ "$SUITE" = example ]; then python3 scripts/fetch-animation-resources.py PAGResources; fi
# [EN] CYL_SPM_PACKAGES=<dir> keeps the cloned packages between runs (the Example's pag-ios is about 365 MB); unset, every run
#      clones them into its own derived data. [CN] CYL_SPM_PACKAGES=<目录> 在多次运行间保留克隆的包（Example 的 pag-ios 约 365 MB）；
#      不设置时每次运行都克隆到自己的 derived data。
DERIVED_DATA=$(mktemp -d "${TMPDIR:-/tmp}/cyl-unit-tests.XXXXXX")
trap 'rm -rf "$DERIVED_DATA"' EXIT

SCREENSHOTS="$ROOT/build/test-screenshots/$SUITE"
rm -rf "$SCREENSHOTS"
mkdir -p "$SCREENSHOTS"

# [EN] The packages first, up to 3 times, tried again only when the log shows a network error (a download that timed out, a
#      git clone cut off). GitHub's runner failed "Unit tests (example)" on 2baf36ff this way: RiveRuntime.xcframework.zip
#      and libpag's zip, "The request timed out", before anything was compiled (run 48730096010). The tests below still
#      run once: a test that fails is never tried again. Log: build/unit-tests-<suite>-resolve.log.
# [CN] 先解析依赖包，最多 3 次，仅当日志显示网络错误（下载超时、git clone 中断）时重试。GitHub runner 在 2baf36ff 上的
#      "Unit tests (example)" 即因此失败：RiveRuntime.xcframework.zip 与 libpag 的 zip 下载超时，尚未开始编译（run 48730096010）。
#      下面的测试仍只运行一次：失败的测试不会重试。日志：build/unit-tests-<suite>-resolve.log。
RESOLVE_LOG="$ROOT/build/unit-tests-$SUITE-resolve.log"
NETWORK_ERRORS="downloadError|The request timed out|RPC failed|early EOF|update repository submodules|Failed to clone|Connection reset|Could not resolve host"
set +e
for RESOLVE_ATTEMPT in 1 2 3; do
  (cd "$DIR" && xcodebuild -resolvePackageDependencies \
    "-$CONTAINER" "$FILE" \
    -scheme "$SCHEME" \
    -derivedDataPath "$DERIVED_DATA" \
    ${CYL_SPM_PACKAGES:+-clonedSourcePackagesDirPath "$CYL_SPM_PACKAGES"}) > "$RESOLVE_LOG" 2>&1 && break
  grep -qE "$NETWORK_ERRORS" "$RESOLVE_LOG" || break
  echo "Package resolution attempt $RESOLVE_ATTEMPT failed on a network error:" >&2
  grep -E "$NETWORK_ERRORS" "$RESOLVE_LOG" | sort -u | head -n 5 >&2
  [ "$RESOLVE_ATTEMPT" -lt 3 ] && sleep "${CYL_RESOLVE_RETRY_DELAY:-20}"
done
# [EN] TEST_RUNNER_<name> reaches the tests as <name>. [CN] TEST_RUNNER_<name> 以 <name> 传给测试进程。
(cd "$DIR" && TEST_RUNNER_CYL_TEST_SCREENSHOTS_DIR="$SCREENSHOTS" xcodebuild test \
  "-$CONTAINER" "$FILE" \
  -scheme "$SCHEME" \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath "$DERIVED_DATA" \
  ${CYL_SPM_PACKAGES:+-clonedSourcePackagesDirPath "$CYL_SPM_PACKAGES"} \
  ${CYL_SWIFT_EXTRA_FLAGS:+"OTHER_SWIFT_FLAGS=\$(inherited) $CYL_SWIFT_EXTRA_FLAGS"} \
  CODE_SIGNING_ALLOWED=NO) > "$LOG" 2>&1
STATUS=$?
set -e
# [EN] The result of every test case, then the failures with their reasons. [CN] 每个测试用例的结果，然后是失败原因。
# [EN] Also the numbers the performance tests print ("CYLPerf ..."), so a CI log keeps the margin of their thresholds (PR #74 review).
# [CN] 同时输出性能测试打印的数值（"CYLPerf ..."），使 CI 日志保留其阈值的余量（PR #74 review）。
grep -E "^Test Case .*(passed|failed)|^CYLPerf |error: -\[|Executed [0-9]+ tests|\*\* TEST" "$LOG" || true
if [ "$STATUS" -ne 0 ]; then
  echo "xcodebuild test failed ($STATUS). Errors and last lines:"
  grep -nE "(error|fatal error):" "$LOG" | sort -u | head -n 60 || true
  # [EN] With CYL_SWIFT_EXTRA_FLAGS=-Xfrontend -disable-deserialization-recovery the compiler names the declaration it
  #      cannot load (a cross-reference into another module) instead of "members that could not be loaded".
  # [CN] 设置 CYL_SWIFT_EXTRA_FLAGS 后，编译器会给出无法加载的跨模块引用。
  # [EN] Every compile command carries the flag itself, so those lines are left out; the failure block is printed whole.
  # [CN] 每条编译命令都带有该参数，因此排除这些行；完整打印失败信息。
  grep -v -- "-disable-deserialization-recovery" "$LOG" \
    | grep -nE -A25 "DESERIALIZATION FAILURE|[Cc]ross-reference|[Cc]ould not deserialize|Could not find|Caused by" \
    | grep -vE "^[0-9]+-[0-9]+ +(swift-frontend|libsystem|dyld|libc)" | head -n 120 || true
  tail -n 40 "$LOG"
fi
echo "Test screenshots: $(find "$SCREENSHOTS" -name '*.png' | wc -l | tr -d ' ') in $SCREENSHOTS"
PASSED=$(grep -cE "^Test Case .*passed" "$LOG" || true)
FAILED=$(grep -cE "^Test Case .*failed" "$LOG" || true)
echo "| $SUITE | \`$SCHEME\` | $([ "$STATUS" -eq 0 ] && echo ✅ || echo ❌) | $PASSED | $FAILED |" >> "$ROOT/build/summary.md"
exit "$STATUS"
