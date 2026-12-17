#!/bin/bash
# Usage: scripts/release-version.sh {get|check <x.y.z>|bump <x.y.z>}
#
# [EN] The one version of a release, in every file that names it (docs/release.md, "Where the version lives"). A tag releases
#      SwiftPM first: the source mirror CollectionViewClassifyMenu-Swift gets the same tag, and README's SwiftPM line asks for
#      `from: "<version>"` (README shows no Podfile since the SwiftPM migration). The Flutter plugin cyl_tag_list (its Swift package and its pubspec) carries the same version, so one
#      tag releases it too. The podspec keeps `s.version` for existing CocoaPods users.
#        get          prints the version (the podspec's `s.version`, the reference since 1.0.0)
#        check <v>    exits 1 and names each file whose version is not <v>
#        bump <v>     writes <v> into every file, then runs check
# [CN] 一次发布的唯一版本号，写在每个提到它的文件里（docs/release.md「版本号在哪里」）。tag 首先发布 SwiftPM：源码镜像
#      CollectionViewClassifyMenu-Swift 打同名 tag，README 的 SwiftPM 行写 `from: "<version>"`。Flutter 插件 cyl_tag_list（Swift
#      包与 pubspec）使用同一版本，一个 tag 同时发布它。podspec 为现有 CocoaPods 用户保留 `s.version`。
set -euo pipefail
cd "$(dirname "$0")/.."

PODSPEC=CollectionViewClassifyMenu.podspec
README=README.md
PUBSPEC=flutter/cyl_tag_list/pubspec.yaml
PLUGIN_PODSPEC=flutter/cyl_tag_list/ios/cyl_collection_view_classify_menu.podspec
MIRROR=CollectionViewClassifyMenu-Swift.git

podspec_version() { sed -n "s/^[[:space:]]*s\.version[[:space:]]*=[[:space:]]*['\"]\([^'\"]*\)['\"].*/\1/p" "$1" | head -n 1; }
readme_spm_version() { sed -n "s/.*${MIRROR}\", from: \"\([^\"]*\)\".*/\1/p" "$README" | head -n 1; }
pubspec_version() { sed -n 's/^version:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$PUBSPEC" | head -n 1; }

valid() {
    printf '%s\n' "$1" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "error: expected a version such as 1.0.2, got $1" >&2; exit 2; }
}

check() {
    local want=$1 failed=0 name got
    while IFS='|' read -r name got; do
        if [ "$got" = "$want" ]; then
            echo "ok   $name: $got"
        else
            echo "FAIL $name: ${got:-<missing>} (want $want)" >&2
            failed=1
        fi
    done <<EOF
$PODSPEC s.version|$(podspec_version "$PODSPEC")
$README SwiftPM from:|$(readme_spm_version)
$PUBSPEC version|$(pubspec_version)
$PLUGIN_PODSPEC s.version|$(podspec_version "$PLUGIN_PODSPEC")
EOF
    return "$failed"
}

replace() {
    # replace <file> <sed expression>: rewrite in place, portable between GNU and BSD sed.
    local tmp
    tmp=$(mktemp "$1.XXXXXX")
    sed "$2" "$1" > "$tmp"
    mv "$tmp" "$1"
}

command=${1:-get}
case "$command" in
    get)
        podspec_version "$PODSPEC"
        ;;
    check)
        want=${2:?usage: scripts/release-version.sh check <x.y.z>}
        valid "$want"
        check "$want"
        ;;
    bump)
        next=${2:?usage: scripts/release-version.sh bump <x.y.z>}
        valid "$next"
        # [EN] Never write a version below CYLTabBarController's (scripts/check-version-floor.sh). [CN] 不写入低于 CYLTabBarController 的版本。
        bash scripts/check-version-floor.sh "$next"
        for file in "$PODSPEC" "$PLUGIN_PODSPEC"; do
            replace "$file" "s/^\([[:space:]]*s\.version[[:space:]]*=[[:space:]]*['\"]\)[^'\"]*\(['\"]\)/\1$next\2/"
        done
        replace "$README" "s/\(${MIRROR}\", from: \"\)[^\"]*\"/\1$next\"/"
        replace "$PUBSPEC" "s/^version:[[:space:]]*[^[:space:]]*/version: $next/"
        check "$next"
        echo "Bumped to $next. Commit it in the release pull request; after the merge run scripts/release.sh $next."
        ;;
    *)
        echo "usage: scripts/release-version.sh {get|check <x.y.z>|bump <x.y.z>}" >&2
        exit 2
        ;;
esac
