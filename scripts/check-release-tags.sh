#!/bin/sh
# Usage: scripts/check-release-tags.sh <x.y.z>
#
# [EN] A release is the same tag in two repositories (owner, 2026-12-06): this one and the SwiftPM source mirror
#      CollectionViewClassifyMenu-Swift. Exits 1 and names the repository that lacks the tag.
# [CN] 一次发布是两个仓库中的同名 tag（owner，2026-12-06）：本仓库与 SwiftPM 源码镜像 CollectionViewClassifyMenu-Swift。
#      缺少该 tag 时指出是哪个仓库，退出码为 1。
set -eu
VERSION="${1:?usage: scripts/check-release-tags.sh <x.y.z>}"
cd "$(dirname "$0")/.."
SOURCE_URL="${CYL_SOURCE_URL:-origin}"
MIRROR_URL="${CYL_SPM_MIRROR_URL:-https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git}"
STATUS=0
for REPOSITORY in "$SOURCE_URL" "$MIRROR_URL"; do
  # [EN] The URL can carry a token (CI): print only the repository's name. [CN] URL 可能带有 token（CI）：只打印仓库名称。
  NAME=$(basename "$(printf '%s' "$REPOSITORY" | sed 's#.*@##')" .git)
  if git -c http.version=HTTP/1.1 ls-remote --exit-code --tags "$REPOSITORY" "refs/tags/$VERSION" > /dev/null 2>&1; then
    echo "ok   $NAME has tag $VERSION"
  else
    echo "error: $NAME has no tag $VERSION" >&2
    STATUS=1
  fi
done
exit "$STATUS"
