#!/bin/bash
# Usage: scripts/check-version-floor.sh <x.y.z>
#
# [EN] The version floor of a release (owner's rule, docs/instructions/ci-cd.md, "A release is never below CYLTabBarController's
#      version"): before a version is released, read `s.version` (line 3) of CYLTabBarController.podspec on the master branch of
#      https://github.com/ChenYilong/CYLTabBarController and require <x.y.z> to be greater than or equal to it. The rule covers every
#      platform (iOS, Android, HarmonyOS, Mini Program, Flutter, React Native) because they all take the tag's version.
#      Exit codes: 0 = at or above the floor; 1 = below it; 2 = not a version such as 1.101.2; 3 = the floor could not be read
#      (the release stops: an unknown floor is never "fine").
#      Source of the podspec, in this order: CYL_TABBAR_PODSPEC_FILE (a local file, for tests only), `gh api` (authenticated, the
#      job token in CI), then curl on raw.githubusercontent.com (retried).
# [CN] 发布版本号的下限（owner 的规则，docs/instructions/ci-cd.md「发布版本不得低于 CYLTabBarController 的版本」）：发布前读取
#      https://github.com/ChenYilong/CYLTabBarController 的 master 分支中 CYLTabBarController.podspec 的 `s.version`（第 3 行），要求
#      <x.y.z> 大于或等于它。该规则适用于所有平台（iOS、Android、HarmonyOS、小程序、Flutter、React Native），因为它们都使用 tag 的版本。
#      退出码：0 = 不低于下限；1 = 低于下限；2 = 不是 1.101.2 这样的版本；3 = 读不到下限（发布中止：未知的下限绝不当作通过）。
#      podspec 的来源依次为：CYL_TABBAR_PODSPEC_FILE（本地文件，仅用于测试）、`gh api`（已认证，CI 中为 job token）、raw.githubusercontent.com 上的 curl（带重试）。
set -euo pipefail

VERSION="${1:?usage: scripts/check-version-floor.sh <x.y.z>}"
REPOSITORY="ChenYilong/CYLTabBarController"
PODSPEC_PATH="CYLTabBarController.podspec"
VERSION_PATTERN='^[0-9]+\.[0-9]+\.[0-9]+$'

if ! printf '%s\n' "$VERSION" | grep -Eq "$VERSION_PATTERN"; then
    echo "error: expected a version such as 1.101.2, got $VERSION" >&2
    exit 2
fi

fetch_podspec() {
    if [ -n "${CYL_TABBAR_PODSPEC_FILE:-}" ]; then
        cat "$CYL_TABBAR_PODSPEC_FILE"
        return
    fi
    if command -v gh > /dev/null 2>&1 && gh api "repos/$REPOSITORY/contents/$PODSPEC_PATH?ref=master" -H "Accept: application/vnd.github.raw" 2> /dev/null; then
        return
    fi
    curl -fsS --retry 3 --retry-delay 2 "https://raw.githubusercontent.com/$REPOSITORY/master/$PODSPEC_PATH"
}

PODSPEC="$(fetch_podspec 2> /dev/null || true)"
# [EN] The version is the first `s.version` in the first ten lines (line 3 today); the line number is printed so a moved line is visible.
# [CN] 版本是前十行中第一个 `s.version`（目前在第 3 行）；打印行号，行位置变动时一目了然。
LINE="$(printf '%s\n' "$PODSPEC" | head -n 10 | grep -n -E "^[[:space:]]*s\.version[[:space:]]*=" | head -n 1 || true)"
FLOOR="$(printf '%s\n' "$LINE" | sed -n "s/^[0-9]*:[[:space:]]*s\.version[[:space:]]*=[[:space:]]*['\"]\([^'\"]*\)['\"].*/\1/p")"
LINE_NUMBER="${LINE%%:*}"
if ! printf '%s\n' "$FLOOR" | grep -Eq "$VERSION_PATTERN"; then
    echo "error: could not read s.version from $PODSPEC_PATH on the master branch of $REPOSITORY (got '${FLOOR:-nothing}'); the release stops because the version floor is unknown" >&2
    exit 3
fi

# [EN] Numeric comparison of the three parts (1.101.2 is above 1.99.9; a string comparison would get this wrong).
# [CN] 三段数字逐段比较（1.101.2 高于 1.99.9；字符串比较会出错）。
IFS=. read -r v_major v_minor v_patch <<< "$VERSION"
IFS=. read -r f_major f_minor f_patch <<< "$FLOOR"
below=0
if [ "$v_major" -ne "$f_major" ]; then
    [ "$v_major" -lt "$f_major" ] && below=1
elif [ "$v_minor" -ne "$f_minor" ]; then
    [ "$v_minor" -lt "$f_minor" ] && below=1
elif [ "$v_patch" -lt "$f_patch" ]; then
    below=1
fi

# [EN] One-time owner exception (item 324, 2027-01-02): exactly 1.120.0 may be released below the floor. An unreadable floor
#      still stops it (exit 3 above). [CN] owner 一次性例外（item 324，2027-01-02）：仅 1.120.0 可低于下限发布；读不到下限仍中止。
ONE_TIME_EXCEPTION="1.120.0"
if [ "$below" = 1 ] && [ "$VERSION" = "$ONE_TIME_EXCEPTION" ]; then
    echo "ok   version $VERSION is below the floor $FLOOR, allowed by the one-time owner exception (item 324, 2027-01-02)"
    exit 0
fi

if [ "$below" = 1 ]; then
    echo "error: version $VERSION is below the floor $FLOOR (s.version, line $LINE_NUMBER of $PODSPEC_PATH on the master branch of $REPOSITORY). Release $FLOOR or higher." >&2
    exit 1
fi
echo "ok   version $VERSION is at or above the floor $FLOOR (CYLTabBarController master, $PODSPEC_PATH line $LINE_NUMBER)"
