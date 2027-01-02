#!/bin/bash
# Usage: scripts/test-release-dry-run.sh
#
# [EN] Tests scripts/release.sh's arguments and --dry-run without a network: a throw-away repository with a copy of the
#      script, stand-ins for the two checks it calls, and a local bare repository as origin. Exits 1 when a case fails.
# [CN] 不联网测试 scripts/release.sh 的参数与 --dry-run：临时仓库里放脚本副本和它调用的两个检查的替身，本地裸仓库充当 origin。
#      有用例失败时退出码为 1。
set -uo pipefail

SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-release-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
FAIL=0

git init -q --bare "$WORK/origin.git"
git init -q "$WORK/repo"
cd "$WORK/repo" || exit 1
git config user.name test
git config user.email test@example.com
git config commit.gpgsign false
git config tag.gpgsign false
mkdir scripts
cp "$SCRIPTS/release.sh" scripts/
printf 'exit 0\n' > scripts/check-version-floor.sh
printf 'exit 0\n' > scripts/release-version.sh
git add scripts
git commit -qm init
git remote add origin "$WORK/origin.git"
git push -q origin HEAD:master

# Usage: expect <name> <exit code> <release.sh arguments...>
expect() {
    local name=$1 want=$2 got
    shift 2
    bash scripts/release.sh "$@" > "$WORK/out" 2>&1
    got=$?
    if [[ "$got" = "$want" ]]; then echo "ok   $name"; else FAIL=1; echo "FAIL $name: exit $got, want $want"; cat "$WORK/out"; fi
}

# Usage: check <name> <command...>
check() {
    local name=$1
    shift
    if "$@"; then echo "ok   $name"; else FAIL=1; echo "FAIL $name"; fi
}

expect "no argument"                2
expect "only the flag"              2 --dry-run
expect "not a version"              2 main --dry-run
expect "unknown flag"               2 1.2.3 --force
expect "extra argument"             2 1.2.3 --dry-run extra
expect "version then flag"          0 1.2.3 --dry-run
expect "flag then version"          0 --dry-run 1.2.3
check "says there is no tag"        grep -q "tag on origin: no" "$WORK/out"
check "no tag made locally"         test -z "$(git tag)"
check "no tag pushed"               test -z "$(git ls-remote --tags origin)"

git tag -a 1.2.3 -m 1.2.3
git push -q origin refs/tags/1.2.3
git tag -d 1.2.3 > /dev/null
expect "dry run with the tag on origin" 0 1.2.3 --dry-run
check "says the tag is there"       grep -q "tag on origin: yes" "$WORK/out"
check "says no tag is pushed"       grep -q "none is pushed" "$WORK/out"
check "the tag is not fetched"      test -z "$(git tag)"

exit "$FAIL"
