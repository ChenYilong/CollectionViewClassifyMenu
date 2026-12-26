#!/bin/bash
# Usage: scripts/release.sh <x.y.z> [--dry-run]
#                                        run on the Mac (or any machine with git), in a checkout whose origin/master is the merged
#                                        release commit
#
# [EN] One command for a release, Swift Package Manager first (docs/release.md):
#      0. scripts/check-version-floor.sh: the version is not below CYLTabBarController's (master podspec, line 3);
#      1. scripts/release-version.sh check: every file names the version (podspec, README's SwiftPM line, the Flutter
#         plugin's pubspec and podspec);
#      2. syncs the source mirror ChenYilong/CollectionViewClassifyMenu-Swift to origin/master's commit and tags it, BEFORE the
#         tag is pushed here, so this repository never has a tag that the mirror lacks (a mirror failure stops the release);
#      3. tags origin/master, pushes the tag (this starts .github/workflows/release.yml: GitHub Release, Flutter package; its
#         mirror job finds the tag already there), then checks that BOTH repositories list the tag (scripts/check-release-tags.sh);
#      4. builds the Flutter plugin package against that mirror tag (scripts/flutter-release.sh), which also checks the tag.
#      Never forces a push.
# [CN] 一条命令发布，SwiftPM 优先（docs/release.md）：
#      0. scripts/check-version-floor.sh：版本不低于 CYLTabBarController 的版本（master 的 podspec 第 3 行）；
#      1. scripts/release-version.sh check：每个文件都写着该版本（podspec、README 的 SwiftPM 行、Flutter 插件的
#         pubspec 与 podspec）；
#      2. 先把源码镜像 ChenYilong/CollectionViewClassifyMenu-Swift 同步到 origin/master 的提交并打 tag，之后才在本仓库推送 tag，
#         因此本仓库不会出现镜像缺少的 tag（镜像失败则发布中止）；
#      3. 给 origin/master 打 tag 并推送（触发 release.yml：GitHub Release、Flutter 包；其镜像 job 发现 tag 已存在），
#         然后检查【两个】仓库都有该 tag（scripts/check-release-tags.sh）；
#      4. 针对该镜像 tag 生成 Flutter 插件包（scripts/flutter-release.sh），同时检查该 tag。
#      不会强制推送。
set -euo pipefail
USAGE="usage: scripts/release.sh <x.y.z> [--dry-run]"
# [EN] --dry-run: steps 0 and 1 (version floor, versions in the release commit) and the tag lookup only; nothing is synced,
#      tagged or pushed. [CN] --dry-run：只做第 0、1 步（版本下限、发布提交中的版本）和 tag 查询；不同步、不打 tag、不推送。
VERSION=""
DRY_RUN=0
for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        -*) echo "$USAGE" >&2; exit 2 ;;
        *) [[ -z "$VERSION" ]] || { echo "$USAGE" >&2; exit 2; }; VERSION="$arg" ;;
    esac
done
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "$USAGE" >&2; exit 2; }
cd "$(dirname "$0")/.."
# [EN] The version floor first: a version below CYLTabBarController's (its master podspec) is never released, on any platform
#      (docs/instructions/ci-cd.md). An unreadable floor stops the release too. [CN] 先检查版本下限：低于 CYLTabBarController（其 master 的
#      podspec）的版本在任何平台都不发布（docs/instructions/ci-cd.md）；读不到下限同样中止发布。
bash scripts/check-version-floor.sh "$VERSION"
GIT=(git -c http.version=HTTP/1.1)
"${GIT[@]}" fetch -q origin master
SHA="$(git rev-parse origin/master)"
# [EN] The versions are checked in the release commit itself, not in this working tree.
# [CN] 在发布提交本身而不是本工作区中检查版本。
check_dir=$(mktemp -d "${TMPDIR:-/tmp}/cyl-release.XXXXXX")
trap 'rm -rf "$check_dir"' EXIT HUP INT TERM
git archive "$SHA" | tar -x -C "$check_dir"
bash "$check_dir/scripts/release-version.sh" check "$VERSION"
# [EN] A tag already on origin keeps its commit (a re-run completes a half-done release). [CN] origin 上已有的 tag 保持其提交（重跑可补完未完成的发布）。
tag_status=0
"${GIT[@]}" ls-remote --exit-code --tags origin "refs/tags/$VERSION" > /dev/null 2>&1 || tag_status=$?
case "$tag_status" in
    0) TAGGED=1 ;;
    2) TAGGED=0 ;;
    *) echo "Could not ask origin for tag $VERSION (git ls-remote exit $tag_status)." >&2; exit 1 ;;
esac
if [[ "$DRY_RUN" = 1 ]]; then
    echo "Dry run for $VERSION: the floor and the versions in origin/master ($SHA) are fine; tag on origin: $([[ "$TAGGED" = 1 ]] && echo yes || echo no)."
    step="tag and push $VERSION"
    [[ "$TAGGED" = 0 ]] || step="use the existing tag (none is pushed)"
    echo "A real run would: sync the SwiftPM mirror, $step, check both repositories, build the Flutter package. Nothing was synced, tagged or pushed."
    exit 0
fi
if [[ "$TAGGED" = 1 ]]; then
    echo "Tag $VERSION already exists on origin."
    "${GIT[@]}" fetch -q origin "refs/tags/$VERSION:refs/tags/$VERSION"
    SHA="$(git rev-parse "$VERSION^{commit}")"
fi
# [EN] The mirror first: if it fails (access, network), no tag is pushed here. [CN] 先处理镜像：失败（权限、网络）时这里不推送 tag。
CYL_SPM_MIRROR_TAG="$VERSION" CYL_SPM_MIRROR_SHA="$SHA" bash scripts/sync-spm-mirror.sh master
if [[ "$TAGGED" = 0 ]]; then
    # [EN] -f: a local tag left by a failed run is replaced; the tag is not on origin. [CN] -f：覆盖失败运行遗留的本地 tag；origin 上还没有它。
    git tag -f -a "$VERSION" "$SHA" -m "$VERSION"
    "${GIT[@]}" push origin "refs/tags/$VERSION"
    echo "Tagged $VERSION at $SHA."
fi
bash scripts/check-release-tags.sh "$VERSION"
bash scripts/flutter-release.sh "$VERSION" build/flutter-release --ref "$VERSION"
echo "Released $VERSION: origin tag, SwiftPM mirror tag, Flutter package in build/flutter-release."
