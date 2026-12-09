#!/bin/bash
# Usage: scripts/ci-stale-runs.sh [--cancel] [<owner/repo>]
#
# [EN] Lists the workflow runs that a new commit made pointless (docs/instructions/ci-cd.md, "On every commit: stop the CI runs it
#      made pointless"): a queued or running run whose commit is no longer the head of its branch (superseded by a newer push), or
#      whose pull request is closed, or whose branch is gone. The head's own run is never listed. Prints one `gh run cancel <id>`
#      line per run for the owner; `--cancel` cancels them through the REST API instead. Runs of the current branch come first.
#      A superseded run is kept when every commit after it changes only documents (scripts/ci-docs-only.sh): the newer head's
#      run skips its jobs (scripts/ci-changes.sh), so the superseded run is the only one testing that code (issue #9, 2026-12-09:
#      a documents push cancelled the only iOS run of a SwiftPM fix). Unknown commits (not fetched) are judged as before.
# [CN] 列出新提交使其失去意义的 workflow 运行（docs/instructions/ci-cd.md「On every commit: stop the CI runs it made pointless」）：
#      排队或运行中、但其提交已不是所在分支 head（被更新的推送取代）、或其拉取请求已关闭、或其分支已删除的运行。分支 head 自己的运行
#      从不列出。为 owner 每个运行输出一行 `gh run cancel <id>`；`--cancel` 则直接通过 REST API 取消。当前分支的运行排在最前。
#      被取代的运行若其后的每个提交都只改文档（scripts/ci-docs-only.sh）则保留：新 head 的运行会跳过其 job（scripts/ci-changes.sh），
#      被取代的运行是唯一测试这份代码的运行（issue #9，2026-12-09：一次文档推送取消了 SwiftPM 修复唯一的 iOS 运行）。本地没有的提交按原规则判断。
set -euo pipefail
CANCEL=0
REPO=ChenYilong/CollectionViewClassifyMenu
for arg in "$@"; do
    case "$arg" in
        --cancel) CANCEL=1 ;;
        */*) REPO=$arg ;;
        *) echo "usage: scripts/ci-stale-runs.sh [--cancel] [<owner/repo>]" >&2; exit 2 ;;
    esac
done
CURRENT=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)

runs=$(for status in queued in_progress waiting pending requested; do
    gh api "repos/$REPO/actions/runs?status=$status&per_page=100" \
        --jq '.workflow_runs[] | "\(.id) \(.event) \(.head_branch) \(.head_sha) \(.name)"'
done | sort -u)
[ -n "$runs" ] || { echo "No queued or running workflow runs."; exit 0; }

# Usage: docs_since <run commit> <head commit>. True when <head> descends from <run commit> and changes only documents since it.
docs_since() {
    local run_commit=$1 head_commit=$2
    git cat-file -e "$run_commit^{commit}" 2> /dev/null && git cat-file -e "$head_commit^{commit}" 2> /dev/null || return 1
    git merge-base --is-ancestor "$run_commit" "$head_commit" 2> /dev/null || return 1
    [[ "$(bash "$(dirname "$0")/ci-docs-only.sh" "$run_commit" "$head_commit")" == "docs_only=true" ]]
}

open_prs=$(gh api "repos/$REPO/pulls?state=open&per_page=100" --jq '.[] | "\(.head.ref) \(.head.sha) \(.number)"')
stale=()
while read -r id event branch sha name; do
    reason=""
    pr_line=$(printf '%s\n' "$open_prs" | awk -v b="$branch" '$1 == b' | head -n 1)
    if [ "$event" = pull_request ] || [ "$event" = pull_request_target ]; then
        if [ -z "$pr_line" ]; then
            reason="its pull request is closed"
        elif [[ "$(printf '%s' "$pr_line" | cut -d' ' -f2)" != "$sha" ]] && ! docs_since "$sha" "$(printf '%s' "$pr_line" | cut -d' ' -f2)"; then
            reason="superseded on PR #$(printf '%s' "$pr_line" | cut -d' ' -f3)"
        fi
    else
        head=$(gh api "repos/$REPO/branches/$branch" --jq .commit.sha 2>/dev/null || true)
        if [ -z "$head" ]; then
            reason="branch $branch is gone"
        elif [[ "$head" != "$sha" ]] && ! docs_since "$sha" "$head"; then
            reason="superseded on $branch"
        fi
    fi
    [ -n "$reason" ] || continue
    order=1; [ "$branch" = "$CURRENT" ] && order=0
    stale+=("$order $id $branch ${sha:0:9} $name: $reason")
done <<< "$runs"

if [ "${#stale[@]}" -eq 0 ]; then
    echo "No pointless runs: every queued or running run is its branch's head."
    exit 0
fi
printf '%s\n' "${stale[@]}" | sort -n | while read -r _ id rest; do
    echo "# $id $rest"
    if [ "$CANCEL" = 1 ]; then
        if gh api -X POST "repos/$REPO/actions/runs/$id/cancel" > /dev/null 2>&1; then echo "cancelled $id"; else echo "could not cancel $id (run it yourself: gh run cancel $id)"; fi
    else
        echo "gh run cancel $id"
    fi
done
