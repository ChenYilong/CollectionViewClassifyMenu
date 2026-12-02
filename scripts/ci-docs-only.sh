#!/bin/bash
# Usage: scripts/ci-docs-only.sh <before commit> <head commit>
#
# [EN] Decides whether a push changed only documents, so that the CI jobs need no new run (owner, 2026-12-02; the
#      approach of CYLDeallocBlockExecutor's Tests/ci-docs-only.sh). Prints `docs_only=true` when every file changed
#      between the two commits is a document, otherwise `docs_only=false`. A document is: any Markdown file, anything
#      under docs/, and LICENSE. Workflows, scripts, sources, resources, build files and lock files are code.
#      An empty, all-zero or unknown <before> (first push, force push, manual run), or no change at all, means `false`:
#      CI runs. The workflows' `changes` job also requires a successful run of the before commit.
# [CN] 判断一次推送是否只改了文档，从而 CI 任务无需重新运行（2026-12-02 owner 要求；与 CYLDeallocBlockExecutor 的
#      Tests/ci-docs-only.sh 做法相同）。两次提交之间改动的文件全是文档时输出 `docs_only=true`，否则输出 `docs_only=false`。
#      文档指：任意 Markdown 文件、docs/ 下的一切、LICENSE。工作流、脚本、源码、资源、构建文件与锁文件都算代码。
#      <before> 为空、全零或未知（首次推送、强推、手动运行），或者没有任何改动时输出 `false`：CI 照常运行。
#      工作流中的 `changes` job 还要求 before 提交的运行已成功。
set -euo pipefail
BEFORE="${1:-}"
HEAD_SHA="${2:-HEAD}"
if [ -z "$BEFORE" ] || [ "$BEFORE" = "0000000000000000000000000000000000000000" ] || ! git cat-file -e "$BEFORE^{commit}" 2> /dev/null; then
  echo "docs_only=false"
  exit 0
fi
CHANGED="$(git diff --name-only "$BEFORE" "$HEAD_SHA")"
CODE="$(printf '%s\n' "$CHANGED" | grep -v -E '(\.md$|^docs/|^LICENSE$)' || true)"
if [ -n "$CHANGED" ] && [ -z "$CODE" ]; then
  echo "docs_only=true"
else
  echo "docs_only=false"
fi
