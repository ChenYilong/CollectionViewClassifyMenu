#!/bin/bash
# Usage: scripts/test-version-floor.sh
#
# [EN] Tests scripts/check-version-floor.sh without a network: each case writes a stand-in CYLTabBarController.podspec, points
#      CYL_TABBAR_PODSPEC_FILE at it and compares the exit code with the expected one. Exits 1 when a case fails.
# [CN] 不联网测试 scripts/check-version-floor.sh：每个用例写一个替代的 CYLTabBarController.podspec，让 CYL_TABBAR_PODSPEC_FILE 指向它，
#      并把退出码与期望值比较。有用例失败时退出码为 1。
set -uo pipefail

SCRIPT="$(cd "$(dirname "$0")" && pwd)/check-version-floor.sh"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-version-floor-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
PASS=0
FAIL=0

# Usage: podspec <floor>. Writes a podspec whose line 3 is s.version, like CYLTabBarController's.
podspec() {
    printf 'Pod::Spec.new do |s|\n  s.name         = "CYLTabBarController"\n  s.version      = "%s"\n  s.summary      = "x"\nend\n' "$1" > "$WORK/podspec"
}

# Usage: expect <name> <exit code> <version>. Runs the check against the current stand-in podspec.
expect() {
    local name=$1 want=$2 version=$3 got
    CYL_TABBAR_PODSPEC_FILE="$WORK/podspec" bash "$SCRIPT" "$version" > "$WORK/out" 2>&1
    got=$?
    if [ "$got" = "$want" ]; then
        PASS=$((PASS + 1)); echo "ok   $name"
    else
        FAIL=$((FAIL + 1)); echo "FAIL $name: exit $got, want $want"; cat "$WORK/out"
    fi
}

podspec 1.101.2
expect "equal to the floor"                      0 1.101.2
expect "patch above the floor"                   0 1.101.3
expect "minor above the floor"                   0 1.102.0
expect "major above the floor"                   0 2.0.0
expect "patch below the floor"                   1 1.101.1
expect "minor below the floor"                   1 1.100.9
expect "the project's old 1.0 line is below"     1 1.0.6
expect "numeric, not string, comparison"         1 1.99.9
expect "not a version"                           2 1.0
expect "a v prefix is not a version"             2 v1.101.2

podspec 1.99.9
expect "1.101.2 is above 1.99.9 (not a string compare)" 0 1.101.2

# The one-time exception accepts exactly 1.120.0 (owner, item 324, 2027-01-02).
podspec 1.130.0
expect "the one-time exception 1.120.0"          0 1.120.0
expect "1.119.9 is still below"                  1 1.119.9
expect "1.130.0 equals the floor"                0 1.130.0
expect "1.129.9 is still below"                  1 1.129.9

# The floor cannot be read: the release must stop (exit 3), never pass.
printf 'Pod::Spec.new do |s|\n  s.name = "X"\nend\n' > "$WORK/podspec"
expect "no s.version in the podspec"             3 1.101.2
printf 'Pod::Spec.new do |s|\n  s.version = "latest"\nend\n' > "$WORK/podspec"
expect "a floor that is not a version"           3 1.101.2
: > "$WORK/podspec"
expect "an empty podspec"                        3 1.101.2
# An unreadable file stops too (cat fails, the floor stays unknown).
CYL_TABBAR_PODSPEC_FILE="$WORK/missing" bash "$SCRIPT" 1.101.2 > "$WORK/out" 2>&1
if [ $? = 3 ]; then PASS=$((PASS + 1)); echo "ok   a missing podspec file"; else FAIL=$((FAIL + 1)); echo "FAIL a missing podspec file"; fi
CYL_TABBAR_PODSPEC_FILE="$WORK/missing" bash "$SCRIPT" 1.120.0 > "$WORK/out" 2>&1
if [ $? = 3 ]; then PASS=$((PASS + 1)); echo "ok   the exception still needs a readable floor"; else FAIL=$((FAIL + 1)); echo "FAIL the exception still needs a readable floor"; fi

echo "$PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
