#!/bin/bash
# Usage: scripts/flutter-release.sh <x.y.z> [<out dir>] [--ref <git ref>] [--no-remote]
#
# [EN] Builds the publishable Flutter plugin cyl_tag_list for a release, the Flutter counterpart of the SwiftPM mirror
#      (docs/release.md, "Flutter plugin"). In this repository the plugin's Swift package reaches the core by a local path
#      (`path: "../../../.."`, the repository root), so the example builds against the current sources. A package published
#      on its own (pub.dev, a tarball) has no repository around it: this script takes the plugin's tracked files at <ref>
#      (default: the tag <x.y.z> when it exists, else HEAD), rewrites that dependency to the source mirror
#      CollectionViewClassifyMenu-Swift at `exact: "<x.y.z>"`, checks the result and packs <out dir>/cyl_tag_list-<x.y.z>.tar.gz.
#      Checks: the versions agree (scripts/release-version.sh), no path leaves the package, the mirror has the tag (skipped with
#      --no-remote), and `flutter pub publish --dry-run` when Flutter is installed.
# [CN] 为发布生成可发布的 Flutter 插件 cyl_tag_list，是 SwiftPM 镜像在 Flutter 上的对应物（docs/release.md「Flutter 插件」）。
#      在本仓库中插件的 Swift 包用本地路径（`path: "../../../.."`，仓库根目录）引用核心，示例针对当前源码构建。单独发布的包
#      （pub.dev、tarball）周围没有仓库：本脚本取 <ref>（默认：存在时用 tag <x.y.z>，否则 HEAD）上插件的已跟踪文件，把该依赖改为
#      源码镜像 CollectionViewClassifyMenu-Swift 的 `exact: "<x.y.z>"`，检查结果并打包为 <out dir>/cyl_tag_list-<x.y.z>.tar.gz。
#      检查：版本一致（scripts/release-version.sh）、没有路径离开包、镜像有该 tag（--no-remote 时跳过），装有 Flutter 时运行
#      `flutter pub publish --dry-run`。
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION=""; OUT=""; REF=""; REMOTE=1
while [ $# -gt 0 ]; do
    case "$1" in
        --ref) REF=${2:?--ref needs a git ref}; shift ;;
        --no-remote) REMOTE=0 ;;
        -*) echo "error: unknown option $1" >&2; exit 2 ;;
        *) if [ -z "$VERSION" ]; then VERSION=$1; elif [ -z "$OUT" ]; then OUT=$1; else echo "error: extra argument $1" >&2; exit 2; fi ;;
    esac
    shift
done
[ -n "$VERSION" ] || { echo "usage: scripts/flutter-release.sh <x.y.z> [<out dir>] [--ref <git ref>] [--no-remote]" >&2; exit 2; }
OUT=${OUT:-build/flutter-release}
PLUGIN=flutter/cyl_tag_list
MIRROR_URL=https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git
LOCAL_DEP='.package(name: "CollectionViewClassifyMenu", path: repositoryRoot)'
MIRROR_DEP=".package(url: \"$MIRROR_URL\", exact: \"$VERSION\")"
LOCAL_PRODUCT='.product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu")'
MIRROR_PRODUCT='.product(name: "CollectionViewClassifyMenu", package: "CollectionViewClassifyMenu-Swift")'

if [ -z "$REF" ]; then
    if git rev-parse -q --verify "refs/tags/$VERSION^{commit}" > /dev/null; then REF=$VERSION; else REF=HEAD; fi
fi
echo "Flutter plugin $VERSION from $REF"

# [EN] The versions are checked in the files at <ref>, not in the working tree.
# [CN] 检查 <ref> 上的文件中的版本，而不是工作区。
work=$(mktemp -d "${TMPDIR:-/tmp}/cyl-flutter-release.XXXXXX")
trap 'rm -rf "$work"' EXIT HUP INT TERM
# [EN] Without `.example-packages`: its symlink to the repository root (`..`) is not needed here, and Git Bash's tar, which
#      copies symlinks, recursed into it ("Too many levels of symbolic links", the local dry run on Windows, 2026-12-10).
# [CN] 不解出 `.example-packages`：它指向仓库根目录（`..`）的符号链接这里用不到，而 Git Bash 的 tar 会复制符号链接，
#      在其中无限递归（"Too many levels of symbolic links"，Windows 上的本机 dry run，2026-12-10）。
git archive "$REF" | tar -x -C "$work" --exclude=.example-packages
bash "$work/scripts/release-version.sh" check "$VERSION"

pkg="$work/package/cyl_tag_list"
mkdir -p "$(dirname "$pkg")"
mv "$work/$PLUGIN" "$pkg"
manifest="$pkg/ios/cyl_collection_view_classify_menu/Package.swift"

grep -qF "$LOCAL_DEP" "$manifest" || { echo "error: $PLUGIN/ios/cyl_collection_view_classify_menu/Package.swift has no line $LOCAL_DEP" >&2; exit 1; }
grep -qF "$LOCAL_PRODUCT" "$manifest" || { echo "error: $PLUGIN/ios/cyl_collection_view_classify_menu/Package.swift has no line $LOCAL_PRODUCT" >&2; exit 1; }
python3 - "$manifest" "$LOCAL_DEP" "$MIRROR_DEP" "$LOCAL_PRODUCT" "$MIRROR_PRODUCT" <<'PY'
import sys
path, *pairs = sys.argv[1:]
text = open(path, encoding="utf-8").read()
# [EN] The release takes the core from the mirror: drop the lines that find the repository. [CN] 发布版从镜像取 core：删除查找仓库的代码。
start, end = text.index("// [local core]"), text.index("// [local core end]\n") + len("// [local core end]\n")
text = (text[:start] + text[end:]).replace("import Foundation\n", "")
for old, new in zip(pairs[::2], pairs[1::2]):
    text = text.replace(old, new)
text = text.replace("this repository's Package.swift (the repository root is four folders up)",
                    "the source mirror CollectionViewClassifyMenu-Swift at this release's version (scripts/flutter-release.sh)")
open(path, "w", encoding="utf-8").write(text)
PY

# [EN] The Android part takes the core from Maven Central at this release's version (in the repository it names a placeholder
#      version and the example substitutes the local module). Done here so that release.yml and publish-platforms.sh agree.
# [CN] Android 部分从 Maven Central 取本次发布版本的 core（仓库中是占位版本，示例用本地模块替换）。在此处修改，
#      使 release.yml 与 publish-platforms.sh 一致。
gradle="$pkg/android/build.gradle.kts"
sed -i.bak "s/io\.github\.chenyilong:cyl-collection-view-classify-menu:[0-9.]*/io.github.chenyilong:cyl-collection-view-classify-menu:$VERSION/" "$gradle" && rm "$gradle.bak"
grep -q "io.github.chenyilong:cyl-collection-view-classify-menu:$VERSION\"" "$gradle" || { echo "error: $gradle does not depend on cyl-collection-view-classify-menu:$VERSION" >&2; exit 1; }
echo "ok   android/build.gradle.kts depends on io.github.chenyilong:cyl-collection-view-classify-menu:$VERSION"

# [EN] Nothing in the package may point outside it. FlutterFramework (`../FlutterFramework`) is the one exception: Flutter
#      generates it next to every plugin package in the app.
# [CN] 包内任何内容都不能指向包外。唯一例外是 FlutterFramework（`../FlutterFramework`）：Flutter 在应用中把它生成在每个插件包旁边。
if grep -rn --include=Package.swift 'path: "\.\./' "$pkg/ios" | grep -v 'path: "\.\./FlutterFramework"'; then
    echo "error: the Swift package still points outside the plugin" >&2; exit 1
fi
if grep -n '^[[:space:]]*path:' "$pkg/pubspec.yaml"; then
    echo "error: pubspec.yaml has a path dependency" >&2; exit 1
fi
grep -q '^publish_to:[[:space:]]*none' "$pkg/pubspec.yaml" && { echo "error: pubspec.yaml says publish_to: none" >&2; exit 1; }
[ -s "$pkg/LICENSE" ] || { echo "error: the plugin has no LICENSE" >&2; exit 1; }
grep -qF "$MIRROR_DEP" "$manifest"
echo "ok   Package.swift depends on $MIRROR_URL exact $VERSION"

if [ "$REMOTE" = 1 ]; then
    if git -c http.version=HTTP/1.1 ls-remote --exit-code --tags "$MIRROR_URL" "refs/tags/$VERSION" > /dev/null; then
        echo "ok   the mirror has tag $VERSION"
    else
        echo "error: the mirror $MIRROR_URL has no tag $VERSION yet (release.yml's spm-mirror job, or scripts/release.sh, creates it)" >&2
        exit 1
    fi
fi

if command -v flutter > /dev/null; then
    (cd "$pkg" && flutter pub publish --dry-run)
else
    echo "skip flutter pub publish --dry-run (Flutter is not installed)"
fi

mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
tar -czf "$OUT/cyl_tag_list-$VERSION.tar.gz" -C "$work/package" cyl_tag_list
rm -rf "$OUT/cyl_tag_list"
cp -R "$pkg" "$OUT/cyl_tag_list"
echo "Packed $OUT/cyl_tag_list-$VERSION.tar.gz (unpacked copy: $OUT/cyl_tag_list)"
