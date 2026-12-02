#!/bin/bash
# Usage: scripts/release.sh <x.y.z>      run on the Mac, in a checkout whose origin/master is the merged release commit
#
# [EN] One command for a release: checks that the tag equals the podspec version, tags origin/master, pushes the tag (this starts
#      .github/workflows/release.yml: GitHub Release, source mirror, trunk) and, without waiting for CI, also syncs the source
#      mirror ChenYilong/CollectionViewClassifyMenu-Swift to the same commit with the same tag (the workflow's mirror job then
#      finds the tag already there and does nothing). Never forces a push.
# [CN] 一条命令发布：检查 tag 与 podspec 版本一致，给 origin/master 打 tag 并推送（触发 release.yml：GitHub Release、源码镜像、
#      trunk），同时不等 CI，直接把源码镜像 ChenYilong/CollectionViewClassifyMenu-Swift 同步到同一提交并打同名 tag（工作流的
#      镜像 job 发现 tag 已存在就什么都不做）。不会强制推送。
set -euo pipefail
VERSION="${1:?usage: scripts/release.sh <x.y.z>}"
cd "$(dirname "$0")/.."
GIT=(git -c http.version=HTTP/1.1)
sh scripts/pod-lint.sh check-tag "$VERSION"
"${GIT[@]}" fetch -q origin master
SHA="$(git rev-parse origin/master)"
if "${GIT[@]}" ls-remote --exit-code --tags origin "refs/tags/$VERSION" > /dev/null 2>&1; then
    echo "Tag $VERSION already exists on origin."
else
    git tag -a "$VERSION" "$SHA" -m "$VERSION"
    "${GIT[@]}" push origin "refs/tags/$VERSION"
    echo "Tagged $VERSION at $SHA."
fi
CYL_SPM_MIRROR_TAG="$VERSION" CYL_SPM_MIRROR_SHA="$(git rev-parse "$VERSION^{commit}")" bash scripts/sync-spm-mirror.sh master
echo "Released $VERSION: origin tag and mirror tag."
