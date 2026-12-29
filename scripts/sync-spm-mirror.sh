#!/bin/bash
# Usage: scripts/sync-spm-mirror.sh [<branch>]     e.g. scripts/sync-spm-mirror.sh master
#
# [EN] Copies Package.swift, CollectionViewClassifyMenu/, LICENSE, the agent skills (docs/instructions/skills/, published as .agents/skills/) and .claude-plugin/
#      (the last two when the commit has them) of a PUSHED branch of this repository into the same-named
#      branch of the source mirror ChenYilong/CollectionViewClassifyMenu-Swift (docs/swift-package-manager.md). A project that
#      depends on the mirror clones a few megabytes, not this whole repository (about 100 MB of branches and pull request refs).
#      Ported from CYLTabBarController's scripts/sync-spm-mirror.sh (2026-12-02, owner's approval). Never forces a push; the
#      branch must already be on origin, so the mirror never holds a commit the source does not. Everything in the mirror is
#      replaced by the archive, and its README.md is written from scripts/spm-mirror-README.md. With CYL_SPM_MIRROR_TAG=<x.y.z>
#      the mirror commit is also tagged (a tag must not exist yet).
# [CN] 把本仓库某个【已推送】分支的 Package.swift、CollectionViewClassifyMenu/、LICENSE、智能体 skills（docs/instructions/skills/，发布为 .agents/skills/）与 .claude-plugin/（后两项仅当该提交有）复制到源码镜像
#      ChenYilong/CollectionViewClassifyMenu-Swift 的同名分支（docs/swift-package-manager.md）。依赖镜像的项目只克隆几 MB，
#      而不是整个本仓库（分支与 PR 引用约 100 MB）。移植自 CYLTabBarController 的 scripts/sync-spm-mirror.sh（2026-12-02，owner
#      批准）。不会强制推送；分支必须已在 origin 上，因此镜像不会有源仓库没有的提交。镜像内容全部以归档内容替换，其 README.md
#      由 scripts/spm-mirror-README.md 生成。设置 CYL_SPM_MIRROR_TAG=<x.y.z> 时同时给镜像提交打 tag（该 tag 必须尚不存在）。
set -euo pipefail

BRANCH="${1:-$(git rev-parse --abbrev-ref HEAD)}"
MIRROR_URL="${CYL_SPM_MIRROR_URL:-https://github.com/ChenYilong/CollectionViewClassifyMenu-Swift.git}"
TAG="${CYL_SPM_MIRROR_TAG:-}"
cd "$(dirname "$0")/.."
SRC="$PWD"
# [EN] HTTP/1.1 first (docs/instructions/git.md). [CN] 优先用 HTTP/1.1（docs/instructions/git.md）。
GIT=(git -c http.version=HTTP/1.1)

"${GIT[@]}" fetch -q origin "$BRANCH"
# [EN] CYL_SPM_MIRROR_SHA: sync this commit of the branch (a release tag's commit) instead of the branch tip. [CN] CYL_SPM_MIRROR_SHA：同步分支上的这个提交（发布 tag 的提交），而不是分支顶端。
SHA="${CYL_SPM_MIRROR_SHA:-$(git rev-parse "origin/$BRANCH")}"
git merge-base --is-ancestor "$SHA" "origin/$BRANCH" || { echo "error: $SHA is not on origin/$BRANCH" >&2; exit 1; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/cyl-spm-mirror.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/archive" "$WORK/mirror"
# [EN] The agent skills and their Claude Code plugin manifests travel with the mirror (docs/instructions/memory-upkeep.md, sections 9 and 10);
#      a commit that predates them simply has neither. [CN] 智能体 skills 及其 Claude Code 插件清单随镜像一起发布
#      （docs/instructions/memory-upkeep.md 第 9、10 节）；早于它们的提交没有这两项，会被跳过。
PATHS=(Package.swift CollectionViewClassifyMenu LICENSE)
# [EN] In the source, .agents/skills is a symlink to docs/instructions/skills, and `git archive` of a symlink holds only the link:
#      archive the real folder and publish it at .agents/skills. An older commit still has the folder at .agents/skills.
# [CN] 源仓库中 .agents/skills 是指向 docs/instructions/skills 的符号链接，对符号链接执行 `git archive` 只会得到链接本身：
#      归档真实目录并发布到 .agents/skills。较早的提交仍在 .agents/skills 放置目录。
SKILLS=.agents/skills
if git cat-file -e "$SHA:docs/instructions/skills" 2> /dev/null; then SKILLS=docs/instructions/skills; fi
for extra in "$SKILLS" .claude-plugin; do
    if git cat-file -e "$SHA:$extra" 2> /dev/null; then PATHS+=("$extra"); fi
done
git archive "$SHA" "${PATHS[@]}" | tar -x -C "$WORK/archive"
if [ -d "$WORK/archive/docs/instructions/skills" ]; then
    mkdir -p "$WORK/archive/.agents"
    mv "$WORK/archive/docs/instructions/skills" "$WORK/archive/.agents/skills"
    rmdir "$WORK/archive/docs/instructions" "$WORK/archive/docs"
fi
# [EN] The integrator SKILL.md links its continuation as ../../../docs/instructions/skills/ (where the README curl line saves it
#      in an app), so the mirror also has it there. [CN] 集成 SKILL.md 以 ../../../docs/instructions/skills/ 链接续篇（README 的
#      curl 命令在 App 中的保存位置），因此镜像在该路径也放一份。
CONTINUATION="$WORK/archive/.agents/skills/integrate-collectionviewclassifymenu.md"
if [ -f "$CONTINUATION" ]; then
    mkdir -p "$WORK/archive/docs/instructions/skills"
    cp "$CONTINUATION" "$WORK/archive/docs/instructions/skills/"
fi

if "${GIT[@]}" ls-remote --exit-code --heads "$MIRROR_URL" "$BRANCH" > /dev/null 2>&1; then
    "${GIT[@]}" clone -q --depth 1 --branch "$BRANCH" "$MIRROR_URL" "$WORK/mirror"
else
    "${GIT[@]}" clone -q "$MIRROR_URL" "$WORK/mirror" 2> /dev/null || git -C "$WORK/mirror" init -q
    git -C "$WORK/mirror" checkout -q -B "$BRANCH"
fi
# [EN] Replace everything but .git (no rsync needed). [CN] 替换 .git 以外的全部内容（不依赖 rsync）。
find "$WORK/mirror" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -R "$WORK/archive/." "$WORK/mirror/"
sed -e "s|@SHA@|$SHA|g" -e "s|@BRANCH@|$BRANCH|g" "$SRC/scripts/spm-mirror-README.md" > "$WORK/mirror/README.md"
cd "$WORK/mirror"
# [EN] The commit and the tag are made in this fresh clone, so its identity matters, not the source checkout's: on a CI runner no
#      identity is set and git stopped with "Author identity unknown" (2026-12-03). Without one, use the GitHub Actions bot
#      identity, in this clone only; a Mac with its own identity keeps it.
# [CN] 提交与 tag 在这个新克隆中完成，因此要看它的身份，而不是源仓库的：CI runner 上没有设置身份，git 会以 "Author identity unknown" 停止
#      （2026-12-03）。没有身份时，只在这个克隆中使用 GitHub Actions 机器人身份；本身有身份的 Mac 保持不变。
if [ -z "$(git config user.email || true)" ]; then
    git config user.name "github-actions[bot]"
    git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
fi
git add -A
if git diff --cached --quiet; then
    echo "Mirror branch $BRANCH is already at $SHA."
else
    git commit -q -m "Sync from ChenYilong/CollectionViewClassifyMenu@$SHA ($BRANCH)"
    git remote get-url origin > /dev/null 2>&1 || git remote add origin "$MIRROR_URL"
    "${GIT[@]}" push -q origin "HEAD:refs/heads/$BRANCH"
    echo "Mirror branch $BRANCH is now at $(git rev-parse --short HEAD) (source $SHA)."
fi
if [ -n "$TAG" ]; then
    if "${GIT[@]}" ls-remote --exit-code --tags origin "refs/tags/$TAG" > /dev/null 2>&1; then
        # [EN] A re-run of a release (same source commit) is not an error. [CN] 同一源提交的发布重跑不算错误。
        "${GIT[@]}" fetch -q origin "refs/tags/$TAG:refs/tags/$TAG" 2> /dev/null || true
        if git log -1 --format=%s "refs/tags/$TAG" | grep -q "@$SHA "; then
            echo "Mirror tag $TAG already exists for source $SHA."
            exit 0
        fi
        echo "error: the mirror already has tag $TAG for a different source commit" >&2
        exit 1
    fi
    git tag "$TAG"
    "${GIT[@]}" push -q origin "refs/tags/$TAG"
    echo "Mirror tag $TAG is at $(git rev-parse --short HEAD)."
fi
