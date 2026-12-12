#!/bin/bash
# Usage: scripts/test-sync-harmony-vendored.sh [<directory holding sync-harmony-vendored.sh>]
#
# [EN] Tests `scripts/sync-harmony-vendored.sh --check` on throw-away repositories (no network): a small stand-in for
#      CYLTabBarController (CYL_TAB_BAR_REPO) and a checkout holding its modules. The user's git settings are replaced by a
#      file that sets core.autocrlf=true (Git for Windows' default). Cases: working files with LF line ends match; working
#      files with CRLF line ends match; a changed file is reported. Exits 1 when a case fails. From the review of PR #74
#      (thread 4869596437): on a Windows checkout --check reported every text file as different.
# [CN] 在临时仓库上（不联网）测试 `scripts/sync-harmony-vendored.sh --check`：一个代替 CYLTabBarController 的小仓库（CYL_TAB_BAR_REPO）
#      和一个存放其模块的检出。用户的 git 设置换成一个设定 core.autocrlf=true（Git for Windows 的默认值）的文件。用例：LF 换行的工作文件
#      相符；CRLF 换行的工作文件相符；被改动的文件会被报告。有用例失败时退出码为 1。来自 PR #74 的 review（讨论 4869596437）：
#      在 Windows 检出上 --check 把每个文本文件都报告为不同。
set -uo pipefail

SRC="$(cd "${1:-$(dirname "$0")}" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-sync-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
PASS=0
FAIL=0
MODULES=(cylanimateditem cylanimateditem_lottie cylanimateditem_pag cylanimateditem_rive cylanimateditemrive cylbadge
  cyldeallocblockexecutor cyltabbar cylutils)

printf '[core]\n\tautocrlf = true\n' > "$WORK/gitconfig"
export GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
g() { git -c user.name=test -c user.email=test@example.com -c core.autocrlf=false "$@"; }

# The stand-in for CYLTabBarController: every module with one text file (LF line ends) and one binary file.
UP="$WORK/upstream"
g init -q "$UP"
for m in "${MODULES[@]}"; do
    mkdir -p "$UP/CrossPlatform/harmonyos-cyltabbar/$m"
    printf 'export const name = "%s";\nexport const lines = 2;\n' "$m" > "$UP/CrossPlatform/harmonyos-cyltabbar/$m/Index.ets"
    printf '\211PNG\r\n\032\n\000' > "$UP/CrossPlatform/harmonyos-cyltabbar/$m/icon.png"
done
g -C "$UP" add -A
g -C "$UP" commit -q -m upstream
SHA=$(g -C "$UP" rev-parse HEAD)

# The checkout: the script, the pin, and the modules as copied from the stand-in, each with its VENDORED.md.
CHECKOUT="$WORK/checkout"
mkdir -p "$CHECKOUT/scripts" "$CHECKOUT/harmony"
cp "$SRC/sync-harmony-vendored.sh" "$CHECKOUT/scripts/"
printf '9.9.9 %s\n' "$SHA" > "$CHECKOUT/harmony/cyltabbar.pin"
fresh() {
    for m in "${MODULES[@]}"; do
        rm -rf "$CHECKOUT/harmony/$m"
        cp -R "$UP/CrossPlatform/harmonyos-cyltabbar/$m" "$CHECKOUT/harmony/$m"
        printf 'Copied from CYLTabBarController %s.\n' "$SHA" > "$CHECKOUT/harmony/$m/VENDORED.md"
    done
}

# expect <name> <exit code> <text the output must hold, or ""> : runs --check in the checkout.
expect() {
    local name=$1 want=$2 text=$3 out code
    out=$(CYL_TAB_BAR_REPO="$UP" bash "$CHECKOUT/scripts/sync-harmony-vendored.sh" --check 2>&1)
    code=$?
    if [[ "$code" == "$want" ]] && { [[ -z "$text" ]] || printf '%s' "$out" | grep -qF -- "$text"; }; then
        PASS=$((PASS + 1)); echo "ok: $name"
    else
        FAIL=$((FAIL + 1)); echo "FAILED: $name (exit $code, expected $want)"; printf '%s\n' "$out" | sed 's/^/    /'
    fi
}

fresh
expect "working files with LF line ends match" 0 "OK:"

fresh
for m in "${MODULES[@]}"; do
    awk '{ printf "%s\r\n", $0 }' "$UP/CrossPlatform/harmonyos-cyltabbar/$m/Index.ets" > "$CHECKOUT/harmony/$m/Index.ets"
done
expect "working files with CRLF line ends match" 0 "OK:"

fresh
printf 'export const changed = true;\n' >> "$CHECKOUT/harmony/cylbadge/Index.ets"
expect "a changed file is reported" 1 "harmony/cylbadge differs"

fresh
printf 'x' >> "$CHECKOUT/harmony/cylutils/icon.png"
expect "a changed binary file is reported" 1 "harmony/cylutils differs"

echo "sync-harmony-vendored tests: $PASS passed, $FAIL failed"
[[ "$FAIL" -eq 0 ]]
