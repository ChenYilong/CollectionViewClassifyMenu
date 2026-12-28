#!/bin/sh
# Usage: scripts/check-merge-conflicts.sh <base commit or ref> <head commit or ref>
#
# [EN] The gate of every pull request workflow (job `merge-conflict-check`): exit 0 when <head> merges cleanly into <base>,
#      1 on conflicts (the conflicting paths are printed), 2 when git cannot tell (unknown commit, git older than 2.38):
#      the gate then fails too. `git merge-tree --write-tree` merges in memory; it changes no file, index or branch.
# [CN] 每个拉取请求 workflow 的门禁（job `merge-conflict-check`）：<head> 能干净地合并进 <base> 时退出码 0；有冲突时为 1（打印冲突
#      路径）；git 无法判断（提交不存在、git 低于 2.38）时为 2，门禁同样失败。`git merge-tree --write-tree` 在内存中合并，
#      不改动任何文件、索引或分支。
set -u
if [ "$#" -ne 2 ]; then
  echo "usage: scripts/check-merge-conflicts.sh <base> <head>" >&2
  exit 2
fi
# git merge-tree also exits 1 for an unknown name, which would read as a conflict: check the names first.
for commit in "$1" "$2"; do
  if ! git rev-parse --quiet --verify "$commit^{commit}" > /dev/null; then
    echo "error: unknown commit $commit, the merge state is unknown" >&2
    exit 2
  fi
done
output=$(git merge-tree --write-tree --name-only --no-messages "$1" "$2")
status=$?
case "$status" in
  0)
    echo "No merge conflicts: $2 merges cleanly into $1."
    exit 0
    ;;
  1)
    echo "Merge conflicts between $1 and $2. Resolve them on the pull request branch. Conflicting paths:"
    # The first line is the tree of the merge; the paths follow.
    printf '%s\n' "$output" | sed 1d
    exit 1
    ;;
  *)
    echo "error: git merge-tree failed with status $status, the merge state is unknown" >&2
    exit 2
    ;;
esac
