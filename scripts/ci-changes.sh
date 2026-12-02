#!/bin/bash
# Usage (in a workflow's `changes` job): scripts/ci-changes.sh <workflow file>
#   env: GH_TOKEN, GITHUB_REPOSITORY, BEFORE (github.event.before), HEAD_SHA (pull_request.head.sha || sha),
#        BASE_SHA (github.event.pull_request.base.sha, empty on push)
# Prints `code=true` or `code=false` (append it to $GITHUB_OUTPUT).
#
# [EN] Decides whether the CI jobs run (docs/instructions/ci-cd.md, "Documents-only pushes skip the CI jobs"). `code=false` only
#      when every file changed since the reference commit is a document (scripts/ci-docs-only.sh) AND the same workflow has a
#      successful completed run for that reference, so a documents commit never turns a red or unknown state green.
#      Reference commit: the previous push (`before`). When there is none (a pull request's first run, `opened` or `reopened`;
#      the first push of a branch; a force push), a pull request falls back to its base: the files are compared from the
#      merge base, and the run that must be green is the base commit's. Anything else runs the CI.
# [CN] 决定是否运行 CI 任务（docs/instructions/ci-cd.md「Documents-only pushes skip the CI jobs」）。只有当参照提交以来改动的全部
#      是文档（scripts/ci-docs-only.sh），并且同一 workflow 对该参照提交有成功完成的运行时，才输出 `code=false`，保证文档提交不会把
#      红色或未知的状态变成绿色。参照提交为上一次推送（`before`）；没有时（PR 首次运行 `opened` / `reopened`、分支首次推送、强制推送），
#      PR 退回到其基准：从合并基点比较文件，要求基准提交的运行为成功。其余情况一律运行 CI。
set -uo pipefail

WORKFLOW="${1:?usage: scripts/ci-changes.sh <workflow file>}"
cd "$(dirname "$0")/.." || exit 1
ZERO=0000000000000000000000000000000000000000
HEAD_SHA="${HEAD_SHA:-HEAD}"
REF="${BEFORE:-}"
RUN_SHA="$REF"
if [ -z "$REF" ] || [ "$REF" = "$ZERO" ] || ! git cat-file -e "$REF^{commit}" 2> /dev/null; then
    REF=""
    if [ -n "${BASE_SHA:-}" ] && git cat-file -e "$BASE_SHA^{commit}" 2> /dev/null; then
        REF="$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2> /dev/null || true)"
        RUN_SHA="$BASE_SHA"
    fi
fi

CODE=true
REASON="no reference commit"
if [ -n "$REF" ]; then
    if [ "$(bash scripts/ci-docs-only.sh "$REF" "$HEAD_SHA")" = "docs_only=true" ]; then
        OK="$(gh api "repos/$GITHUB_REPOSITORY/actions/workflows/$WORKFLOW/runs?head_sha=$RUN_SHA&status=completed" \
            --jq '[.workflow_runs[] | select(.conclusion == "success")] | length' 2> /dev/null || echo 0)"
        if [ "${OK:-0}" -gt 0 ]; then
            CODE=false
            REASON="documents only since $REF, and $WORKFLOW succeeded on $RUN_SHA"
        else
            REASON="documents only since $REF, but no successful $WORKFLOW run on $RUN_SHA"
        fi
    else
        REASON="code changed since $REF"
    fi
fi
echo "Run the CI jobs: $CODE ($REASON; head $HEAD_SHA)" >&2
echo "code=$CODE"
