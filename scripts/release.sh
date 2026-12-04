#!/bin/bash
# Usage: scripts/release.sh <x.y.z>      run on the Mac (or any machine with git), in a checkout whose origin/master is the merged
#                                        release commit
#
# [EN] One command for a release, Swift Package Manager first (docs/release.md):
#      1. scripts/release-version.sh check: every file names the version (podspec, README's SwiftPM and CocoaPods lines, the Flutter
#         plugin's pubspec and podspec);
#      2. tags origin/master and pushes the tag (this starts .github/workflows/release.yml: GitHub Release, SwiftPM mirror,
#         Flutter package);
#      3. without waiting for CI, syncs the source mirror ChenYilong/CollectionViewClassifyMenu-Swift to the same commit with the
#         same tag (the workflow's mirror job then finds the tag already there and does nothing);
#      4. builds the Flutter plugin package against that mirror tag (scripts/flutter-release.sh), which also checks the tag.
#      Never forces a push.
# [CN] 一条命令发布，SwiftPM 优先（docs/release.md）：
#      1. scripts/release-version.sh check：每个文件都写着该版本（podspec、README 的 SwiftPM 与 CocoaPods 行、Flutter 插件的
#         pubspec 与 podspec）；
#      2. 给 origin/master 打 tag 并推送（触发 release.yml：GitHub Release、SwiftPM 镜像、Flutter 包）；
#      3. 不等 CI，直接把源码镜像 ChenYilong/CollectionViewClassifyMenu-Swift 同步到同一提交并打同名 tag（工作流的镜像 job
#         发现 tag 已存在就什么都不做）；
#      4. 针对该镜像 tag 生成 Flutter 插件包（scripts/flutter-release.sh），同时检查该 tag。
#      不会强制推送。
set -euo pipefail
VERSION="${1:?usage: scripts/release.sh <x.y.z>}"
cd "$(dirname "$0")/.."
GIT=(git -c http.version=HTTP/1.1)
"${GIT[@]}" fetch -q origin master
SHA="$(git rev-parse origin/master)"
# [EN] The versions are checked in the release commit itself, not in this working tree.
# [CN] 在发布提交本身而不是本工作区中检查版本。
check_dir=$(mktemp -d "${TMPDIR:-/tmp}/cyl-release.XXXXXX")
trap 'rm -rf "$check_dir"' EXIT HUP INT TERM
git archive "$SHA" | tar -x -C "$check_dir"
bash "$check_dir/scripts/release-version.sh" check "$VERSION"
if "${GIT[@]}" ls-remote --exit-code --tags origin "refs/tags/$VERSION" > /dev/null 2>&1; then
    echo "Tag $VERSION already exists on origin."
else
    git tag -a "$VERSION" "$SHA" -m "$VERSION"
    "${GIT[@]}" push origin "refs/tags/$VERSION"
    echo "Tagged $VERSION at $SHA."
fi
"${GIT[@]}" fetch -q origin "refs/tags/$VERSION:refs/tags/$VERSION" 2>/dev/null || true
CYL_SPM_MIRROR_TAG="$VERSION" CYL_SPM_MIRROR_SHA="$(git rev-parse "$VERSION^{commit}")" bash scripts/sync-spm-mirror.sh master
bash scripts/flutter-release.sh "$VERSION" build/flutter-release --ref "$VERSION"
echo "Released $VERSION: origin tag, SwiftPM mirror tag, Flutter package in build/flutter-release."
