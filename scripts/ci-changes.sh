#!/bin/bash
# Usage (in a workflow's `changes` job): scripts/ci-changes.sh <workflow file>
#   env: GH_TOKEN, GITHUB_REPOSITORY, HEAD_SHA (pull_request.head.sha || sha), BEFORE (github.event.before, optional),
#        BASE_SHA (github.event.pull_request.base.sha, empty on push)
# Prints `code=true` or `code=false` (append it to $GITHUB_OUTPUT).
#
# [EN] Decides whether the CI jobs run, as CYLDeallocBlockExecutor's `changes` job does (docs/instructions/ci-cd.md,
#      "Documents-only pushes skip the CI jobs"). A pull request: `code=false` when it changes only documents since its merge base
#      (see below). A push: `code=false` only when every file changed since a reference commit is a
#      document (scripts/ci-docs-only.sh) and that reference has a successful completed run of the same workflow, so a
#      documents commit never turns a red or unknown state green. The reference is the nearest commit before the head, in
#      its first-parent history (the previous push `before` and a pull request's base included), whose run of this workflow
#      succeeded: here several sessions push within minutes and superseded runs are cancelled, so the immediate `before`
#      rarely has a finished run. No such commit within the last REFERENCE_DEPTH commits, or code changed since it: CI runs.
# [CN] 决定是否运行 CI 任务，做法同 CYLDeallocBlockExecutor 的 `changes` job（docs/instructions/ci-cd.md「Documents-only pushes
#      skip the CI jobs」）。PR：从合并基点以来只改了文档时输出 `code=false`（见下文）。push：只有当参照提交以来改动的全部是文档（scripts/ci-docs-only.sh），并且该参照提交有同一 workflow 成功完成
#      的运行时，才输出 `code=false`，保证文档提交不会把红色或未知的状态变成绿色。参照提交为 head 之前、其第一父提交历史中（包括
#      上一次推送 `before` 与 PR 的基准）最近的一个本 workflow 运行成功的提交：本仓库多个会话在几分钟内连续推送，被取代的运行会被
#      取消，紧邻的 `before` 很少有完成的运行。最近 REFERENCE_DEPTH 个提交内没有这样的提交，或其后改了代码：运行 CI。
set -uo pipefail

WORKFLOW="${1:?usage: scripts/ci-changes.sh <workflow file>}"
REFERENCE_DEPTH="${REFERENCE_DEPTH:-50}"
cd "$(dirname "$0")/.." || exit 1
# [EN] A manual run (workflow_dispatch) always runs the CI: someone asked for it. [CN] 手动运行（workflow_dispatch）总是运行 CI：有人明确要求。
if [ "${GITHUB_EVENT_NAME:-}" = "workflow_dispatch" ]; then
    echo "Run the CI jobs: true (manual run)" >&2
    echo "code=true"
    exit 0
fi
HEAD_SHA="$(git rev-parse "${HEAD_SHA:-HEAD}^{commit}" 2> /dev/null)" || { echo "Run the CI jobs: true (head not found)" >&2; echo "code=true"; exit 0; }

# [EN] A pull request is judged by its own changes: when everything it changes since its merge base with the base branch is a
#      document, it adds no code, so its jobs are skipped whatever state the base is in (the base's own push runs report
#      the base). Needed because a macOS run takes hours: the base's newest commit is rarely green yet when a documents pull
#      request is opened, and comparing with an older green commit counted the base's own code as this pull request's
#      (PR #50, 2026-12-03). Pushes keep the nearest-green rule below, so a branch head never looks green over untested code.
# [CN] 拉取请求按它自己的改动判断：从与基准分支的合并基点以来它改动的全部是文档时，它没有带入代码，因此无论基准处于什么状态都跳过
#      其 job（基准的状态由基准自己的 push 运行报告）。原因：macOS 运行要数小时，开文档 PR 时基准的最新提交很少已经变绿，与更早的
#      绿色提交比较会把基准自己的代码算到这个 PR 头上（PR #50，2026-12-03）。push 仍按下面的最近绿色提交规则，分支头不会在未测试的代码上显示为绿色。
case "${GITHUB_EVENT_NAME:-}" in
    pull_request | pull_request_target)
        if [ -n "${BASE_SHA:-}" ] && git cat-file -e "$BASE_SHA^{commit}" 2> /dev/null; then
            PR_BASE="$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2> /dev/null || true)"
            if [ -n "$PR_BASE" ] && [ "$(bash scripts/ci-docs-only.sh "$PR_BASE" "$HEAD_SHA")" = "docs_only=true" ]; then
                echo "Run the CI jobs: false (pull request changes only documents since its merge base $PR_BASE; head $HEAD_SHA)" >&2
                echo "code=false"
                exit 0
            fi
        fi
        ;;
esac

# [EN] Commits with a successful completed push or manual run of this workflow (the newest 100 of each). Pull request runs
#      do not count: a skipped documents run is "success" on a head whose code was never tested, and a code run tests the merge
#      commit, not the head (advisor review, 2026-12-03).
# [CN] 本 workflow 成功完成的 push 或手动运行所对应的提交（各取最近 100 次）。PR 运行不计入：被跳过的文档运行在代码从未测试过的 head 上也是
#      "success"，而代码运行测试的是合并提交而不是 head（advisor 审查，2026-12-03）。
# [EN] CI_GREEN_SHAS (tests only, scripts/test-ci-changes.sh): the green commits, instead of asking the GitHub API.
# [CN] CI_GREEN_SHAS（仅供测试，scripts/test-ci-changes.sh）：直接给出绿色提交，代替查询 GitHub API。
if [ -n "${CI_GREEN_SHAS+set}" ]; then GREEN="$(printf '%s\n' "$CI_GREEN_SHAS" | tr ' ' '\n' | sed '/^$/d' | sort -u)"; else
GREEN="$( { for ev in push workflow_dispatch; do
        gh api "repos/$GITHUB_REPOSITORY/actions/workflows/$WORKFLOW/runs?status=success&event=$ev&per_page=100" \
            --jq '.workflow_runs[].head_sha' 2> /dev/null
    done; } | sort -u)"
fi

# [EN] Candidates, nearest first: `before`, the pull request's base, then every ancestor of the head through all its parents
#      (`git rev-list` over HEAD^@, not --first-parent: a merge commit's own run may be red or unfinished while the pull
#      request head, its second parent, is green), up to REFERENCE_DEPTH commits.
# [CN] 候选提交，由近到远：`before`、PR 的基准，然后是 head 经所有父提交的祖先（对 HEAD^@ 执行 `git rev-list`，而不是 --first-parent：
#      合并提交自己的运行可能失败或未完成，而 PR 头即第二父提交是绿色的），最多 REFERENCE_DEPTH 个。
PARENTS="$(git rev-parse "$HEAD_SHA^@" 2> /dev/null || true)"
CANDIDATES="$( { for c in "${BEFORE:-}" "${BASE_SHA:-}"; do
        [ -n "$c" ] && git cat-file -e "$c^{commit}" 2> /dev/null && git merge-base --is-ancestor "$c" "$HEAD_SHA" 2> /dev/null && echo "$c"
    done
    if [ -n "$PARENTS" ]; then
        # shellcheck disable=SC2086
        git rev-list --max-count="$REFERENCE_DEPTH" $PARENTS 2> /dev/null
    fi; } | awk '!seen[$0]++')"

# Usage: matches <reference>. True when the head has the same files as <reference>, or differs from it only in documents.
# [EN] The same files (an empty diff, e.g. a merge commit whose tree equals the green pull request head) means the head's code
#      is exactly what that green run tested; scripts/ci-docs-only.sh answers false for an empty diff, so it is checked here.
# [CN] 文件完全相同（空 diff，例如合并提交的文件树与绿色 PR 头相同）说明 head 的代码正是那次绿色运行测过的；scripts/ci-docs-only.sh
#      对空 diff 返回 false，因此在这里判断。
matches() {
    git diff --quiet --no-renames "$1" "$HEAD_SHA" -- 2> /dev/null && return 0
    [ "$(bash scripts/ci-docs-only.sh "$1" "$HEAD_SHA")" = "docs_only=true" ]
}

# [EN] Try every green candidate in order and take the first whose files equal the head's or differ only in documents: the
#      nearest green commit may differ by code while an older one has exactly the head's code. Safety floor: code that no
#      green run tested always differs from every green commit by code, so it is never skipped.
# [CN] 按顺序尝试每个绿色候选，接受第一个与 head 文件相同或只差文档的：最近的绿色提交可能差代码，而更早的那个与 head 代码完全相同。
#      安全底线：从未被任何绿色运行测过的代码与每个绿色提交都有代码差异，因此永远不会被跳过。
REF=""
NEAREST=""
if [ -n "${BASE_SHA:-}" ] && git cat-file -e "$BASE_SHA^{commit}" 2> /dev/null && ! git merge-base --is-ancestor "$BASE_SHA" "$HEAD_SHA" 2> /dev/null \
    && printf '%s\n' "$GREEN" | grep -qx "$BASE_SHA"; then
    # [EN] The base moved on since the branch started: compare from the merge base, but require the base's own run to be green.
    # [CN] 分支创建后基准又前进了：从合并基点比较，但要求基准自身的运行为成功。
    MERGE_BASE="$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2> /dev/null || true)"
    if [ -n "$MERGE_BASE" ] && matches "$MERGE_BASE"; then REF="$MERGE_BASE"; RUN_SHA="$BASE_SHA"; fi
fi
if [ -z "$REF" ]; then
    for c in $CANDIDATES; do
        printf '%s\n' "$GREEN" | grep -qx "$c" || continue
        [ -z "$NEAREST" ] && NEAREST="$c"
        if matches "$c"; then REF="$c"; RUN_SHA="$c"; break; fi
    done
fi

CODE=true
if [ -n "$REF" ]; then
    CODE=false
    REASON="documents only (or no change) since $REF, whose $WORKFLOW run (on $RUN_SHA) succeeded"
elif [ -n "$NEAREST" ]; then
    REASON="code changed since every green commit among the last $REFERENCE_DEPTH (nearest: $NEAREST)"
else
    REASON="no commit with a successful $WORKFLOW run among the last $REFERENCE_DEPTH"
fi
echo "Run the CI jobs: $CODE ($REASON; head $HEAD_SHA)" >&2
echo "code=$CODE"
